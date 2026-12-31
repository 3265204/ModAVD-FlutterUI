import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';

import '../../backend.dart';
import '../../domain/instance_target.dart' show InstanceTarget;
import '../../l10n/generated/app_localizations.dart';
import '../../model.dart' show Manager;
import '../classic/panes/classic_keymap_dialogs.dart';
import '../classic/panes/classic_pane_parts.dart';
import '../classic/state/classic_format.dart';
import '../classic/state/classic_keymap_store.dart';
import '../classic/state/classic_tokens.dart';
import 'recording_timeline.dart';

String _path(int index) => '/instances/$index/keymap/recordings';

Future<void> openRecordings(
  BuildContext context,
  Manager manager,
  int index,
  List<Json> targets, {
  ClassicPaneServices? svc,
}) async {
  if (!manager.connected) return;
  final api = manager.api;
  final session = manager.sessionKey;
  Json? find(int id) =>
      manager.instances.where((x) => x['index'] == id).firstOrNull;
  final row = find(index);
  if (row == null) return;
  final bindings = {
    for (final item in [row, ...targets])
      item['index'] as int: InstanceTarget.capture(session, item),
  };
  bool valid(int id) =>
      manager.connected &&
      manager.api == api &&
      (bindings[id]?.matches(manager.sessionKey, find(id)) ?? false);
  final library = await api.get(_path(index));
  if (!context.mounted || !valid(index)) return;
  final editor = _Recordings(
    svc: svc,
    index: index,
    library: library,
    targets: targets,
    api: api,
    valid: valid,
  );
  if (svc == null) {
    await fluent.showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => editor,
    );
  } else {
    await showClassicDialog<void>(
      context: context,
      tokens: ClassicTokensScope.of(context),
      builder: (_) => editor,
    );
  }
}

class _Recordings extends StatefulWidget {
  const _Recordings({
    required this.svc,
    required this.index,
    required this.library,
    required this.targets,
    required this.api,
    required this.valid,
  });
  final ClassicPaneServices? svc;
  final bool Function(int) valid;
  final int index;
  final Json library;
  final List<Json> targets;
  final Backend api;
  @override
  State<_Recordings> createState() => _RecordingsState();
}

typedef _Draft = ({List<Json> list, int current, int page});

class _RecordingsState extends State<_Recordings> {
  late Json saved = widget.library;
  late List<Json> original = rows(saved['recordings']);
  late List<Json> list = original;
  int current = 0, page = 0;
  int? target;
  String? source;
  final past = <_Draft>[], future = <_Draft>[];
  bool busy = false;
  String status = '', error = '';
  static const maxBytes = 8 * 1024 * 1024;

  AppLocalizations get l => AppLocalizations.of(context);
  _EditFieldState? pending;
  bool get dirty => list != original || pending != null;

  void track(_EditFieldState? field) {
    if (pending == field) return;
    setState(() {
      pending = field;
      status = '';
    });
  }

  bool finishEdit() => pending?.commit() ?? true;

  _Draft get draft => (list: list, current: current, page: page);
  Json get rec => list[current];
  List<Json> get events => (rec['events'] as List).cast<Json>();
  Backend get api {
    if (!mounted) throw StateError('Closed');
    if (!widget.valid(widget.index)) {
      throw Problem(l.instanceChanged);
    }
    return widget.api;
  }

  void reset(Json doc) {
    saved = doc;
    original = rows(doc['recordings']);
    list = original;
    current = page = 0;
    past.clear();
    future.clear();
  }

  void restore(List<_Draft> from, List<_Draft> to) {
    if (from.isEmpty) return;
    to.add(draft);
    final item = from.removeLast();
    list = item.list;
    current = item.current;
    page = item.page;
  }

  void change(List<Json> items, {int? select}) {
    past.add(draft);
    if (past.length > 30) past.removeAt(0);
    future.clear();
    list = items;
    if (select != null) {
      current = select;
      page = 0;
    }
    current = current.clamp(0, math.max(0, list.length - 1));
    page = list.isEmpty
        ? 0
        : math.min(page, math.max(0, (events.length - 1) ~/ 32));
  }

  void patch(Json fields) {
    change([...list]..[current] = {...rec, ...fields});
  }

  List<Json> add(List<Json> base, List<Json> items) {
    if (base.length + items.length > 128) throw RecordingError.full;
    final result = [...base];
    for (final item in items) {
      result.add({
        ...item,
        'id': classicUuid(),
        'name': ClassicKeymapStore.freeName(val(item['name']), result),
      });
    }
    return result;
  }

  Future<void> run(FutureOr<void> Function() action) async {
    if (busy || !mounted) return;
    setState(() {
      busy = true;
      status = error = '';
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      error = switch (e) {
        RecordingError.large => l.clRecLarge,
        RecordingError.last => l.clRecLast,
        RecordingError.cut => l.clRecCut,
        RecordingError.full => l.clRecFull,
        Problem problem => problem.message,
        FormatException _ => l.clRecBlank,
        _ => l.clActRetry,
      };
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<bool> confirm(String message, String label) async {
    if (widget.svc != null) {
      return showClassicConfirmDialog(
        context: context,
        svc: widget.svc!,
        message: message,
        confirmLabel: label,
      );
    }
    return await fluent.showDialog<bool>(
          context: context,
          builder: (ctx) => fluent.ContentDialog(
            content: Text(message),
            actions: [
              fluent.Button(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.clActCancel),
              ),
              fluent.FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(label),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<bool> discard() async =>
      !dirty || await confirm(l.clRecConfirmDiscard, l.clActDiscard);

  Future<Json> write(int index, Json library, List<Json> items) {
    if (!mounted) throw StateError('Closed');
    if (!widget.valid(index)) throw Problem(l.instanceChanged);
    return api.put(
      _path(index),
      {...library, 'recordings': items},
      {'revision': val(library['revision'])},
    );
  }

  Future<void> importFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'JSON', extensions: ['json']),
      ],
    );
    if (file == null || !mounted) return;
    if (await file.length() > maxBytes) {
      error = l.clKeymapBig;
      return;
    }
    final data = jsonDecode(await file.readAsString());
    if (data is! Json) throw const FormatException();
    final doc = await api.post('/keymap/recordings/preview', data);
    if (!mounted) return;
    final items = rows(doc['recordings']);
    if (items.isEmpty) throw const FormatException();
    change(add(list, items), select: list.length);
  }

  Future<void> export(
    List<Json> items,
    String name, {
    bool macro = false,
  }) async {
    final doc = <String, dynamic>{
      'format': 'modavd-record',
      'schemaVersion': 1,
      'revision': 0,
      'recordings': items,
    };
    final data = macro ? await api.post('/keymap/recordings/macro', doc) : doc;
    if (!mounted) return;
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(data)));
    if (bytes.length > maxBytes) {
      error = l.clKeymapBig;
      return;
    }
    final filename = ClassicKeymapStore.fileName(
      name,
      macro ? 'macro' : 'record',
    );
    if (widget.svc != null) {
      await classicSaveJsonFile(context, widget.svc!, bytes, filename);
    } else {
      final loc = await getSaveLocation(
        suggestedName: filename,
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (loc != null) await File(loc.path).writeAsBytes(bytes, flush: true);
    }
  }

  Widget button(
    String label,
    FutureOr<void> Function() action, {
    bool disabled = false,
    bool primary = false,
  }) {
    void invoke() {
      if (finishEdit()) unawaited(run(action));
    }

    final tap = busy || disabled ? null : invoke;
    if (widget.svc == null) {
      return primary
          ? fluent.FilledButton(onPressed: tap, child: Text(label))
          : fluent.Button(onPressed: tap, child: Text(label));
    }
    return IntrinsicWidth(
      child: ClassicButton(
        label: label,
        small: !primary,
        disabled: busy || disabled,
        variant: primary
            ? ClassicButtonVariant.primary
            : ClassicButtonVariant.secondary,
        onTap: tap,
      ),
    );
  }

  Widget bar(List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
  );

  Widget choice<T>(T value, Map<T, String> options, ValueChanged<T> select) =>
      SizedBox(
        width: 188,
        child: widget.svc == null
            ? fluent.ComboBox<T>(
                value: value,
                isExpanded: true,
                items: [
                  for (final e in options.entries)
                    fluent.ComboBoxItem<T>(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (v) {
                        if (v != null && finishEdit()) {
                          setState(() => select(v));
                        }
                      },
              )
            : ClassicChoice<T>(
                value: value,
                disabled: busy,
                groups: [
                  ClassicChoiceGroup<T>(
                    items: [
                      for (final e in options.entries)
                        ClassicChoiceItem<T>(value: e.key, label: e.value),
                    ],
                  ),
                ],
                onChanged: (v) {
                  if (finishEdit()) setState(() => select(v));
                },
              ),
      );

  Widget text(String value) => Text(
    value,
    style: ClassicTokensScope.maybeOf(context)?.textStyle(size: 13),
  );

  Widget number(
    num value,
    num min,
    num max,
    ValueChanged<num> apply, {
    bool integer = false,
  }) => _EditField(
    value: value.toString(),
    track: track,
    width: 92,
    onCommit: (s) {
      final n = integer ? int.tryParse(s) : num.tryParse(s);
      if (n == null || !n.isFinite || n < min || n > max) return false;
      if (n != value) {
        try {
          setState(() => apply(n));
        } on RecordingError {
          setState(() => error = l.clRecLarge);
          return false;
        }
      }
      return true;
    },
  );

  Widget playback() {
    final settings = obj(rec['playback']);
    final mode = val(settings['loopMode'], 'count');
    Widget setting(String key, num min, num max) => number(
      settings[key] as num,
      min,
      max,
      (v) => patch({
        'playback': {...settings, key: v},
      }),
      integer: key != 'speed',
    );
    return bar([
      text(l.clRecSpeed),
      setting('speed', 0.5, 4),
      text(l.clRecMode),
      choice(
        mode,
        {
          'count': l.clRecCount,
          'duration': l.clRecDurationMode,
          'manual': l.clRecManual,
        },
        (v) {
          patch({
            'playback': {
              'speed': settings['speed'],
              'loopIntervalMs': settings['loopIntervalMs'],
              'loopMode': v,
              if (v == 'count') 'loopCount': 1,
              if (v == 'duration') 'loopDurationMs': 10000,
            },
          });
        },
      ),
      if (mode == 'count') ...[
        text(l.clRecLimit),
        setting('loopCount', 1, 10000),
      ],
      if (mode == 'duration') ...[
        text(l.clRecDuration),
        setting('loopDurationMs', 1, 86400000),
      ],
      text(l.clRecGap),
      setting('loopIntervalMs', 20, 60000),
    ]);
  }

  Widget timeline() {
    final all = events;
    Widget cell(double width, Widget child) => SizedBox(
      width: width,
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
    Widget line(int i) {
      final e = all[i];
      final op = e['op'];
      final label = switch (op) {
        'touchDown' => l.clRecTouchDown,
        'touchMove' => l.clRecTouchMove,
        'touchUp' => l.clRecTouchUp,
        _ => val(e['key']),
      };
      final delay =
          (e['atMs'] as int) - (i == 0 ? 0 : all[i - 1]['atMs'] as int);
      void edit(RecordingEdit action, {int? delay, List<num>? point}) {
        patch({
          'events': editRecordingTimeline(
            events,
            i,
            action,
            delay: delay,
            point: point,
          ),
        });
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            cell(50, text('${i + 1}')),
            cell(105, text(val(e['atMs']))),
            cell(98, text(label)),
            cell(70, text(val(e['slot'], '–'))),
            cell(
              105,
              number(
                delay,
                0,
                3600000,
                (v) => edit(RecordingEdit.delay, delay: v.toInt()),
                integer: true,
              ),
            ),
            for (var axis = 0; axis < 2; axis++)
              cell(
                100,
                e['point'] == null
                    ? const SizedBox.shrink()
                    : number(e['point'][axis] as num, 0, 1, (v) {
                        final xy = List<num>.from(events[i]['point'] as List)
                          ..[axis] = v;
                        edit(RecordingEdit.point, point: xy);
                      }),
              ),
            button(
              l.clRecCutBefore,
              () => edit(RecordingEdit.before),
              disabled: i == 0 && e['atMs'] == 0,
            ),
            const SizedBox(width: 6),
            button(
              l.clRecCutAfter,
              () => edit(RecordingEdit.after),
              disabled: i == all.length - 1,
            ),
            const SizedBox(width: 6),
            button(
              op == 'touchDown' || op == 'touchUp'
                  ? l.clRecGesture
                  : l.clRecRemove,
              () => edit(RecordingEdit.remove),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: math.min(314.0, 42.0 * math.min(32, all.length - page * 32) + 32),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          primary: false,
          key: ValueKey((rec['id'], page)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  cell(50, text('#')),
                  cell(105, text(l.clRecAt)),
                  cell(98, text(l.clRecOp)),
                  cell(70, text(l.clRecFinger)),
                  cell(105, text(l.clRecDelay)),
                  cell(100, text('X')),
                  cell(100, text('Y')),
                ],
              ),
              for (
                var i = page * 32;
                i < math.min(all.length, (page + 1) * 32);
                i++
              )
                line(i),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> controls() {
    final name = val(rec['name']);
    final screen = obj(rec['viewport']);
    final pages = (events.length + 31) ~/ 32;
    final others = {
      for (final item in list)
        if (item != rec &&
            [
              'width',
              'height',
              'rotation',
              'displayId',
            ].every((k) => obj(item['viewport'])[k] == screen[k]))
          val(item['id']): item,
    };
    final src = others[source] ?? others.values.firstOrNull;
    final destinations = {
      for (final item in widget.targets)
        item['index'] as int: ClassicFormat.label(item),
    };
    final dest = target ?? destinations.keys.firstOrNull;
    return [
      bar([
        text(l.clRecName),
        _EditField(
          value: name,
          track: track,
          width: 230,
          onCommit: (s) {
            if (s.trim().isEmpty) return false;
            if (s.trim() != name) setState(() => patch({'name': s.trim()}));
            return true;
          },
        ),
        text(
          "${screen['width']} × ${screen['height']} · ${events.length} · ${events.last['atMs']} ms",
        ),
      ]),
      playback(),
      timeline(),
      if (pages > 1)
        bar([
          button(l.clRecPrev, () {
            page--;
          }, disabled: page == 0),
          text('${page + 1} / $pages'),
          button(l.clRecNext, () {
            page++;
          }, disabled: page + 1 == pages),
        ]),
      if (src != null)
        bar([
          text(l.clRecSource),
          choice(val(src['id']), {
            for (final e in others.entries) e.key: val(e.value['name']),
          }, (v) => source = v),
          button(
            l.clRecMerge,
            () => patch({
              'events': editRecordingTimeline(
                events,
                0,
                RecordingEdit.append,
                append: rows(src['events']),
              ),
            }),
          ),
        ]),
      if (dest != null)
        bar([
          text(l.clRecTarget),
          choice(dest, destinations, (v) => target = v),
          button(l.clRecCopyTo, () async {
            final lib = await api.get(_path(dest));
            await write(dest, lib, add(rows(lib['recordings']), [rec]));
            if (mounted) status = l.clRecDone;
          }),
        ]),
      bar([
        button(l.clKeymapExp, () => export([rec], name)),
        button(l.clRecAll, () => export(list, l.clRecTitle)),
        button(l.clRecConvert, () => export([rec], name, macro: true)),
        text(l.clRecNormal),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final save = button(
      l.clRecSave,
      () async {
        final result = await write(widget.index, saved, list);
        if (!mounted) return;
        reset(result);
        status = l.clRecSaved;
      },
      disabled: !dirty,
      primary: true,
    );
    final body = AbsorbPointer(
      absorbing: busy,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bar([
              if (list.isNotEmpty)
                choice(
                  current,
                  {
                    for (var i = 0; i < list.length; i++)
                      i: val(list[i]['name']),
                  },
                  (i) {
                    current = i;
                    page = 0;
                  },
                ),
              button(l.clKeymapFile, importFile),
              if (list.isNotEmpty) ...[
                button(
                  l.clActCopy,
                  () => change(add(list, [rec]), select: list.length),
                ),
                button(l.clActDel, () async {
                  if (await confirm(l.clRecDelete, l.clActDel)) {
                    change([...list]..removeAt(current), select: current);
                  }
                }),
              ],
              button(l.clRecReload, () async {
                if (await discard()) reset(await api.get(_path(widget.index)));
              }),
              button(
                l.clRecUndo,
                () => restore(past, future),
                disabled: past.isEmpty,
              ),
              button(
                l.clRecRedo,
                () => restore(future, past),
                disabled: future.isEmpty,
              ),
            ]),
            if (error.isNotEmpty)
              Text(
                error,
                style: TextStyle(
                  color:
                      ClassicTokensScope.maybeOf(context)?.alarm ??
                      fluent.Colors.red,
                ),
              ),
            if (status.isNotEmpty || dirty)
              text(status.isEmpty ? l.clRecChanged : status),
            if (list.isEmpty) text(l.clRecEmpty) else ...controls(),
          ],
        ),
      ),
    );
    final svc = widget.svc;
    if (svc != null) {
      return ClassicDialogScaffold(
        svc: svc,
        title: l.clRecTitle,
        maxWidth: 1080,
        busy: busy,
        beforeClose: discard,
        body: body,
        okAction: save,
      );
    }
    Future<void> close() async {
      if (!busy && await discard() && context.mounted) Navigator.pop(context);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(close());
      },
      child: fluent.ContentDialog(
        constraints: const BoxConstraints(maxWidth: 1080),
        title: Text(l.clRecTitle),
        content: body,
        actions: [
          fluent.Button(
            onPressed: busy ? null : close,
            child: Text(l.clActCancel),
          ),
          save,
        ],
      ),
    );
  }
}

class _EditField extends StatefulWidget {
  const _EditField({
    required this.value,
    required this.width,
    required this.track,
    required this.onCommit,
  });
  final String value;
  final double width;
  final ValueChanged<_EditFieldState?> track;
  final bool Function(String) onCommit;
  @override
  State<_EditField> createState() => _EditFieldState();
}

class _EditFieldState extends State<_EditField> {
  late final controller = TextEditingController(text: widget.value);
  final focus = FocusNode();
  @override
  void initState() {
    super.initState();
    focus.addListener(_finish);
  }

  void _finish() {
    if (!focus.hasFocus && controller.text != widget.value) commit();
  }

  void _changed(String text) {
    widget.track(text == widget.value ? null : this);
  }

  bool commit() {
    if (!mounted) return true;
    final changed = controller.text;
    widget.track(null);
    controller.text = widget.value;
    return widget.onCommit(changed);
  }

  @override
  void didUpdateWidget(_EditField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) controller.text = widget.value;
  }

  @override
  void dispose() {
    focus.removeListener(_finish);
    focus.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: ClassicTokensScope.maybeOf(context) != null
        ? ClassicTextBox(
            controller: controller,
            focusNode: focus,
            maxLength: 128,
            onChanged: _changed,
            onSubmitted: (_) => focus.unfocus(),
          )
        : fluent.TextBox(
            controller: controller,
            focusNode: focus,
            maxLength: 128,
            onChanged: _changed,
            onSubmitted: (_) => focus.unfocus(),
          ),
  );
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_keymap_store.dart';
import '../state/classic_receipts.dart';
import '../state/classic_steps.dart';
import '../state/classic_tokens.dart';
import 'classic_keymap_dialogs.dart';
import 'classic_pane_parts.dart';

class _VendorSource {
  const _VendorSource({
    required this.id,
    required this.vendor,
    this.install,
    this.index,
    required this.name,
    this.note = '',
    this.uploadName = '',
    this.uploadBytes,
  });

  final String id;
  final String vendor;
  final String? install;
  final int? index;
  final String name;
  final String note;
  final String uploadName;
  final Uint8List? uploadBytes;

  bool get isUpload => uploadBytes != null;
}

class _VendorPreview {
  const _VendorPreview({
    required this.vendor,
    required this.rotation,
    this.sourceInstall,
    this.sourceIndex,
    this.sourceFile,
    this.keyboardLayout,
    required this.answer,
  });

  final String vendor;
  final int rotation;
  final String? sourceInstall;
  final String? sourceIndex;
  final String? sourceFile;
  final String? keyboardLayout;
  final Json answer;
}

/// Vendor keymap import pane (`pane-keymap-vendor.js`).
class ClassicPaneKeymapVendor extends StatefulWidget {
  const ClassicPaneKeymapVendor({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneKeymapVendor> createState() =>
      _ClassicPaneKeymapVendorState();
}

class _ClassicPaneKeymapVendorState extends State<ClassicPaneKeymapVendor> {
  static const String _layoutReason = 'keyboard_layout_required';

  List<_VendorSource>? _sources;
  _VendorSource? _from;
  List<Json>? _files;
  String _scheme = '';
  bool _qwerty = false;
  _VendorPreview? _found;
  bool _looking = false;
  bool _importing = false;
  bool _openingDialog = false;
  int _asked = 0;
  String _how = '';
  String _sourceBad = '';
  String _bad = '';

  int get _index => widget.inst['index'] as int;
  bool get _isNext => widget.inst['engine'] == 'next';
  ClassicKeymapInstance get _k => widget.svc.keymap.keymapOf(_index);

  @override
  void initState() {
    super.initState();
    widget.svc.keymap.addListener(_onKeymapChanged);
    _how = _instHow(widget.inst);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_readSources());
    });
    if (_k.doc == null) unawaited(_k.read());
  }

  @override
  void didUpdateWidget(covariant ClassicPaneKeymapVendor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _sources = null;
      _from = null;
      _files = null;
      _scheme = '';
      _qwerty = false;
      _found = null;
      _sourceBad = '';
      _bad = '';
      _how = _instHow(widget.inst);
      unawaited(_readSources());
      unawaited(_k.read());
    } else {
      final nowHow = _instHow(widget.inst);
      if (_how.isNotEmpty && _how != nowHow && _found != null) {
        unawaited(_look());
      }
      _how = nowHow;
    }
  }

  @override
  void dispose() {
    widget.svc.keymap.removeListener(_onKeymapChanged);
    super.dispose();
  }

  void _onKeymapChanged() {
    if (mounted) setState(() {});
  }

  String _instHow(Json inst) =>
      '${inst['status']},${inst['window']},${inst['pid']}';

  String _schemeName(AppLocalizations l10n, String name) {
    final m = RegExp(r'^(.+)_(\d+)x(\d+)\.kmp$').firstMatch(name);
    if (m != null) {
      return '${widget.svc.apps.appName(_index, m.group(1)!)} · ${m.group(2)} × ${m.group(3)}';
    }
    final cleaned = name.replaceFirst(RegExp(r'\.(kmp|json)$'), '');
    return cleaned.isNotEmpty ? cleaned : l10n.clVendorDef;
  }

  Future<void> _readSources() async {
    final b = widget.svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final uploaded = _sources?.cast<_VendorSource?>().firstWhere(
          (x) => x != null && x.isUpload,
          orElse: () => null,
        );
    setState(() {
      _sources = null;
      _sourceBad = '';
    });

    Future<List<_VendorSource>> loadBrand(String vendor, String brand) async {
      final installs = await b.getVendorSources(vendor: vendor);
      final nested = await Future.wait([
        for (final inst in installs)
          b
              .getVendorSources(
                vendor: vendor,
                sourceInstall: val(inst['id']),
              )
              .then(
                (rowsList) => [
                  for (final row in rowsList)
                    _VendorSource(
                      id: '$vendor,${inst['id']},${row['index']}',
                      vendor: vendor,
                      install: val(inst['id']),
                      index: row['index'] as int?,
                      name: l10n.clVendorSource(
                        brand,
                        val(
                          row['name'],
                          l10n.clVendorNr((row['index'] as num?)?.toInt() ?? 0),
                        ),
                      ),
                      note: installs.length > 1 ? val(inst['path']) : '',
                    ),
                ],
              ),
      ]);
      return [for (final list in nested) ...list];
    }

    final collected = <_VendorSource>[];
    Object? firstError;
    await Future.wait([
      loadBrand('ldplayer', l10n.clVendorLd).then(collected.addAll).catchError((
        Object e,
      ) {
        firstError ??= e;
      }),
      loadBrand('mumu', 'MuMu').then(collected.addAll).catchError((Object e) {
        firstError ??= e;
      }),
    ]);

    if (!mounted) return;
    final all = [...collected, ?uploaded];
    setState(() {
      _sources = all;
      if (firstError != null) {
        _sourceBad = firstError is Problem
            ? [
                (firstError as Problem).message,
                val((firstError as Problem).details['advice']),
              ].where((s) => s.isNotEmpty).join(ClassicFormat.gap(l10n))
            : firstError.toString();
      }
    });
    final next = all.cast<_VendorSource?>().firstWhere(
          (x) => x?.id == _from?.id,
          orElse: () => all.isNotEmpty ? all.first : null,
        );
    if (next != null) {
      await _choose(next);
    }
  }

  Future<void> _choose(_VendorSource source) async {
    final b = widget.svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final mine = ++_asked;
    if (_from?.id != source.id) {
      _scheme = '';
      _qwerty = false;
    }
    setState(() {
      _from = source;
      _files = null;
      _found = null;
      _looking = false;
      _bad = '';
    });
    if (source.vendor == 'mumu') return;
    if (source.isUpload) {
      await _look();
      return;
    }
    setState(() => _looking = true);
    try {
      final got = await b.getVendorSources(
        vendor: source.vendor,
        sourceInstall: source.install,
        sourceIndex: source.index?.toString(),
      );
      if (!mounted || mine != _asked) return;
      _files = got;
      if (!got.any((x) => x['id'] == _scheme)) {
        _scheme = got.isNotEmpty ? val(got.first['id']) : '';
      }
    } on Problem catch (e) {
      if (!mounted || mine != _asked) return;
      _bad = [
        e.message,
        val(e.details['advice']),
      ].where((s) => s.isNotEmpty).join(ClassicFormat.gap(l10n));
    } catch (e) {
      if (!mounted || mine != _asked) return;
      _bad = e.toString();
    }
    if (!mounted || mine != _asked) return;
    setState(() => _looking = false);
    if (_scheme.isNotEmpty) {
      await _look();
    }
  }

  Future<void> _pickFile() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _sourceBad = '');
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Keymap', extensions: ['json', 'cfg', 'kmp']),
      ],
    );
    if (f == null || !mounted) return;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    if (bytes.length > ClassicKeymapStore.maxFileBytes) {
      setState(() => _sourceBad = l10n.clKeymapBig);
      return;
    }
    var vendor = 'ldplayer';
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map && decoded['keymaps'] != null) {
        vendor = 'mumu';
      }
    } catch (_) {}
    final source = _VendorSource(
      id: 'file${f.name}${bytes.length}',
      vendor: vendor,
      name: f.name,
      uploadName: f.name,
      uploadBytes: bytes,
    );
    setState(() {
      _sources = [
        for (final x in _sources ?? const <_VendorSource>[])
          if (!x.isUpload) x,
        source,
      ];
    });
    await _choose(source);
  }

  Future<void> _look() async {
    final b = widget.svc.store.api;
    final src = _from;
    if (b == null || src == null) return;
    final l10n = AppLocalizations.of(context);
    final mine = ++_asked;
    setState(() {
      _looking = true;
      _bad = '';
    });
    try {
      final answer = await b.previewInstanceVendorKeymap(
        _index,
        vendor: 'ldplayer',
        rotation: 0,
        sourceInstall: src.isUpload ? null : src.install,
        sourceIndex: src.isUpload ? null : src.index?.toString(),
        sourceFile: src.isUpload ? null : _scheme,
        keyboardLayout: _qwerty ? 'us-qwerty' : null,
        bytes: src.uploadBytes,
      );
      if (!mounted || mine != _asked) return;
      setState(() {
        _found = _VendorPreview(
          vendor: 'ldplayer',
          rotation: 0,
          sourceInstall: src.isUpload ? null : src.install,
          sourceIndex: src.isUpload ? null : src.index?.toString(),
          sourceFile: src.isUpload ? null : _scheme,
          keyboardLayout: _qwerty ? 'us-qwerty' : null,
          answer: answer,
        );
      });
    } on Problem catch (e) {
      if (!mounted || mine != _asked) return;
      setState(() {
        _found = null;
        _bad = [
          e.message,
          val(e.details['advice']),
        ].where((s) => s.isNotEmpty).join(ClassicFormat.gap(l10n));
      });
    } catch (e) {
      if (!mounted || mine != _asked) return;
      setState(() {
        _found = null;
        _bad = e.toString();
      });
    } finally {
      if (mounted && mine == _asked) {
        setState(() => _looking = false);
      }
    }
  }

  void _done(Json before, Json after) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final added = ClassicKeymapStore.addedTo(before, after);
    final name = added.profiles.isNotEmpty
        ? val(added.profiles.first['name'])
        : '';
    widget.svc.pane.back();
    widget.svc.notices.tell(
      l10n,
      tone: 'ok',
      icon: 'keymap',
      title: l10n.clVendorDone(name),
      acts: [
        ClassicReceiptAction(
          text: l10n.clActUndo,
          run: () {
            unawaited(
              _k
                  .write(
                    ClassicKeymapStore.without(added.profiles, added.macros),
                  )
                  .catchError((Object e) {
                if (e is Problem && e.code == 'moved') {
                  widget.svc.toasts.show(
                    l10n,
                    k: 'info',
                    title: l10n.clKeymapUnmoved,
                  );
                } else {
                  widget.svc.toasts.toastError(l10n, e);
                }
                return (before: after, after: after);
              }),
            );
          },
        ),
      ],
    );
  }

  Future<void> _bring() async {
    final doc = _k.doc;
    final f = _found;
    final src = _from;
    if (doc == null || f == null || src == null || _importing) return;
    final l10n = AppLocalizations.of(context);
    final candidate = obj(f.answer['candidate']);
    final profile = rows(candidate['profiles']).firstOrNull;
    if (profile != null &&
        ClassicKeymapStore.isThere(doc, profile, rows(candidate['macros']))) {
      widget.svc.notices.tell(
        l10n,
        tone: 'warn',
        icon: 'alert',
        title: l10n.clKeymapHas,
      );
      return;
    }
    setState(() => _importing = true);
    try {
      final res = await _k.importFile(
        bytes: src.uploadBytes ?? Uint8List(0),
        vendor: f.vendor,
        rotation: f.rotation,
        keyboardLayout: f.keyboardLayout,
        sourceInstall: f.sourceInstall,
        sourceIndex: f.sourceIndex,
        sourceFile: f.sourceFile,
        candidateHash: val(f.answer['candidateHash']).isNotEmpty
            ? val(f.answer['candidateHash'])
            : null,
        sourceHash: val(f.answer['sourceHash']).isNotEmpty
            ? val(f.answer['sourceHash'])
            : null,
        allowPartial: f.answer['partial'] == true,
      );
      _done(res.before, res.after);
    } on Problem catch (e) {
      if (e.status == 409 &&
          e.details['reason'] != 'revision_conflict' &&
          e.code != 'moved') {
        if (mounted) setState(() => _importing = false);
        await (src.isUpload ? _look() : _choose(src));
        if (mounted && _found != null) {
          setState(() => _bad = l10n.clVendorChanged);
        }
        return;
      }
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openDetail() async {
    if (_openingDialog) return;
    _openingDialog = true;
    await _k.read();
    _openingDialog = false;
    if (!mounted || _k.doc == null) return;
    final before = _k.doc!;
    final src = _from;
    await showClassicVendorKeymapDialog(
      context: context,
      svc: widget.svc,
      index: _index,
      revision: (before['revision'] as num?)?.toInt() ?? 0,
      next: _isNext,
      onImport: (doc) {
        _k.adopt(doc);
        _done(before, doc);
      },
      start: src == null
          ? null
          : ClassicVendorStart(
              vendor: src.vendor,
              install: src.install,
              index: src.index,
              scheme: _scheme,
              uploadName: src.uploadName,
              uploadBytes: src.uploadBytes,
              qwerty: _qwerty,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final all = _sources ?? const <_VendorSource>[];
    final ld = _from?.vendor == 'ldplayer';
    final f = _found?.answer;
    final allRows = rows(f?['rows']);
    final kept = allRows.where((x) => x['supported'] == true).length;
    final left = allRows.where((x) => x['supported'] != true).toList();
    final importCount = f?['candidate'] != null ? kept : 0;
    final showUsRow = ld &&
        f != null &&
        (_qwerty || left.any((x) => x['reason'] == _layoutReason));

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageVendor,
      foot: ld && importCount > 0
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.clVendorFoot,
                    style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                  ),
                ),
                const SizedBox(width: 10),
                ClassicButton(
                  label: l10n.clVendorYes(importCount),
                  variant: ClassicButtonVariant.primary,
                  disabled: _looking || _importing || _k.doc == null,
                  busy: _importing,
                  onTap: () => unawaited(_bring()),
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClassicSection(
            first: true,
            title: l10n.clVendorFrom,
            trailing: ClassicButton(
              label: l10n.clVendorAgain,
              small: true,
              disabled: _sources == null,
              onTap: () => unawaited(_readSources()),
            ),
            children: [
              if (_sources == null)
                ClassicMeter(
                  progress: ClassicSteps.progressOf(l10n, '')
                      .copyWith(text: l10n.clVendorReading),
                ),
              for (var i = 0; i < all.length; i++)
                ClassicPickRow(
                  name: all[i].name,
                  note: all[i].note,
                  selected: _from?.id == all[i].id,
                  radio: true,
                  showDivider: i > 0,
                  onTap: () {
                    if (_from?.id != all[i].id) unawaited(_choose(all[i]));
                  },
                ),
              if (_sources != null && all.isEmpty)
                ClassicTip(l10n.clVendorNoSrc),
              if (_sourceBad.isNotEmpty) ClassicTip(_sourceBad, tone: 'bad'),
              const SizedBox(height: 12),
              ClassicButton(
                label: l10n.clVendorFile,
                iconName: 'file',
                wide: true,
                onTap: () => unawaited(_pickFile()),
              ),
              if (_sources != null && _from == null)
                ClassicTip(l10n.clVendorFileTip),
            ],
          ),
          if (ld && _from?.isUpload != true && _files != null)
            ClassicSection(
              title: l10n.clVendorWhich,
              children: [
                if (_files!.isNotEmpty)
                  ClassicChoice<String>(
                    value: _scheme.isEmpty ? null : _scheme,
                    groups: [
                      ClassicChoiceGroup(
                        items: [
                          for (final x in _files!)
                            ClassicChoiceItem(
                              value: val(x['id']),
                              label: _schemeName(l10n, val(x['name'])),
                            ),
                        ],
                      ),
                    ],
                    onChanged: (v) {
                      _scheme = v;
                      unawaited(_look());
                    },
                  )
                else
                  ClassicTip(l10n.clVendorNoScheme),
              ],
            ),
          if (_looking ||
              _from?.vendor == 'mumu' ||
              f != null ||
              _bad.isNotEmpty ||
              showUsRow ||
              (ld && left.isNotEmpty))
            ClassicSection(
              children: [
                if (_looking && f == null)
                  ClassicMeter(
                    progress: ClassicSteps.progressOf(l10n, '')
                        .copyWith(text: l10n.clVendorLooking),
                  ),
                if (_from?.vendor == 'mumu')
                  _VendorStateCard(
                    tone: 'warn',
                    title: l10n.clVendorMumu,
                  )
                else if (f != null)
                  _VendorStateCard(
                    tone: importCount > 0 ? 'ok' : 'warn',
                    title: importCount > 0
                        ? l10n.clVendorOk(importCount)
                        : l10n.clVendorNone,
                    text: left.isNotEmpty ? l10n.clVendorSkip(left.length) : '',
                  ),
                if (_bad.isNotEmpty) ClassicTip(_bad, tone: 'bad'),
                if (showUsRow)
                  ClassicLine(
                    name: l10n.clVendorQwerty,
                    note: l10n.clVendorQwertyNote,
                    control: ClassicSwitch(
                      value: _qwerty,
                      onChanged: (on) {
                        _qwerty = on;
                        unawaited(_look());
                      },
                    ),
                  ),
                if (ld && left.isNotEmpty)
                  ClassicFoldRow(
                    title: l10n.clVendorBadT(left.length),
                    child: Column(
                      children: [
                        for (var i = 0; i < left.length; i++)
                          _LostRow(
                            row: left[i],
                            next: _isNext,
                            showDivider: i > 0,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          if (_k.doc != null)
            ClassicSection(
              children: [
                ClassicEntryRow(
                  iconName: 'info',
                  label: l10n.clVendorDetail,
                  note: _isNext
                      ? l10n.clVendorDetailNote
                      : l10n.clVendorDetailOnly,
                  onTap: () => unawaited(_openDetail()),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _VendorStateCard extends StatelessWidget {
  const _VendorStateCard({
    required this.tone,
    required this.title,
    this.text = '',
  });

  final String tone;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final (bg, dot) = switch (tone) {
      'ok' => (tokens.okTint, tokens.okDot),
      'warn' => (tokens.warnTint, tokens.warnDot),
      _ => (tokens.well, tokens.ink3),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: tokens.textStyle(size: 14, weight: FontWeight.w600),
                ),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    text,
                    style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LostRow extends StatelessWidget {
  const _LostRow({
    required this.row,
    required this.next,
    required this.showDivider,
  });

  final Json row;
  final bool next;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final keysList = <String>{
      if (val(row['key']).isNotEmpty) val(row['key']),
      if (val(row['secondKey']).isNotEmpty) val(row['secondKey']),
      if (row['keys'] is List)
        for (final k in row['keys'] as List)
          if (val(k).isNotEmpty) val(k),
    }.map((k) => classicKeyName(l10n, k)).join(' ');
    final diags = rows(row['diagnostics']);
    final diagMsg = diags.isNotEmpty
        ? classicMacroDiagnostic(l10n, val(diags.first['code']))
        : '';
    var reason = classicRowDecision(l10n, row, next);
    if (reason.isEmpty) reason = diagMsg.isNotEmpty ? diagMsg : l10n.clVendorWhyNone;

    return Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: showDivider
          ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
          : null,
      child: Row(
        children: [
          if (keysList.isNotEmpty) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 34, maxWidth: 96),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.well,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.line),
                ),
                alignment: Alignment.center,
                child: Text(
                  keysList,
                  textAlign: TextAlign.center,
                  style: tokens.textStyle(size: 12.5),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reason, style: tokens.textStyle(size: 13)),
                Text(
                  classicControlName(l10n, val(row['kind'])),
                  style: tokens.textStyle(size: 12, color: tokens.ink3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

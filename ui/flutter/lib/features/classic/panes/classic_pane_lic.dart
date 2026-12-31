import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_comp.dart';
import 'classic_pane_parts.dart';

/// Component / Play Store / FrameGen license acceptance pane (`pane-lic.js`).
class ClassicPaneLic extends StatefulWidget {
  const ClassicPaneLic({super.key, required this.svc});

  final ClassicPaneServices svc;

  @override
  State<ClassicPaneLic> createState() => _ClassicPaneLicState();
}

class _ClassicPaneLicState extends State<ClassicPaneLic> {
  static const List<String> _sourceIds = [
    'auto',
    'googledownloads_cn',
    'tencent',
    'google',
    'custom',
  ];

  final TextEditingController _urlsCtrl = TextEditingController();
  final FocusNode _srcFocus = FocusNode();
  final ScrollController _licScroll = ScrollController();

  String _source = 'auto';
  bool _shop = false;
  bool _posting = false;
  bool _readingSource = true;
  ({String sig, String sha, String text, String from})? _shown;
  String _stage = 'read'; // wait | read | bad | text
  String _waitText = '';
  String _failTitle = '';
  String _failMessage = '';
  int _seq = 0;

  // FrameGen vendor terms state
  String _vendorSha = '';
  String _vendorText = '';
  String _vendorFrom = '';
  bool _vendorLoading = false;
  String _vendorFailTitle = '';
  String _vendorFailMessage = '';
  bool _vendorPosting = false;

  Json get _field => obj(widget.svc.pane.at?.field);
  String get _frameId => val(_field['frames']);
  bool get _isVendor => _frameId.isNotEmpty;
  String get _files => val(_field['files'], 'next');
  bool get _named => _field['named'] == true;
  bool get _playStore => _field['playStore'] == true;
  bool get _pick => _field['pick'] == true;

  @override
  void initState() {
    super.initState();
    if (_isVendor) {
      unawaited(_loadVendorTerms(_frameId));
    } else {
      _shop = _playStore;
      unawaited(_initGoogleLicense());
    }
  }

  @override
  void didUpdateWidget(covariant ClassicPaneLic oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextFrame = _frameId;
    if (_isVendor && nextFrame != _lastLoadedFrame) {
      unawaited(_loadVendorTerms(nextFrame));
    }
  }

  String _lastLoadedFrame = '';

  @override
  void dispose() {
    _seq++;
    _urlsCtrl.dispose();
    _srcFocus.dispose();
    _licScroll.dispose();
    super.dispose();
  }

  List<String> _splitUrls(String text) =>
      text.split(',').map((x) => x.trim()).where((x) => x.isNotEmpty).toList();

  ({String source, List<String> urls, String sig}) _pickSig() {
    final list = _source == 'custom' ? _splitUrls(_urlsCtrl.text) : const <String>[];
    return (source: _source, urls: list, sig: '$_source|${list.join(',')}');
  }

  String _sourceLabel(AppLocalizations l10n, String id) => switch (id) {
        'auto' => l10n.clLicAuto,
        'googledownloads_cn' => l10n.clLicCn,
        'tencent' => l10n.clLicTx,
        'google' => 'Google',
        'custom' => l10n.clLicOwn,
        _ => id,
      };

  Future<void> _initGoogleLicense() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    setState(() {
      _readingSource = true;
      _stage = 'read';
    });
    Json saved = const {};
    try {
      saved = await api.getComponentsSource();
    } catch (_) {}
    if (!mounted) return;
    final savedSrc = val(saved['source']);
    _source = _sourceIds.contains(savedSrc) ? savedSrc : 'auto';
    _urlsCtrl.text = (saved['mirror_urls'] is List)
        ? (saved['mirror_urls'] as List).whereType<String>().join(',')
        : '';
    setState(() => _readingSource = false);
    if (_pick) {
      _srcFocus.requestFocus();
    }
    unawaited(_loadLicense());
  }

  Future<void> _loadLicense() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    final p = _pickSig();
    if (_shown?.sig == p.sig) {
      setState(() {});
      return;
    }
    final n = ++_seq;
    _shown = null;
    if (p.source == 'custom' && p.urls.isEmpty) {
      setState(() {
        _stage = 'wait';
        _waitText = AppLocalizations.of(context).clLicWait;
      });
      return;
    }
    setState(() {
      _stage = 'read';
      _failTitle = '';
      _failMessage = '';
    });
    try {
      final v = await api.get('/components/license', {
        'source': p.source,
        if (p.urls.isNotEmpty) 'mirror_urls': p.urls,
      });
      if (!mounted || n != _seq) return;
      final text = val(v['license']);
      final sha = val(v['license_sha256']);
      if (text.isEmpty || sha.isEmpty) {
        throw Exception('');
      }
      final fromSrc = val(v['license_source']);
      setState(() {
        _shown = (
          sig: p.sig,
          sha: sha,
          text: text,
          from: fromSrc,
        );
        _stage = 'text';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_licScroll.hasClients) _licScroll.jumpTo(0);
      });
    } catch (e) {
      if (!mounted || n != _seq) return;
      final l10n = AppLocalizations.of(context);
      final msg = e is Problem
          ? [e.message, val(e.details['advice'], l10n.clLicBadNote)]
              .where((s) => s.isNotEmpty)
              .join('\n')
          : l10n.clLicBadNote;
      setState(() {
        _stage = 'bad';
        _failTitle = l10n.clLicBad;
        _failMessage = msg;
      });
    }
  }

  Future<void> _agreeAndFetch() async {
    final l10n = AppLocalizations.of(context);
    final api = widget.svc.store.api;
    if (api == null) return;
    final p = _pickSig();
    if (_shown == null || _shown!.sig != p.sig) {
      unawaited(_loadLicense());
      return;
    }
    if (widget.svc.diagnostics.activeJob('playstore-import') != null ||
        widget.svc.diagnostics.sending != null) {
      setState(() {
        _stage = 'bad';
        _failTitle = l10n.clLicRefused;
        _failMessage = l10n.clCompWait;
      });
      return;
    }
    setState(() {
      _posting = true;
      _failTitle = '';
      _failMessage = '';
    });
    final body = <String, dynamic>{
      'source': p.source,
      'mirror_urls': p.urls,
    };
    final fetchBody = <String, dynamic>{
      'accept_license': true,
      ...body,
      'license_sha256': _shown!.sha,
      if (_files == 'next' || _named) 'engine': _files,
    };
    try {
      await api.putComponentsSource(body);
      if (_files != 'next' &&
          _shop &&
          widget.svc.diagnostics.storeStatus?['ready'] != true) {
        fetchBody['play_store'] = true;
      }
      await widget.svc.diagnostics.startJob(api.fetchComponents(fetchBody));
      if (mounted) widget.svc.pane.back();
    } catch (e) {
      if (!mounted) return;
      final msg = e is Problem
          ? [e.message, val(e.details['advice'])]
              .where((s) => s.isNotEmpty)
              .join('\n')
          : e.toString();
      setState(() {
        _posting = false;
        _stage = 'bad';
        _failTitle = l10n.clLicRefused;
        _failMessage = msg;
      });
    }
  }

  Future<void> _loadVendorTerms(String id) async {
    _lastLoadedFrame = id;
    final api = widget.svc.store.api;
    if (api == null) return;
    setState(() {
      _vendorSha = '';
      _vendorText = '';
      _vendorFrom = '';
      _vendorLoading = true;
      _vendorFailTitle = '';
      _vendorFailMessage = '';
    });
    try {
      final v = await api.getFrameGenLicense(id);
      if (!mounted || _frameId != id) return;
      final text = val(v['license']);
      final sha = val(v['license_sha256']);
      if (text.isEmpty || sha.isEmpty) throw Exception('');
      final rt = widget.svc.diagnostics.frameRuntimes
          .where((x) => x['id'] == id)
          .firstOrNull;
      setState(() {
        _vendorText = text;
        _vendorSha = sha;
        _vendorFrom = val(rt?['name'], id);
        _vendorLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_licScroll.hasClients) _licScroll.jumpTo(0);
      });
    } catch (e) {
      if (!mounted || _frameId != id) return;
      final l10n = AppLocalizations.of(context);
      final msg = e is Problem
          ? [e.message, val(e.details['advice'], l10n.clLicVendor)]
              .where((s) => s.isNotEmpty)
              .join('\n')
          : l10n.clLicVendor;
      setState(() {
        _vendorLoading = false;
        _vendorFailTitle = l10n.clLicBad;
        _vendorFailMessage = msg;
      });
    }
  }

  Future<void> _agreeVendorTerms() async {
    if (_vendorSha.isEmpty || _vendorPosting) return;
    setState(() {
      _vendorPosting = true;
      _vendorFailTitle = '';
      _vendorFailMessage = '';
    });
    try {
      await widget.svc.diagnostics.fetchFrames(_frameId, _vendorSha);
      if (mounted) widget.svc.pane.back();
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final msg = e is Problem
          ? [e.message, val(e.details['advice'])]
              .where((s) => s.isNotEmpty)
              .join('\n')
          : e.toString();
      setState(() {
        _vendorPosting = false;
        _vendorFailTitle = l10n.clLicRefused;
        _vendorFailMessage = msg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);

    if (_isVendor) {
      final rt = widget.svc.diagnostics.frameRuntimes
          .where((x) => x['id'] == _frameId)
          .firstOrNull;
      final sizeText = rt != null
          ? ClassicFormat.shortBytes(rt['download_bytes'] as num?)
          : '';
      return ClassicPaneScaffold(
        svc: widget.svc,
        title: l10n.clPageLic,
        foot: Row(
          children: [
            Expanded(
              child: Text(
                sizeText,
                style: tokens.textStyle(
                  size: 12.5,
                  color: tokens.ink2,
                  tabular: true,
                ),
              ),
            ),
            ClassicButton(
              label: l10n.clLicNo,
              onTap: widget.svc.pane.back,
            ),
            const SizedBox(width: 8),
            ClassicButton(
              label: l10n.clLicYes,
              variant: ClassicButtonVariant.primary,
              disabled: _vendorSha.isEmpty || _vendorPosting,
              busy: _vendorPosting,
              onTap: () => unawaited(_agreeVendorTerms()),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_vendorLoading)
              ClassicMeter(progress: classicRoamingProgress(l10n.clLicIngAuto)),
            if (_vendorFailTitle.isNotEmpty)
              ClassicNoticeBanner(
                spec: ClassicNoticeSpec(
                  tone: 'err',
                  title: _vendorFailTitle,
                  text: _vendorFailMessage,
                  acts: [
                    ClassicNoticeBtn(
                      text: l10n.clActRetry,
                      onTap: () => unawaited(_loadVendorTerms(_frameId)),
                    ),
                  ],
                ),
              ),
            if (_vendorFrom.isNotEmpty && _vendorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Text(
                  l10n.clLicFrom(_vendorFrom),
                  style: tokens.textStyle(size: 12, color: tokens.ink3),
                ),
              ),
            if (_vendorText.isNotEmpty)
              _LicenseTextBox(
                controller: _licScroll,
                text: _vendorText,
                tokens: tokens,
              ),
          ],
        ),
      );
    }

    final locked = _readingSource || _posting;
    final p = _pickSig();
    final canAgree = !locked && _shown != null && _shown!.sig == p.sig;
    final readingMsg = (_source == 'auto' || _source == 'custom')
        ? l10n.clLicIngAuto
        : l10n.clLicIng(_sourceLabel(l10n, _source));

    return ListenableBuilder(
      listenable: widget.svc.diagnostics,
      builder: (context, _) {
        final storeReady = widget.svc.diagnostics.storeStatus?['ready'] == true;
        return ClassicPaneScaffold(
          svc: widget.svc,
          title: l10n.clPageLic,
          foot: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                ClassicPaneComp.sdkSize[_files] ?? '',
                style: tokens.textStyle(
                  size: 12.5,
                  color: tokens.ink2,
                  tabular: true,
                ),
              ),
              IntrinsicWidth(
                child: ClassicButton(
                  label: l10n.clLicNo,
                  onTap: widget.svc.pane.back,
                ),
              ),
              IntrinsicWidth(
                child: ClassicButton(
                  label: l10n.clLicYes,
                  variant: ClassicButtonVariant.primary,
                  disabled: !canAgree,
                  busy: _posting,
                  onTap: () => unawaited(_agreeAndFetch()),
                ),
              ),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClassicLine(
                name: l10n.clLicSrc,
                control: Focus(
                  focusNode: _srcFocus,
                  child: SizedBox(
                    width: 188,
                    child: ClassicChoice<String>(
                      value: _source,
                      disabled: locked,
                      groups: [
                        ClassicChoiceGroup(
                          items: [
                            for (final id in _sourceIds)
                              ClassicChoiceItem(
                                value: id,
                                label: _sourceLabel(l10n, id),
                              ),
                          ],
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _source = value);
                        unawaited(_loadLicense());
                      },
                    ),
                  ),
                ),
              ),
              if (_source == 'custom') ...[
                const SizedBox(height: 6),
                ClassicTextBox(
                  controller: _urlsCtrl,
                  mono: true,
                  disabled: locked,
                  placeholder: 'https://',
                  onSubmitted: (_) {
                    if (!_posting) unawaited(_loadLicense());
                  },
                ),
                ClassicTip(l10n.clLicMany, top: 6),
              ],
              if (_files != 'next' && !storeReady)
                ClassicLine(
                  name: l10n.clLicShop,
                  showDivider: true,
                  control: ClassicSwitch(
                    value: _shop,
                    label: l10n.clLicShop,
                    onChanged: (on) => setState(() => _shop = on),
                  ),
                ),
              if (_stage == 'wait')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    _waitText,
                    style: tokens.textStyle(size: 13, color: tokens.ink3),
                  ),
                ),
              if (_stage == 'read')
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: ClassicMeter(
                    progress: classicRoamingProgress(readingMsg),
                  ),
                ),
              if (_stage == 'bad')
                ClassicNoticeBanner(
                  spec: ClassicNoticeSpec(
                    tone: 'err',
                    title: _failTitle,
                    text: _failMessage,
                    acts: [
                      ClassicNoticeBtn(
                        text: l10n.clActRetry,
                        onTap: () {
                          _shown = null;
                          unawaited(_loadLicense());
                        },
                      ),
                    ],
                  ),
                ),
              if (_stage == 'text' && _shown != null) ...[
                if (_shown!.from.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    child: Text(
                      l10n.clLicFrom(_shown!.from),
                      style: tokens.textStyle(size: 12, color: tokens.ink3),
                    ),
                  ),
                _LicenseTextBox(
                  controller: _licScroll,
                  text: _shown!.text,
                  tokens: tokens,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LicenseTextBox extends StatelessWidget {
  const _LicenseTextBox({
    required this.controller,
    required this.text,
    required this.tokens,
  });

  final ScrollController controller;
  final String text;
  final ClassicTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180, maxHeight: 420),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.well,
        borderRadius: BorderRadius.circular(12),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: SingleChildScrollView(
        controller: controller,
        child: SelectableText(
          text,
          style: tokens.textStyle(
            size: 12.5,
            color: tokens.ink2,
            height: 1.6,
          ),
        ),
      ),
    );
  }
}

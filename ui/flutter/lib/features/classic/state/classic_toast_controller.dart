import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_notices.dart';

@immutable
class ClassicToastEntry {
  const ClassicToastEntry({
    required this.id,
    required this.k,
    required this.title,
    this.text = '',
    this.icon = '',
  });

  final int id;
  final String k; // bad | ok | busy | info
  final String title;
  final String text;
  final String icon;
}

/// Dialog-layer toast overlay + notice router (`internal/ui/web/js/ui.js`).
class ClassicToastController extends ChangeNotifier {
  ClassicToastController({
    required this.notices,
    Duration defaultDuration = const Duration(milliseconds: 4200),
    Duration errorDuration = const Duration(milliseconds: 6000),
  })  : _defaultDuration = defaultDuration,
        _errorDuration = errorDuration;

  static const int maxToasts = 4;

  final ClassicNotices notices;
  final Duration _defaultDuration;
  final Duration _errorDuration;

  int _dialogDepth = 0;
  int _nextId = 1;
  bool _disposed = false;
  final List<ClassicToastEntry> _toasts = [];
  final Map<int, Timer> _timers = {};

  bool get inDialog => _dialogDepth > 0;
  int get dialogDepth => _dialogDepth;
  List<ClassicToastEntry> get toasts => List.unmodifiable(_toasts);

  void enterDialog() {
    if (_disposed) return;
    _dialogDepth++;
    notifyListeners();
  }

  void leaveDialog() {
    if (_disposed || _dialogDepth <= 0) return;
    _dialogDepth--;
    if (_dialogDepth == 0 && _toasts.isNotEmpty) {
      dismissAll();
    } else {
      notifyListeners();
    }
  }

  void resetDialogs() {
    if (_disposed) return;
    _dialogDepth = 0;
    dismissAll();
  }

  /// Shows a toast inside active modal dialog layer, or falls back to [notices.tell].
  void show(
    AppLocalizations? l10n, {
    required String k,
    required String title,
    String text = '',
    String icon = '',
    bool forceDialog = false,
    String slot = '',
  }) {
    if (_disposed) return;
    if (forceDialog || inDialog || l10n == null) {
      _pushToast(k: k, title: title, text: text, icon: icon);
      return;
    }
    notices.tell(
      l10n,
      tone: k == 'bad' ? 'err' : k,
      title: title,
      text: text,
      icon: icon,
      slot: slot,
    );
  }

  /// Formats and reports an error (`ui.js` `toastError`).
  static String formatError(AppLocalizations l10n, Object error) {
    if (error is Problem) {
      if (error.message.isNotEmpty) return error.message;
      return switch (error.fault) {
        ManagerFault.managerChanged ||
        ManagerFault.sessionExpired =>
          l10n.clStripLost,
        _ => l10n.clStripBad,
      };
    }
    return error.toString();
  }

  void toastError(
    AppLocalizations l10n,
    Object error, {
    String? title,
    StackTrace? stackTrace,
    bool forceDialog = false,
  }) {
    if (_disposed) return;
    final msg = formatError(l10n, error);
    final headline =
        (title != null && title.isNotEmpty) ? title : l10n.clStripBad;
    if (forceDialog || inDialog) {
      _pushToast(k: 'bad', title: headline, text: msg, icon: 'warn');
      return;
    }
    notices.tell(
      l10n,
      tone: 'err',
      title: headline,
      text: msg,
      icon: 'warn',
    );
  }

  void _pushToast({
    required String k,
    required String title,
    String text = '',
    String icon = '',
  }) {
    if (_disposed) return;
    final id = _nextId++;
    _toasts.add(
      ClassicToastEntry(
        id: id,
        k: k,
        title: title,
        text: text,
        icon: icon,
      ),
    );
    while (_toasts.length > maxToasts) {
      final dropped = _toasts.removeAt(0);
      _timers.remove(dropped.id)?.cancel();
    }
    final dur = k == 'bad' ? _errorDuration : _defaultDuration;
    if (dur > Duration.zero) {
      _timers[id] = Timer(dur, () => dismiss(id));
    }
    notifyListeners();
  }

  void dismiss(int id) {
    if (_disposed) return;
    _timers.remove(id)?.cancel();
    final before = _toasts.length;
    _toasts.removeWhere((t) => t.id == id);
    if (_toasts.length != before) {
      notifyListeners();
    }
  }

  void dismissAll() {
    if (_disposed) return;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    if (_toasts.isNotEmpty) {
      _toasts.clear();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}

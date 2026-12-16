import 'dart:async';

import 'package:flutter/widgets.dart';
import '../domain/values.dart';

typedef EditorBuilder = Widget Function(BuildContext, ValueChanged<Json?>);

/// A single route, completer and discard decision live and die together.
final class EditorSession {
  EditorSession({
    required this.build,
    required this.inline,
    required this.dirty,
    this.isWriting,
  });
  final EditorBuilder build;
  final bool inline;
  final bool Function() dirty;
  final bool Function()? isWriting;
  final _result = Completer<Json?>();
  bool _confirming = false;

  Future<Json?> get result => _result.future;

  Future<bool> canDismiss(Future<bool> Function() ask) async {
    if (_result.isCompleted || _confirming || (isWriting?.call() ?? false)) {
      return false;
    }
    if (!dirty()) return true;
    _confirming = true;
    try {
      return await ask() &&
          !_result.isCompleted &&
          !(isWriting?.call() ?? false);
    } finally {
      _confirming = false;
    }
  }

  void finish(Json? result) {
    if (!_result.isCompleted) _result.complete(result);
  }
}

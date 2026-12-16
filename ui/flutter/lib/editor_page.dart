part of 'main.dart';

extension EditorPages on ShellState {
  Future<Json?> _openEditor(
    EditorBuilder build, {
    required bool Function() dirty,
    bool inline = false,
    bool Function()? isWriting,
  }) async {
    if (!mounted || _editor != null) return null;
    final session = EditorSession(
      build: build,
      inline: inline,
      dirty: dirty,
      isWriting: isWriting,
    );
    redraw(() {
      _editor = session;
      releasePane();
    });
    if (!inline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _editor == session) {
          _editorShortcutsFocus.requestFocus();
        }
      });
    }
    return session.result;
  }

  Future<viewer_ui.AppExitResponse> requestEditorExit() async {
    if (_editor == null || await _closeEditor(null)) {
      return viewer_ui.AppExitResponse.exit;
    }
    return viewer_ui.AppExitResponse.cancel;
  }

  Future<bool> _closeEditor(Json? result) async {
    final current = _editor;
    if (!mounted || current == null || busy.contains('save-instance')) {
      return false;
    }
    if (result == null &&
        !await current.canDismiss(
          () => confirm(
            strings.discardChangesTitle,
            strings.discardChangesWarning,
            ok: strings.discard,
          ),
        )) {
      return false;
    }
    if (!mounted || current != _editor) return false;
    redraw(() => _editor = null);
    current.finish(result);
    return true;
  }
}

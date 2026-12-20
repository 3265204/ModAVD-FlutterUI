import 'package:path/path.dart' as paths;

/// The packaged Go adapter hands the child an inherited, single-use pipe.
/// It deliberately does not publish the legacy diagnostic session file.
enum ManagerLaunch {
  managed,
  packageEntryOnly,
  diagnostics;

  /// Only a standalone diagnostics window can choose a different manager.
  /// The installed manager owns its authenticated connection lifecycle.
  bool get permitsManualConnection => this == diagnostics;

  static const managedFlag = '--managed-session';
  static const _runner = 'modavd_fluent.exe';
  static const _linuxRunner = 'modavd_fluent';
  static final _win = paths.Context(style: paths.Style.windows);
  static final _posix = paths.Context(style: paths.Style.posix);

  static String runnerFor(String root, {bool windows = true}) => windows
      ? _win.join(root, 'ui', 'flutter', _runner)
      : _posix.join(root, 'ui', 'flutter', _linuxRunner);

  static String? packageRoot(String executable, {bool windows = true}) {
    if (!windows) {
      final uiFolder = _posix.dirname(_posix.dirname(executable));
      final root = _posix.dirname(uiFolder);
      if (!_posix.isAbsolute(root) ||
          !_posix.equals(runnerFor(root, windows: false), executable)) {
        return null;
      }
      return root;
    }
    final uiFolder = _win.dirname(_win.dirname(executable));
    final root = _win.dirname(uiFolder);
    if (!RegExp(r'^[A-Za-z]:\\').hasMatch(root) ||
        !_win.equals(runnerFor(root), executable)) {
      return null;
    }
    return root;
  }

  static ManagerLaunch detect({
    required bool windows,
    bool linux = false,
    required String executable,
    required List<String> arguments,
  }) {
    if (!windows && !linux) return diagnostics;
    if (arguments.length == 1 && arguments.single == managedFlag) {
      return managed;
    }
    // Missing/malformed bootstrap never enables a different transport.
    if (arguments.contains(managedFlag) ||
        packageRoot(executable, windows: windows) != null) {
      return packageEntryOnly;
    }
    return diagnostics;
  }
}

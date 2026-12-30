import 'dart:io';

import 'package:path/path.dart' as paths;

/// Standalone FlutterUI launch configuration.
///
/// The frontend connects to an upstream ModAVDManager backend exclusively over
/// the standardized local HTTP API v1 (`--root <dir> --no-window` +
/// `ui-*.json` discovery).
final class ManagerLaunch {
  const ManagerLaunch({this.initialRoot, this.autoConnect = false});

  /// Optional ModAVD installation root from `--root` or adjacent detection.
  final String? initialRoot;

  /// When true, the app starts connecting (and launching the backend if
  /// needed) automatically on startup.
  final bool autoConnect;

  static final _win = paths.Context(style: paths.Style.windows);
  static final _posix = paths.Context(style: paths.Style.posix);

  static String managerExecutableName({
    required bool windows,
    bool macOS = false,
  }) {
    if (windows) return 'ModAVD.exe';
    if (macOS) return 'ModAVD';
    return 'modavd-gui';
  }

  /// Launch order is only a preference. Either official binary may already
  /// own the HTTP listener. A final symlink is never a manager binary.
  static Iterable<String> macCandidates(String root) =>
      [
        _posix.join(root, 'ModAVD'),
        _posix.join(root, 'ModAVD.app', 'Contents', 'MacOS', 'ModAVD'),
        _posix.join(root, 'tools', 'modavd-manager'),
        _posix.join(root, '.modavd-manager.noindex', 'ModAVD'),
      ].where(
        (p) =>
            FileSystemEntity.typeSync(p, followLinks: false) ==
            FileSystemEntityType.file,
      );

  static String executablePath(
    String root, {
    required bool windows,
    bool macOS = false,
  }) {
    final ctx = windows ? _win : _posix;
    final primary = ctx.join(
      root,
      managerExecutableName(windows: windows, macOS: macOS),
    );
    if (!windows && macOS) return macCandidates(root).firstOrNull ?? primary;
    return primary;
  }

  /// Parses `--root <path>` or `--root=<path>` from CLI arguments.
  static String? parseRootArgument(List<String> arguments) {
    for (var i = 0; i < arguments.length; i++) {
      final arg = arguments[i];
      if (arg == '--root' && i + 1 < arguments.length) {
        final next = arguments[i + 1].trim();
        if (next.isNotEmpty) return next;
      } else if (arg.startsWith('--root=')) {
        final value = arg.substring('--root='.length).trim();
        if (value.isNotEmpty) return value;
      }
    }
    return null;
  }

  /// Candidate ModAVD installation directories relative to the Flutter runner
  /// binary (either placed directly in `<root>/` or in `<root>/ui/flutter/`).
  static List<String> candidateRootsForExecutable(
    String executable, {
    required bool windows,
  }) {
    final ctx = windows ? _win : _posix;
    final trimmed = executable.trim();
    if (trimmed.isEmpty) return const [];
    final normalized = ctx.normalize(trimmed);
    final exeDir = ctx.dirname(normalized);
    final candidates = <String>[];
    if (_isValidRootShape(exeDir, windows: windows)) {
      candidates.add(exeDir);
    }
    final parent = ctx.dirname(exeDir);
    final grandParent = ctx.dirname(parent);
    final isUiFlutter = windows
        ? ctx.basename(exeDir).toLowerCase() == 'flutter' &&
              ctx.basename(parent).toLowerCase() == 'ui'
        : ctx.basename(exeDir) == 'flutter' && ctx.basename(parent) == 'ui';
    if (isUiFlutter && _isValidRootShape(grandParent, windows: windows)) {
      candidates.add(grandParent);
    }
    return candidates;
  }

  static bool _isValidRootShape(String dir, {required bool windows}) {
    if (windows) {
      return RegExp(r'^[A-Za-z]:\\').hasMatch(dir) && dir.length > 3;
    }
    return _posix.isAbsolute(dir) && dir.length > 1;
  }

  static bool _hasManagerInstallation(
    String dir, {
    required bool windows,
    bool macOS = false,
  }) {
    final ctx = windows ? _win : _posix;
    final exe = File(executablePath(dir, windows: windows, macOS: macOS));
    final sdk = Directory(ctx.join(dir, 'sdk'));
    return exe.existsSync() && sdk.existsSync();
  }

  /// Detects startup launch parameters from CLI args or adjacent installation.
  static ManagerLaunch detect({
    required bool windows,
    bool linux = false,
    bool macOS = false,
    required String executable,
    required List<String> arguments,
    bool Function(String dir)? isValidInstall,
  }) {
    final explicitRoot = parseRootArgument(arguments);
    if (explicitRoot != null) {
      return ManagerLaunch(initialRoot: explicitRoot, autoConnect: true);
    }
    if (!windows && !linux && !macOS) {
      return const ManagerLaunch();
    }
    final check =
        isValidInstall ??
        (dir) => _hasManagerInstallation(dir, windows: windows, macOS: macOS);
    for (final candidate in candidateRootsForExecutable(
      executable,
      windows: windows,
    )) {
      if (check(candidate)) {
        return ManagerLaunch(initialRoot: candidate, autoConnect: true);
      }
    }
    return const ManagerLaunch();
  }
}

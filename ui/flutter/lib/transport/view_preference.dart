import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as path;

/// Per-user, client-only settings (view mode and last-used ModAVD root path).
/// Never stores session tokens or writes inside the selected manager root.
abstract final class ViewPreference {
  static Directory? get _configDir {
    if (Platform.isWindows) {
      final appData = Platform.environment['LOCALAPPDATA'];
      if (appData == null || !path.isAbsolute(appData)) return null;
      return Directory(path.join(appData, 'ModAVDFluent'));
    }
    if (Platform.isLinux) {
      final xdg = Platform.environment['XDG_CONFIG_HOME'];
      final home = Platform.environment['HOME'];
      final base = (xdg != null && path.isAbsolute(xdg))
          ? xdg
          : (home != null && path.isAbsolute(home))
          ? path.join(home, '.config')
          : null;
      if (base == null) return null;
      return Directory(path.join(base, 'ModAVDFluent'));
    }
    if (Platform.isMacOS) {
      final home = Platform.environment['HOME'];
      if (home == null || !path.isAbsolute(home)) return null;
      return Directory(
        path.join(home, 'Library', 'Application Support', 'ModAVDFluent'),
      );
    }
    return null;
  }

  static File? _fileNamed(String name) {
    final dir = _configDir;
    return dir == null ? null : File(path.join(dir.path, name));
  }

  static File? get _file => _fileNamed('layout.txt');
  static File? get _lastRootFile => _fileNamed('last_root.txt');

  static Future<bool> read() async {
    try {
      final f = _file;
      if (f == null ||
          await FileSystemEntity.type(f.parent.path, followLinks: false) !=
              FileSystemEntityType.directory ||
          await FileSystemEntity.type(f.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await f.length() > 8) {
        return false;
      }
      return (await f.readAsString()).trim() == 'tiles';
    } on FileSystemException {
      return false;
    } on FormatException {
      return false;
    }
  }

  static Future<String?> readLastRoot() async {
    try {
      final f = _lastRootFile;
      if (f == null ||
          await FileSystemEntity.type(f.parent.path, followLinks: false) !=
              FileSystemEntityType.directory ||
          await FileSystemEntity.type(f.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await f.length() > 4096) {
        return null;
      }
      final value = (await f.readAsString()).trim();
      if (value.isEmpty || value.contains('\n') || value.contains('\r')) {
        return null;
      }
      return value;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  static Future<void> _lastWrite = Future.value();

  static void _write(File? target, String content) => unawaited(
    _lastWrite = _lastWrite.then((_) async {
      try {
        if (target == null) return;
        final folderType = await FileSystemEntity.type(
          target.parent.path,
          followLinks: false,
        );
        if (folderType == FileSystemEntityType.notFound) {
          await target.parent.create(recursive: true);
        } else if (folderType != FileSystemEntityType.directory) {
          return;
        }
        final type = await FileSystemEntity.type(
          target.path,
          followLinks: false,
        );
        if (type == FileSystemEntityType.notFound ||
            type == FileSystemEntityType.file) {
          await target.writeAsString(content, flush: true);
        }
      } on FileSystemException {
        // The current session can still proceed on a read-only profile.
      }
    }),
  );

  static void save(bool tiles) => _write(_file, tiles ? 'tiles' : 'list');

  static void saveLastRoot(String root) {
    final clean = root.trim();
    if (clean.isEmpty ||
        clean.length > 4096 ||
        clean.contains('\n') ||
        clean.contains('\r')) {
      return;
    }
    _write(_lastRootFile, clean);
  }
}

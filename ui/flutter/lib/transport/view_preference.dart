import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as path;

/// Per-user, client-only setting. Never reads/writes the selected manager root.
abstract final class ViewPreference {
  static File? get _file {
    if (Platform.isWindows) {
      final appData = Platform.environment['LOCALAPPDATA'];
      if (appData == null || !path.isAbsolute(appData)) return null;
      return File(path.join(appData, 'ModAVDFluent', 'layout.txt'));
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
      return File(path.join(base, 'ModAVDFluent', 'layout.txt'));
    }
    return null;
  }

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

  static Future<void> _lastWrite = Future.value();
  static void save(bool tiles) => unawaited(
    _lastWrite = _lastWrite.then((_) async {
      try {
        final f = _file;
        if (f == null) return;
        final folderType = await FileSystemEntity.type(
          f.parent.path,
          followLinks: false,
        );
        if (folderType == FileSystemEntityType.notFound) {
          await f.parent.create();
        } else if (folderType != FileSystemEntityType.directory) {
          return;
        }
        final type = await FileSystemEntity.type(f.path, followLinks: false);
        if (type == FileSystemEntityType.notFound ||
            type == FileSystemEntityType.file) {
          await f.writeAsString(tiles ? 'tiles' : 'list', flush: true);
        }
      } on FileSystemException {
        // The current session can still switch modes on a read-only profile.
      }
    }),
  );
}

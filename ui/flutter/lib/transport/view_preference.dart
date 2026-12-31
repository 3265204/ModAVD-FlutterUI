import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;

import '../domain/next_games.dart';
import '../domain/values.dart';

/// Per-user, client-only settings (view mode and last-used ModAVD root path).
/// Never stores session tokens or writes inside the selected manager root.
abstract final class ViewPreference {
  static ClientFiles get local => ClientFiles(_configDir);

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
  static File? get _themeStyleFile => _fileNamed('theme_style.txt');

  static Future<String> readThemeStyle() async {
    try {
      final f = _themeStyleFile;
      if (f == null ||
          await FileSystemEntity.type(f.parent.path, followLinks: false) !=
              FileSystemEntityType.directory ||
          await FileSystemEntity.type(f.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await f.length() > 32) {
        return 'fluent';
      }
      final value = (await f.readAsString()).trim();
      return value == 'classic' ? 'classic' : 'fluent';
    } on FileSystemException {
      return 'fluent';
    } on FormatException {
      return 'fluent';
    }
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

  static void saveThemeStyle(String style) =>
      _write(_themeStyleFile, style == 'classic' ? 'classic' : 'fluent');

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

/// Small, client-only files. Write atomically before closing a welcome
/// dialog, without requiring a connected manager or a writable workspace.
final class ClientFiles {
  const ClientFiles(this.directory);
  final Directory? directory;

  Json? _read(String name) {
    final folder = directory;
    if (folder == null) return null;
    final file = File(path.join(folder.path, name));
    final kind = FileSystemEntity.typeSync(file.path, followLinks: false);
    if (kind == FileSystemEntityType.notFound) return null;
    if (FileSystemEntity.typeSync(folder.path, followLinks: false) !=
            FileSystemEntityType.directory ||
        kind != FileSystemEntityType.file ||
        file.lengthSync() > 1 << 20) {
      throw const FileSystemException('Invalid preferences file');
    }
    final value = jsonDecode(file.readAsStringSync());
    if (value is! Json) throw const FormatException('Expected an object');
    return value;
  }

  void _replace(String name, Json value) {
    final folder = directory;
    if (folder == null) {
      throw const FileSystemException('Missing client directory');
    }
    folder.createSync(recursive: true);
    final target = path.join(folder.path, name);
    final kind = FileSystemEntity.typeSync(target, followLinks: false);
    if (FileSystemEntity.typeSync(folder.path, followLinks: false) !=
            FileSystemEntityType.directory ||
        !(kind == FileSystemEntityType.file ||
            kind == FileSystemEntityType.notFound)) {
      throw const FileSystemException('Invalid preferences path');
    }
    final temp = folder.createTempSync('.local-');
    try {
      final data = utf8.encode(jsonEncode(value));
      if (data.length > 1 << 20) {
        throw const FileSystemException('Preferences too large');
      }
      final file = File(path.join(temp.path, name));
      file.writeAsBytesSync(data, flush: true);
      file.renameSync(target);
    } finally {
      temp.deleteSync(recursive: true);
    }
  }

  ({String theme, String language}) appearance() {
    Json stored;
    try {
      stored = _read('welcome.json') ?? {};
    } on Object {
      stored = {};
    }
    final theme = val(stored['theme']), language = val(stored['language']);
    return (
      theme: const {'system', 'dark', 'light'}.contains(theme)
          ? theme
          : 'system',
      language: const {'auto', 'zh-CN', 'en'}.contains(language)
          ? language
          : 'auto',
    );
  }

  void saveAppearance(String theme, String language) =>
      _replace('welcome.json', {'theme': theme, 'language': language});

  String themeStyle() {
    try {
      final stored = _read('theme_style.json');
      final style = val(stored?['style']);
      return style == 'classic' ? 'classic' : 'fluent';
    } on Object {
      return 'fluent';
    }
  }

  void saveThemeStyle(String style) => _replace('theme_style.json', {
    'style': style == 'classic' ? 'classic' : 'fluent',
  });

  Map<String, bool> workspaceLayouts() {
    try {
      final stored = _read('workspace_layouts.json');
      return {
        for (final style in ['classic', 'fluent'])
          if (stored?[style] case final bool cards) style: cards,
      };
    } on Object {
      return {};
    }
  }

  void saveWorkspaceLayouts(Map<String, bool> layouts) =>
      _replace('workspace_layouts.json', layouts);

  List<GameShortcut> games() {
    final data = _read('games.json');
    if (data == null) return [];
    final entries = data['games'];
    if (entries is! List) throw const FormatException('Expected a list');
    return [for (final entry in entries) ?GameShortcut.parse(obj(entry))];
  }

  void changeGame(GameShortcut shortcut, {bool remove = false}) {
    _replace('games.json', {
      'games': [
        if (!remove) shortcut.toJson(),
        for (final other in games())
          if (!shortcut.sameAs(other)) other.toJson(),
      ],
    });
  }
}

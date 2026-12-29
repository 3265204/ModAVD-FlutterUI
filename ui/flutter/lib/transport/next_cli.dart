import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/next_workspace.dart';
import '../domain/values.dart';

abstract interface class NextHost {
  Future<Json> request(String method, [Json? arguments]);
  Future<Json> run(Workspace root, List<String> args);
}

Json decodeNextReply(List<int> bytes, int exit) {
  final Json reply;
  try {
    reply = obj(jsonDecode(utf8.decode(bytes)));
  } on FormatException {
    throw NextError.invalid;
  }
  final error = obj(reply['error']), data = reply['data'];
  if (error.isNotEmpty) {
    throw NextError.fromCode(obj(error['details'])['reason'] ?? error['code']);
  }
  if (data is! Json || reply['error'] != null) throw NextError.invalid;
  // The CLI may have started the VM but failed to launch the requested app.
  if (obj(data['app'])['ok'] == false) throw NextError.game;
  if (reply['ok'] != true || exit != 0) throw NextError.invalid;
  return data;
}

/// Only the same signed application supplies tools. No shell, PATH lookup,
/// inherited display overrides, server addresses, stdout or error strings in UI.
final class BundledNextHost implements NextHost {
  static const _channel = MethodChannel('modavd/next');

  void menu(void Function(String)? handle) {
    _channel.setMethodCallHandler(
      handle == null
          ? null
          : (call) async {
              if (call.method == 'shortcut' && call.arguments is String) {
                handle(call.arguments as String);
              }
            },
    );
  }

  @override
  Future<Json> request(String method, [Json? arguments]) async {
    try {
      final value = await _channel.invokeMethod<String>(
        method,
        arguments == null ? null : jsonEncode(arguments),
      );
      return value == null ? {} : obj(jsonDecode(value));
    } on PlatformException catch (e) {
      throw NextError.fromCode(e.code);
    } on MissingPluginException {
      throw NextError.bundle;
    } on FormatException {
      throw NextError.invalid;
    }
  }

  @override
  Future<Json> run(Workspace root, List<String> args) async {
    final tools = await request('validate', {'path': root.path, 'id': root.id});
    final cli = tools['cli'], home = tools['home'], peer = tools['peer'];
    if (cli is! String ||
        !p.isAbsolute(cli) ||
        home is! String ||
        !p.isAbsolute(home)) {
      throw NextError.bundle;
    }
    final environment = {
      'PATH': '/usr/bin:/bin:/usr/sbin:/sbin',
      'HOME': home,
      'CFFIXED_USER_HOME': home,
      'LANG': 'en_US.UTF-8',
      'MODAVD_NEXT_DISPLAY': 'NextDisplay.app',
      if (peer is String && RegExp(r'^[0-9a-f]{16}$').hasMatch(peer))
        'MODAVD_NEXT_PEER_MANIFEST': peer,
    };
    final seconds = switch (args.first) {
      'create' => 1500,
      'install' => 1000,
      'start' || 'play' => 420,
      'stop' || 'delete' => 150,
      'help' => 8,
      'shell' => 30,
      _ => 45,
    };
    try {
      // Do not terminate a boot or a synchronized shutdown at the UI deadline.
      // The worker continues draining both pipes and reaps the child.
      return await _execute(
        cli,
        root.path,
        args,
        environment,
      ).timeout(Duration(seconds: seconds));
    } on TimeoutException {
      throw NextError.timeout;
    } on IOException {
      throw NextError.failed;
    }
  }

  Future<Json> _execute(
    String cli,
    String cwd,
    List<String> args,
    Map<String, String> environment,
  ) async {
    final process = await Process.start(
      cli,
      ['--root', '.', '--quiet', '--json', ...args],
      workingDirectory: cwd,
      environment: environment,
      includeParentEnvironment: false,
    );
    final limit = args.first == 'shell' ? 16 << 20 : 4 << 20;
    final output = BytesBuilder(copy: false);
    var overflow = false;
    await Future.wait<void>([
      process.stdin.close(),
      process.stderr.drain<void>(),
      process.stdout.forEach((bytes) {
        if (output.length + bytes.length > limit) overflow = true;
        if (!overflow) output.add(bytes);
      }),
    ]);
    final exit = await process.exitCode;
    if (overflow) throw NextError.invalid;
    return decodeNextReply(output.takeBytes(), exit);
  }
}

Future<void> checkLocalApk(String path) async {
  try {
    final file = File(path);
    if (!p.isAbsolute(path) ||
        p.extension(path).toLowerCase() != '.apk' ||
        await FileSystemEntity.type(path, followLinks: false) !=
            FileSystemEntityType.file) {
      throw NextError.apk;
    }
    final size = await file.length();
    if (size < 1 || size > 4 << 30) throw NextError.apk;
  } on IOException {
    throw NextError.apk;
  }
}

import 'dart:convert';
import 'dart:typed_data';

import '../../application/manager_actions.dart';
import '../../backend.dart';
import '../../domain/instance_target.dart';

const maximumMappingBytes = 8 * 1024 * 1024;

final class InvalidMappingFile implements Exception {
  const InvalidMappingFile({this.tooLarge = false});
  final bool tooLarge;
}

final class MappingReviewExpired implements Exception {
  const MappingReviewExpired();
}

enum MappingSupportSource { live, offline, unknown }

Set<String> _keys(Object? raw) => Set.unmodifiable(
  raw is List
      ? raw.whereType<String>().where((id) => id.trim().isNotEmpty)
      : const <String>[],
);

/// Do not infer runtime support from offline editing capabilities or an
/// unknown protocol, even when a future service sends familiar action IDs.
final class MappingCapabilities {
  MappingCapabilities.read(Json row)
    : protocol = row['protocol'] is int ? row['protocol'] : null,
      source = switch (row['source']) {
        'live' => MappingSupportSource.live,
        'offline' => MappingSupportSource.offline,
        _ => MappingSupportSource.unknown,
      },
      execute = _keys(row['execute']),
      edit = _keys(row['edit']),
      guestKeys = _keys(row['guestKeys']);
  final int? protocol;
  final MappingSupportSource source;
  final Set<String> execute, edit, guestKeys;
  bool get guestEscape =>
      protocol == 1 &&
      execute.contains('guestKey.v1') &&
      edit.contains('guestKey.v1') &&
      guestKeys.contains('ESCAPE');
}

/// Freeze the selected file data so a later edit or path replacement cannot
/// change what is imported. The Go service still validates the exchange format.
final class NativeMappingSource {
  NativeMappingSource._(this.name, this._document);
  final String name;
  final Json _document;
  static Future<NativeMappingSource> load(
    String name,
    Stream<List<int>> stream,
  ) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (chunk.length > maximumMappingBytes - bytes.length) {
        throw const InvalidMappingFile(tooLarge: true);
      }
      bytes.add(chunk);
    }
    return NativeMappingSource.read(name, bytes.takeBytes());
  }

  factory NativeMappingSource.read(String name, Uint8List bytes) {
    if (bytes.length > maximumMappingBytes) {
      throw const InvalidMappingFile(tooLarge: true);
    }
    try {
      final doc = jsonDecode(utf8.decode(bytes));
      if (doc is! Json) throw const InvalidMappingFile();
      return NativeMappingSource._(name, doc);
    } on FormatException {
      throw const InvalidMappingFile();
    }
  }
}

/// Target, revision and source are part of the review, never taken from the
/// currently selected emulator after a native picker or dialog closes.
final class MappingTransfer {
  MappingTransfer(this._actions, Json row, this.revision, this._visible)
    : _target = InstanceTarget.capture(_actions.owner, row);
  final ManagerActions _actions;
  final bool Function() _visible;
  final InstanceTarget _target;
  final int? revision;
  String get _instance => '/instances/${_target.index}';
  String get _route => '$_instance/keymap';
  bool _imported = false;
  bool get current => _actions.writable && _visible();

  Future<bool> _stillTarget() async {
    if (!current) return false;
    final row = await _actions.preflight(_instance);
    if (row == null || !current) return false;
    if (!_target.matches(_actions.owner, row)) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    return true;
  }

  Future<MappingCapabilities?> capabilities() async {
    if (!await _stillTarget()) return null;
    final result = await _actions.preflight('$_route/capabilities');
    return result == null || !current ? null : MappingCapabilities.read(result);
  }

  Future<ActionReceipt?> importCopy(NativeMappingSource reviewed) async {
    if (_imported || !current) return null;
    _imported = true;
    if (!await _stillTarget()) return null;
    final doc = await _actions.preflight(_route);
    if (doc == null || !current) return null;
    if (revision == null || doc['revision'] != revision) {
      throw const MappingReviewExpired();
    }
    return _actions.submit(
      '$_route/import',
      query: {'revision': '$revision'},
      body: reviewed._document,
    );
  }
}

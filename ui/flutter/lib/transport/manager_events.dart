import 'dart:convert';

import '../domain/manager_problem.dart';
import '../domain/values.dart';

typedef Event = ({String name, Json data});

/// Same upper bound as a JSON response, enforced before LineSplitter can
/// buffer a corrupt, never-terminated record. CR, LF and CRLF may straddle
/// HTTP chunks. An empty line, not a TCP read boundary, commits one event.
Stream<List<int>> _boundedFrames(Stream<List<int>> input, int limit) async* {
  int bytes = 0;
  bool lineEmpty = true, afterCR = false;
  await for (final chunk in input) {
    for (final byte in chunk) {
      if (afterCR && byte == 10) {
        afterCR = false;
        continue;
      }
      afterCR = byte == 13;
      if (afterCR || byte == 10) {
        if (lineEmpty) bytes = 0;
        lineEmpty = true;
      } else {
        lineEmpty = false;
      }
      if (++bytes > limit) {
        throw const Problem.local(ManagerFault.responseTooLarge);
      }
    }
    yield chunk;
  }
}

Stream<Event> managerEvents(
  Stream<List<int>> input, {
  int maximum = 8 << 20,
}) async* {
  var name = '';
  final payload = StringBuffer();
  try {
    await for (final line in _boundedFrames(
      input,
      maximum,
    ).transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        if (name.isNotEmpty && payload.isNotEmpty) {
          final value = jsonDecode(payload.toString());
          if (value is! Json) {
            throw const Problem.local(ManagerFault.invalidJsonResponse);
          }
          yield (name: name, data: value);
        }
        payload.clear();
        name = '';
        continue;
      }
      if (line.startsWith(':')) continue;
      final colon = line.indexOf(':');
      if (colon < 0) continue;
      final field = line.substring(0, colon);
      var value = line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
      switch (field) {
        case 'event':
          name = value;
        case 'data':
          payload.writeln(value);
      }
    }
    // Ignore an incomplete final record. A reconnect obtains fresh snapshots.
  } on FormatException {
    throw const Problem.local(ManagerFault.invalidJsonResponse);
  }
}

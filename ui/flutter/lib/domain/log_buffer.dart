enum LogKind { emulator, logcat, crash }

enum LogLevel { verbose, debug, info, warning, error, fatal }

/// A physical line, including its original line ending. A stack continuation
/// can travel with its record when filtering without inventing a severity.
typedef LogLine = ({String text, LogLevel? level, LogLevel? recordLevel});

final _lines = RegExp(r'[^\r\n]*(?:\r\n|\n|\r|$)');
final _logcat = RegExp(
  r'^\d{2}-\d{2}[ \t]+\d{2}:\d{2}:\d{2}(?:\.\d+)?[ \t]+'
  r'(?:(?:\d+[ \t]+){2})?([VDIWEFA])[ \t]+[^:\r\n]+:',
);
final _emulator = RegExp(
  r'^(VERBOSE|TRACE|DEBUG|INFO|WARN(?:ING)?|ERROR|FATAL|PANIC)(?=[ \t|:\r\n]|$)',
);
final _stack = RegExp(
  r'^(?:[ \t]+(?:at[ \t]|\.{3}[ \t]+\d+[ \t]+more\b)'
  r'|(?:Caused by:|Suppressed:))',
);

LogLevel? _readLevel(String text, LogKind kind) =>
    switch ((kind == LogKind.emulator ? _emulator : _logcat)
        .firstMatch(text)
        ?.group(1)) {
      'V' || 'VERBOSE' || 'TRACE' => LogLevel.verbose,
      'D' || 'DEBUG' => LogLevel.debug,
      'I' || 'INFO' => LogLevel.info,
      'W' || 'WARN' || 'WARNING' => LogLevel.warning,
      'E' || 'ERROR' => LogLevel.error,
      'A' || 'F' || 'FATAL' || 'PANIC' => LogLevel.fatal,
      _ => null,
    };

class LogBuffer {
  LogBuffer(this.text, LogKind kind) : lines = _parse(text, kind);
  final String text;
  final List<LogLine> lines;

  static List<LogLine> _parse(String text, LogKind kind) {
    final lines = <LogLine>[];
    LogLevel? recordLevel;
    for (final match in _lines.allMatches(text)) {
      if (match.start == match.end) continue;
      final line = match.group(0)!;
      final level = _readLevel(line, kind);
      if (level != null || !_stack.hasMatch(line)) recordLevel = level;
      lines.add((text: line, level: level, recordLevel: recordLevel));
    }
    return lines;
  }

  Iterable<LogLine> visible(LogLevel? level) =>
      level == null ? lines : lines.where((line) => line.recordLevel == level);
}

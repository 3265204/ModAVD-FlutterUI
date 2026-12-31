import '../../domain/values.dart';

enum RecordingEdit { delay, point, append, before, after, remove }

enum RecordingError { large, cut, last, full }

/// Events are shared with undo history. Only copy the rows that change.
List<Json> editRecordingTimeline(
  List<Json> events,
  int index,
  RecordingEdit action, {
  int? delay,
  List<num>? point,
  List<Json>? append,
}) {
  final row = events[index];
  int time(Json e) => e['atMs'] as int;
  final List<Json> result;
  switch (action) {
    case RecordingEdit.delay:
      final delta =
          (index == 0 ? 0 : time(events[index - 1])) + delay! - time(row);
      if (delay < 0 || time(events.last) + delta > 3600000) {
        throw RecordingError.large;
      }
      result = [
        ...events.take(index),
        for (final e in events.skip(index)) {...e, 'atMs': time(e) + delta},
      ];
    case RecordingEdit.point:
      result = [...events]..[index] = {...row, 'point': point!};
    case RecordingEdit.append:
      final offset = time(events.last);
      if (events.length + append!.length > 60000 ||
          offset + time(append.last) > 3600000) {
        throw RecordingError.large;
      }
      result = [
        ...events,
        for (final e in append) {...e, 'atMs': offset + time(e)},
      ];
    case RecordingEdit.before:
      result = [
        for (final e in events.skip(index)) {...e, 'atMs': time(e) - time(row)},
      ];
    case RecordingEdit.after:
      result = events.take(index + 1).toList();
    case RecordingEdit.remove:
      var first = index, last = index;
      bool matches(int i, String op) =>
          events[i]['slot'] == row['slot'] && events[i]['op'] == op;
      if (row['op'] == 'touchDown' || row['op'] == 'touchUp') {
        while (first > 0 && !matches(first, 'touchDown')) {
          first--;
        }
        while (last + 1 < events.length && !matches(last, 'touchUp')) {
          last++;
        }
      }
      result = [
        for (var i = 0; i < events.length; i++)
          if (i < first || i > last || events[i]['slot'] != row['slot'])
            events[i],
      ];
  }
  if (result.isEmpty) throw RecordingError.last;
  final held = <int>{};
  for (final e in result) {
    if (e['op'] == 'systemKey') continue;
    final slot = e['slot'] as int;
    if (held.contains(slot) == (e['op'] == 'touchDown')) {
      throw RecordingError.cut;
    }
    if (e['op'] == 'touchUp') {
      held.remove(slot);
    } else {
      held.add(slot);
    }
  }
  if (held.isNotEmpty) throw RecordingError.cut;
  return result;
}

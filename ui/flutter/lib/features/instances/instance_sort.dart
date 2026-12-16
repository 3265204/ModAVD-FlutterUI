import '../../domain/values.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../presentation/manager_text.dart';
import 'gallery_source.dart';

enum InstanceColumn { id, name, state, engine }

/// The list and gallery share one sort order. Build expensive keys at most
/// once per visible data row, not on every comparator invocation.
final class InstanceOrder {
  const InstanceOrder([
    this.column = InstanceColumn.id,
    this.descending = false,
  ]);
  final InstanceColumn column;
  final bool descending;
  InstanceOrder toggle(InstanceColumn next) =>
      InstanceOrder(next, next == column && !descending);

  void sort(List<Json> rows, AppLocalizations text, InstanceSource source) {
    int id(Json row) => row['index'] as int;
    void by<K extends Comparable<K>>(K Function(Json) project) {
      final keys = {for (final row in rows) id(row): project(row)};
      rows.sort((a, b) {
        final left = id(a), right = id(b);
        final n = keys[left]!.compareTo(keys[right]!);
        return n == 0
            ? left.compareTo(right)
            : descending
            ? -n
            : n;
      });
    }

    switch (column) {
      case InstanceColumn.id:
        rows.sort(
          (a, b) =>
              descending ? id(b).compareTo(id(a)) : id(a).compareTo(id(b)),
        );
      case InstanceColumn.name:
        by<String>(text.instanceLabel);
      case InstanceColumn.state:
        by<num>((row) => source.power(row).phase.index);
      case InstanceColumn.engine:
        by<String>(text.engineLabel);
    }
  }
}

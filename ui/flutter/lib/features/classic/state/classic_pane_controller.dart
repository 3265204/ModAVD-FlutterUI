import 'package:flutter/foundation.dart';

import 'classic_card_look.dart';
import 'classic_edits.dart';
import 'classic_store.dart';

@immutable
class ClassicPaneLocation {
  const ClassicPaneLocation({
    this.kind = 'inst',
    this.id,
    this.page = '',
    this.field,
  });

  final String kind; // inst | batch | new | comp | feed | set
  final int? id;
  final String page; // '' | 'disk' | 'keymap.macro' | 'lic' | ...
  final Object? field;

  String get pageKey => page.isEmpty ? kind : '$kind.$page';

  bool sameTarget(ClassicPaneLocation other) =>
      kind == other.kind && id == other.id && page == other.page;

  ClassicPaneLocation copyWith({
    String? kind,
    int? id,
    String? page,
    Object? field,
  }) =>
      ClassicPaneLocation(
        kind: kind ?? this.kind,
        id: id ?? this.id,
        page: page ?? this.page,
        field: field ?? this.field,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClassicPaneLocation &&
          kind == other.kind &&
          id == other.id &&
          page == other.page &&
          field == other.field;

  @override
  int get hashCode => Object.hash(kind, id, page, field);
}

/// Shared right-side inspector navigation controller (`pane.js`).
class ClassicPaneController extends ChangeNotifier {
  ClassicPaneController({
    required this.store,
    required this.edits,
    required this.cardLook,
  });

  final ClassicStore store;
  final ClassicEditsStore edits;
  final ClassicCardLook cardLook;

  ClassicPaneLocation? _at;
  ClassicPaneLocation? _previous;
  int _slideDirection = 0; // 1 = deeper, -1 = back, 0 = new
  bool _openedByKey = false;
  int _fieldSeq = 0;
  final Map<String, double> _scrollTops = {};

  /// Optional per-page predicate registered by M3 pane registry (`pages.js`).
  bool Function(ClassicPaneLocation where)? canShowPage;

  /// Optional per-active-view escape handler registered by M3 `ClassicPaneHost`.
  bool Function()? activeViewEscape;

  /// Optional callback when pane closes so M2/M4 can restore opener focus.
  void Function(ClassicPaneLocation closed)? onClosed;

  ClassicPaneLocation? get at => _at;
  ClassicPaneLocation? get previous => _previous;
  bool get isOpen => _at != null;
  int get slideDirection => _slideDirection;
  bool get openedByKey => _openedByKey;
  int get fieldSeq => _fieldSeq;

  double savedScrollFor(String page) => _scrollTops[page] ?? 0.0;

  void saveScroll(String page, double offset) {
    _scrollTops[page] = offset;
  }

  bool isAllowed(ClassicPaneLocation where) {
    if (where.kind == 'inst') {
      final inst = store.instanceByIndex(where.id);
      if (inst == null || !cardLook.hasSettings(inst, store)) return false;
    }
    if (canShowPage != null && !canShowPage!(where)) return false;
    return true;
  }

  bool openPane(
    ClassicPaneLocation where, {
    bool byKey = false,
  }) {
    if (!isAllowed(where)) return false;
    final was = _at;
    if (was == null || !was.sameTarget(where)) {
      final near = was != null && was.kind == where.kind && was.id == where.id;
      final deeper = near && where.page.length > was.page.length;
      if (!near) {
        _scrollTops.clear();
        _slideDirection = 0;
      } else {
        _slideDirection = deeper ? 1 : -1;
        if (deeper) _scrollTops.remove(where.pageKey);
      }
      _previous = was;
      _at = where;
      _openedByKey = byKey;
    } else if (where.field != null) {
      _at = where;
    }
    if (where.field != null && where.field != '') {
      _fieldSeq++;
    }
    notifyListeners();
    return true;
  }

  void togglePane(
    ClassicPaneLocation where, {
    bool byKey = false,
  }) {
    if (_at != null && _at!.kind == where.kind && _at!.id == where.id) {
      closePane();
    } else {
      openPane(where, byKey: byKey);
    }
  }

  void back() {
    final cur = _at;
    if (cur == null || cur.page.isEmpty) return;
    final parts = cur.page.split('.');
    final parent = parts.length <= 1
        ? ''
        : parts.sublist(0, parts.length - 1).join('.');
    openPane(ClassicPaneLocation(kind: cur.kind, id: cur.id, page: parent));
  }

  void closePane({bool restoreFocus = true}) {
    final was = _at;
    if (was == null) return;
    _previous = was;
    _at = null;
    _slideDirection = 0;
    _scrollTops.clear();
    activeViewEscape = null;
    notifyListeners();
    if (restoreFocus) onClosed?.call(was);
  }

  /// Handles `Escape` for the active pane; returns true if consumed.
  bool handleEscape() {
    final cur = _at;
    if (cur == null) return false;
    if (activeViewEscape?.call() == true) return true;
    if (cur.page.isNotEmpty) {
      back();
    } else {
      closePane();
    }
    return true;
  }

  void syncWithStore() {
    if (store.list != null) {
      edits.keepOnly([for (final x in store.instances) x['index'] as int]);
    }
    final cur = _at;
    if (cur == null) return;
    if (cur.kind == 'inst' && store.list == null) return;
    if (!isAllowed(cur)) {
      closePane(restoreFocus: false);
    }
  }
}

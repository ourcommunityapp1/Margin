// Which meaning notes this phone has shown, and when (the website's `katekize.notes.v1` in localStorage, ADR-007). Kept on the
// device only, not synced; if it is lost, notes simply come back sooner.

import 'dart:convert';

import '../data/store.dart';
import '../engine/notes.dart';

const notesLedgerKey = 'katekize.notes.v1';

Ledger readLedger(Store store) {
  try {
    final v = jsonDecode(store.read(notesLedgerKey) ?? '{}');
    if (v is! Map) return {};
    return {
      for (final e in v.entries)
        if (e.value case {'n': final num n, 'last': final num last}) e.key as String: Seen(n.toInt(), last.toInt()),
    };
  } catch (_) {
    return {};
  }
}

/// Remember that these notes were shown now.
Future<void> markSeen(Store store, Iterable<String> ids, int now) async {
  final l = readLedger(store);
  for (final id in ids) {
    l[id] = Seen((l[id]?.n ?? 0) + 1, now);
  }
  await store.write(notesLedgerKey, jsonEncode({for (final e in l.entries) e.key: {'n': e.value.n, 'last': e.value.last}}));
}

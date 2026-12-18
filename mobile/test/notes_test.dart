// src/heir/test/notes.test.ts, the parts the app uses: which note to show, when.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/store.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/notes.dart';
import 'package:katekize/state/notes_ledger.dart';

import 'engine/content_loader.dart';

void main() {
  loadTestContent();
  const day = 86400000;

  test('every exported note is for an item in the app, ids are unique, and quotes carry their source', () {
    final ids = <String>{};
    expect(allNotes.length, greaterThan(600));
    for (final n in allNotes) {
      expect(ids.add(n.id), isTrue, reason: '${n.id} is unique');
      expect(getItem(n.itemId), isNotNull, reason: n.id);
      if (n.kind == NoteKind.scripture) {
        expect(n.ref, isNotNull, reason: n.id);
        expect(n.text, isNull, reason: '${n.id}: a Bible passage holds no text, it is fetched');
      } else {
        expect(n.text?.trim(), isNotEmpty, reason: n.id);
        expect(n.source.author, isNotNull, reason: n.id);
      }
    }
  });

  test('only published notes are exported', () {
    final raw = jsonDecode(File('assets/content/notes.json').readAsStringSync()) as Map;
    for (final n in raw['notes'] as List) {
      expect((n as Map).containsKey('status'), isFalse, reason: 'the export holds published notes only');
    }
  });

  test('published notes exist for an item, and first-learning notes are at most two of different kinds', () {
    expect(shown(allNotes, 'wsc-12').length, greaterThanOrEqualTo(3));
    for (final id in ['wsc-12', 'fv-3', 'wsc-33']) {
      final f = firstNotes(allNotes, id);
      expect(f.length, inInclusiveRange(1, 2), reason: id);
      if (f.length == 2 && !f.every((n) => n.first)) expect(f[0].kind, isNot(f[1].kind));
    }
  });

  test('the periodic note rotates: least seen first, nothing within 14 days, none when everything is recent', () {
    final now = DateTime.utc(2026, 11, 29).millisecondsSinceEpoch;
    final first = nextPeriodic(allNotes, 'wsc-12', {}, now)!;
    final second = nextPeriodic(allNotes, 'wsc-12', {first.id: Seen(1, now)}, now)!;
    expect(second.id, isNot(first.id));
    final all = {for (final n in shown(allNotes, 'wsc-12')) n.id: Seen(1, now - day)};
    expect(nextPeriodic(allNotes, 'wsc-12', all, now), isNull);
    expect(nextPeriodic(allNotes, 'wsc-12', all, now + 20 * day), isNotNull);
  });

  test('a Bible passage shows the verse the first time, and comes back after 3 days instead of 14', () {
    final now = DateTime.utc(2026, 11, 29).millisecondsSinceEpoch;
    final verse = allNotes.firstWhere((n) => n.kind == NoteKind.scripture);
    expect(showVerseFirst({}, verse.id), isTrue);
    expect(showVerseFirst({verse.id: Seen(1, now)}, verse.id), isFalse);
    final others = {for (final n in shown(allNotes, verse.itemId)) if (n.id != verse.id) n.id: Seen(1, now)};
    expect(nextPeriodic(allNotes, verse.itemId, {...others, verse.id: Seen(1, now - 4 * day)}, now)?.id, verse.id);
    expect(nextPeriodic(allNotes, verse.itemId, {...others, verse.id: Seen(2, now - 4 * day)}, now), isNull);
  });

  test('the seen list is kept on the phone under the website’s key', () async {
    final store = MemoryStore();
    await markSeen(store, ['a', 'b'], 1000);
    await markSeen(store, ['a'], 2000);
    final l = readLedger(store);
    expect(l['a']!.n, 2);
    expect(l['a']!.last, 2000);
    expect(l['b']!.n, 1);
    expect(store.read(notesLedgerKey), isNotNull);
    expect(readLedger(MemoryStore({notesLedgerKey: 'not json'})), isEmpty);
  });
}

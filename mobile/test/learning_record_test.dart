import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/models.dart';
import 'package:katekize/engine/progress.dart';
import 'package:katekize/engine/types.dart';
import 'package:katekize/features/progress/record.dart';
import 'engine/content_loader.dart';

void main() {
  loadTestContent();
  final now = DateTime(2027, 1, 10, 12);
  final manifest = jsonDecode(File('assets/paintings/manifest.json').readAsStringSync()) as Map;
  final catalog = [for (final m in manifest['paintings'] as List) Painting(m as Map<String, dynamic>)];
  LogEntry attempt(DateTime at, {int ms = 10000}) =>
      LogEntry(itemId: 'ps23-1', kind: 'type', at: at.toUtc().toIso8601String(), ms: ms, correct: true, hints: 0, review: true);
  test('Every frame has its Scripture source and its bundled file', () {
    expect(catalog, hasLength(35));
    for (final p in catalog) {
      expect(File(p.path).lengthSync(), greaterThan(0));
      for (final id in p.ids) {
        expect(getItem(id)!.text, contains(p.excerpt), reason: id);
      }
    }
  });
  test('Threshold, shared frames, companion panels and older undated achievements', () {
    final p = MemberProgress(
      levels: const {'ps23-1': 3, 'fv-2': 4, 'xm-3': 5, 'ps23-2': 2, 'wsc-1': 3},
      log: [attempt(DateTime(2026, 12, 30, 10)), attempt(DateTime(2026, 12, 31, 10)), attempt(DateTime(2027, 1, 1, 10))],
    );
    final r = LearningRecord(p, Track.adult, now);
    expect(r.verses, hasLength(3));
    expect(r.answers.single.id, 'wsc-1');
    expect(r.dates, {'ps23-1': DateTime(2027, 1, 1)});
    expect(r.trend(r.verses), [0, 0, 0, 0, 0, 0, 1]);
    expect(r.paintings(catalog).map((e) => e.art.reference).toSet(), {'Psalm 23:1', 'Luke 1:46', 'Luke 1:47'});
  });
  test('Time uses the learning day, Sunday boundary and existing per-step cap', () {
    final r = LearningRecord(MemberProgress(log: [attempt(DateTime(2027, 1, 10, 3)), attempt(DateTime(2027, 1, 10, 4), ms: 190000)]), Track.adult, now);
    expect(r.totalMs, 130000);
    expect(r.weekMs, 120000);
    expect(r.heat(8).sublist(48, 51), [10000, 120000, 0]);
    expect(timeSpent(130000), '2 min');
  });
}

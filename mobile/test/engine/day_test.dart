// The learning day starts at 4 am, and a review counts once per learning day, judged in local time (not UTC).
// Run under TZ=America/Chicago (as the suite is): 6 pm Central is already the next day in UTC.

import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/engine/memory.dart';
import 'package:katekize/engine/models.dart';
import 'package:katekize/engine/util.dart';

LogEntry _typed(String atUtc, {bool correct = true}) => LogEntry(
      at: atUtc,
      day: localDay(DateTime.parse(atUtc)),
      itemId: 'jhn-3-16',
      part: 'jhn-3-16#0',
      kind: 'type',
      words: 25,
      correct: correct,
      hints: 0,
      ms: 30000,
      review: true,
    );

void main() {
  test('the day changes at 4 am local, not midnight', () {
    // 1 am Central on Dec 2 is still Dec 1's learning day; 4 am is Dec 2.
    expect(localDay(DateTime.parse('2026-12-02T07:00:00Z')), '2026-12-01');
    expect(localDay(DateTime.parse('2026-12-02T10:00:00Z')), '2026-12-02');
    expect(localDay(DateTime.parse('2026-12-02T09:59:00Z')), '2026-12-01');
  });

  test('a review the morning after an evening review counts', () {
    // Dec 1, 8 pm Central (Dec 2, 02:00 UTC), then Dec 2, 9 am Central (15:00 UTC).
    final evening = replayParts([_typed('2026-12-02T02:00:00.000Z')]);
    final both = replayParts([_typed('2026-12-02T02:00:00.000Z'), _typed('2026-12-02T15:00:00.000Z')]);
    expect(both['jhn-3-16#0']!.reps, evening['jhn-3-16#0']!.reps + 1, reason: 'the morning review moves the memory');
    expect(both['jhn-3-16#0']!.last, '2026-12-02T15:00:00.000Z', reason: 'the next review is spaced from the morning one');
  });

  test('a second review the same learning day still counts once', () {
    // 8 pm and 11:30 pm Central on Dec 1, and 1 am on Dec 2 (still Dec 1's learning day).
    final one = replayParts([_typed('2026-12-02T02:00:00.000Z')]);
    final three = replayParts([_typed('2026-12-02T02:00:00.000Z'), _typed('2026-12-02T05:30:00.000Z'), _typed('2026-12-02T07:00:00.000Z')]);
    expect(three['jhn-3-16#0']!.reps, one['jhn-3-16#0']!.reps);
  });

  test('this week is Sunday to Saturday, with its dates', () {
    // Wednesday Dec 2, 2026.
    final w = calendarWeek('2026-12-02');
    expect(w.from, '2026-11-29');
    expect(w.to, '2026-12-05');
    expect(w.label, 'Nov 29 – Dec 5');
    // A Sunday starts its own week; a Saturday ends it.
    expect(calendarWeek('2026-11-29').from, '2026-11-29');
    expect(calendarWeek('2026-12-05').from, '2026-11-29');
    // Across a year.
    expect(calendarWeek('2027-01-01').label, 'Dec 27 – Jan 2');
  });
}

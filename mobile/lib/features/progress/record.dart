import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../engine/content.dart';
import '../../engine/levels.dart';
import '../../engine/models.dart';
import '../../engine/path.dart';
import '../../engine/progress.dart';
import '../../engine/types.dart';
import '../../state/item_stats.dart';
import '../window/light.dart';

const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String shortDate(DateTime date) => '${months[date.month - 1]} ${date.day}, ${date.year}';

String timeSpent(int ms) {
  if (ms > 0 && ms < 60000) return '<1 min';
  final m = (ms / 60000).round();
  if (m < 60) return '$m min';
  return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60}h ${m % 60}m';
}

class Painting {
  Painting(Map<String, dynamic> row)
    : path = row['asset'] as String,
      reference = row['reference'] as String,
      excerpt = row['excerpt'] as String,
      medium = row['medium'] as String,
      ids = (row['itemIds'] as List).cast<String>();
  final String path, reference, excerpt, medium;
  final List<String> ids;
}

final paintingsProvider = FutureProvider<List<Painting>>((ref) async {
  final data = jsonDecode(await rootBundle.loadString('assets/paintings/manifest.json')) as Map;
  return [for (final row in data['paintings'] as List) Painting(row as Map<String, dynamic>)];
});

typedef Artwork = ({Painting art, Item item});
typedef CourseRecord = ({Course course, int learned, int total, PartWindow window});

/// Use the same threshold as the lesson engine. Reconstruct the first qualifying
/// session only when the available history can show it. A missing date must
/// never turn an earlier achievement into a gain this month.
DateTime? _earned(Item item, Track track, List<LogEntry> log, bool trimmed) {
  if (log.isEmpty || (trimmed && !log.any((e) => e.kind == 'intro'))) return null;
  final seen = <LogEntry>[];
  for (var j = 0; j < log.length; j++) {
    final e = log[j];
    seen.add(e);
    if (j + 1 < log.length && log[j + 1].at == e.at) continue;
    final at = DateTime.parse(e.at);
    if (levelFromLog(item, track, seen, at) >= memorized) return DateTime.parse(localDay(at));
  }
  return null;
}

class LearningRecord {
  LearningRecord(this.progress, this.track, DateTime now) : today = DateTime.parse(localDay(now)), recall = recentRecallByItem(progress.log) {
    final byItem = <String, List<LogEntry>>{};
    for (final e in progress.log) {
      final at = DateTime.tryParse(e.at);
      if (at == null) continue;
      (byItem[e.itemId] ??= []).add(e);
      final day = DateTime.parse(localDay(at));
      final ms = e.ms.clamp(0, 120000).toInt();
      activity[day] = (activity[day] ?? 0) + ms;
      totalMs += ms;
      if (!day.isBefore(sunday) && !day.isAfter(today)) weekMs += ms;
    }
    for (final id in progress.levels.keys) {
      if (levelOf(progress, id) < memorized) continue;
      final item = getItem(id);
      if (item == null) continue;
      if (isVerse(item)) {
        verses.add(item);
      } else if (getCollection(item.collection)?.kind == 'catechism') {
        answers.add(item);
      } else {
        continue;
      }
      final log = byItem[id] ?? [];
      log.sort((a, b) => a.at.compareTo(b.at));
      final date = _earned(item, track, log, trimmed);
      if (date != null) dates[id] = date;
    }
    verses.sort(newest);
    answers.sort(newest);
    for (final c in courses) {
      final window = partWindow(c, track, progress, now);
      if (!window.started) continue;
      final stats = courseStats(courseItems(c), track, progress);
      final entry = (course: c, window: window, learned: stats.learned, total: stats.total);
      (stats.learned == stats.total ? completed : started).add(entry);
    }
  }
  final MemberProgress progress;
  final Track track;
  final DateTime today;
  late final sunday = DateTime(today.year, today.month, today.day - today.weekday % 7);
  final Map<String, RecentRecall> recall;
  final verses = <Item>[], answers = <Item>[];
  final completed = <CourseRecord>[], started = <CourseRecord>[];
  final dates = <String, DateTime>{};
  final activity = <DateTime, int>{};
  int totalMs = 0, weekMs = 0;
  bool get trimmed => progress.log.length >= logKeep || progress.partSnap != null;
  int newest(Item a, Item b) {
    final order = (dates[b.id]?.millisecondsSinceEpoch ?? 0).compareTo(dates[a.id]?.millisecondsSinceEpoch ?? 0);
    return order == 0 ? a.id.compareTo(b.id) : order;
  }

  List<Artwork> paintings(List<Painting> collection) {
    final out = <Artwork>[];
    final seen = <String>{};
    for (final i in verses) {
      for (final p in collection) {
        if (p.ids.contains(i.id) && seen.add(p.path)) out.add((art: p, item: i));
      }
    }
    return out;
  }

  // A point at each month end, ending with today. If a date is absent,
  // show the known history as a lower bound separately from the total.
  List<int> trend(List<Item> items) {
    final known = items.map((i) => dates[i.id]).whereType<DateTime>();
    return [for (int i = 6; i >= 0; i--) known.where((d) => d.isBefore(DateTime(today.year, today.month + 1 - i))).length];
  }

  List<int> heat(int weeks) => [for (int i = 7 * (weeks - 1); i >= -6; i--) activity[DateTime(sunday.year, sunday.month, sunday.day - i)] ?? 0];
  int get peak => activity.values.fold(1, math.max);
}

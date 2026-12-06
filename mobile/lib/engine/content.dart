// Every collection Katekize ships, the courses a learner can choose, and lookups across them. Port of
// src/heir/content/index.ts. The text itself comes from assets/content/content.json, exported from the website
// (ADR-0005) and never edited by hand: the word of God is copied exactly.

import 'types.dart';

class CoursePart {
  final String title, collection;
  final num from, to;
  const CoursePart(this.title, this.collection, this.from, this.to);
}

class Course {
  final String id, title, blurb, short, shelf;
  final String? season;
  final List<String> collections;
  final List<CoursePart>? parts;
  const Course({required this.id, required this.title, required this.blurb, required this.short, required this.shelf, this.season, required this.collections, this.parts});

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        title: j['title'] as String,
        blurb: j['blurb'] as String,
        short: j['short'] as String,
        shelf: j['shelf'] as String,
        season: j['season'] as String?,
        collections: (j['collections'] as List).cast<String>(),
        parts: (j['parts'] as List?)
            ?.map((p) => CoursePart(p['title'] as String, p['collection'] as String, p['from'] as num, p['to'] as num))
            .toList(),
      );
}

class IntroCard {
  final String title, body;
  const IntroCard(this.title, this.body);
}

class Intro {
  final List<IntroCard> cards;
  final List<MeaningQuestion> quiz;
  const Intro(this.cards, this.quiz);
}

class VerseRef {
  final String ref, text;
  const VerseRef(this.ref, this.text);
}

const shelves = [
  ('start', 'Start here'),
  ('church', 'What the church has always learned'),
  ('life', 'For life'),
  ('catechisms', 'Catechisms'),
  ('seasons', 'Seasons'),
];

List<Collection> collections = const [];
List<Course> courses = const [];
Map<String, Intro> intros = const {};
Map<String, VerseRef> verses = const {};
Map<String, List<String>> swaps = const {};
Map<String, Item> _byId = const {};
String contentChecksum = '';

/// Load content.json (already decoded). Call once at start-up, before anything else in the engine.
void loadContent(Map<String, dynamic> j) {
  collections = (j['collections'] as List).map((c) => Collection.fromJson(c as Map<String, dynamic>)).toList();
  courses = (j['courses'] as List).map((c) => Course.fromJson(c as Map<String, dynamic>)).toList();
  intros = (j['intros'] as Map<String, dynamic>).map((k, v) => MapEntry(
      k,
      Intro(
        (v['cards'] as List).map((c) => IntroCard(c['title'] as String, c['body'] as String)).toList(),
        (v['quiz'] as List).map((q) => MeaningQuestion.fromJson(q as Map<String, dynamic>)).toList(),
      )));
  verses = (j['verses'] as Map<String, dynamic>).map((k, v) => MapEntry(k, VerseRef(v['ref'] as String, v['text'] as String)));
  swaps = (j['swaps'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as List).cast<String>()));
  _byId = {for (final c in collections) for (final i in c.items) i.id: i};
  contentChecksum = (j['checksum'] as String?) ?? '';
}

Collection? getCollection(String id) {
  if (id == ownCollection.id) return ownCollection;
  for (final c in collections) {
    if (c.id == id) return c;
  }
  return null;
}

Course? getCourse(String id) {
  for (final c in courses) {
    if (c.id == id) return c;
  }
  return null;
}

/// The course a stored plan points at, accepting the older plan shape that named a collection.
Course? courseFor(String? id) {
  if (id == null || id.isEmpty) return null;
  return getCourse(id) ?? courses.where((c) => c.collections.contains(id)).firstOrNull;
}

List<Item> courseItems(Course course) => [for (final id in course.collections) ...?getCollection(id)?.items];

/// The course's parts with their items, in order. Parts with no items yet are left out.
List<({String title, List<Item> items})> courseParts(Course course) {
  final parts = course.parts ?? [for (final id in course.collections) CoursePart(getCollection(id)?.title ?? '', id, 1, double.infinity)];
  return parts
      .map((p) => (title: p.title, items: (getCollection(p.collection)?.items ?? const <Item>[]).where((i) => i.number >= p.from && i.number <= p.to).toList()))
      .where((p) => p.items.isNotEmpty)
      .toList();
}

/// "Q3", "Apostles’ Creed, part 2", or a verse's reference.
String itemLabel(Item item) {
  final c = getCollection(item.collection);
  if (c?.kind == 'scripture') return item.prompt;
  return c?.unit == 'Question' ? 'Q${item.number}' : '${c?.title ?? ''}, part ${item.number}';
}

bool isVerse(Item item) => getCollection(item.collection)?.kind == 'scripture';

String itemSubtitle(Item item) => getCollection(item.collection)?.kind == 'scripture' ? item.text : item.prompt;

String itemNoun(Item? item, [int n = 2]) {
  final unit = item == null ? null : getCollection(item.collection)?.unit;
  final one = unit == 'Question' ? 'question' : unit == 'Verse' ? 'verse' : unit == 'Commandment' ? 'commandment' : 'section';
  return n == 1 ? one : '${one}s';
}

Item? getItem(String id) => _byId[id] ?? _own[id] ?? _passageItem(id);

/// Every item: the content's own, and the passages someone has chosen that are known so far (see [knowItems]).
List<Item> allItems() => [..._byId.values, ..._passages.values, ..._own.values];

// ---- Passages (content/index.ts): a run of consecutive verses chosen by the person, memorized as one item (still learned
// line by line). Made from verses already in Katekize, in one collection, one chapter, in order, at most [passageMax]
// verses. Its id is `psg.<first verse's id>.<how many items>`, e.g. psg.ps23-1.3 for Psalm 23:1–3, so it needs no storage
// of its own and fits the plan's id rule. It belongs to no course and lights no window.

const passageMax = 8;
final _passages = <String, Item>{};
final _verseRe = RegExp(r'^(.+?) (\d+):(\d+)(?:[–-](\d+))?$');
final _passageRe = RegExp(r'^psg\.(.+)\.(\d+)$');

/// Book, chapter and verse range of a Scripture item's reference ("Psalm 23:1", "Proverbs 3:5–6"); null for anything else.
({String book, int chapter, int from, int to})? verseRange(Item item) {
  if (!isVerse(item)) return null;
  final m = _verseRe.firstMatch(item.prompt.trim());
  if (m == null) return null;
  final from = int.parse(m[3]!), to = m[4] != null ? int.parse(m[4]!) : from;
  return (book: m[1]!, chapter: int.parse(m[2]!), from: from, to: to);
}

/// The verses around [item] that a passage can be made from: its collection's items in the same chapter, in an unbroken run.
List<Item> chapterRun(Item item) {
  final at = verseRange(item);
  final list = getCollection(item.collection)?.items ?? const <Item>[];
  final i = list.indexWhere((x) => x.id == item.id);
  if (at == null || i < 0) return [item];
  bool joins(Item a, Item b) {
    final x = verseRange(a), y = verseRange(b);
    return x != null && y != null && x.book == y.book && x.chapter == y.chapter && y.from == x.to + 1;
  }

  var lo = i, hi = i;
  while (lo > 0 && joins(list[lo - 1], list[lo])) {
    lo--;
  }
  while (hi < list.length - 1 && joins(list[hi], list[hi + 1])) {
    hi++;
  }
  return list.sublist(lo, hi + 1);
}

/// How many verses a run of items covers.
int runVerseCount(List<Item> items) => items.fold(0, (n, i) {
      final r = verseRange(i);
      return n + (r == null ? 1 : r.to - r.from + 1);
    });

/// The id of the passage made of these consecutive items (one item alone is just that item).
String passageId(List<Item> items) => items.length == 1 ? items.first.id : 'psg.${items.first.id}.${items.length}';

bool isPassageId(String id) => id.startsWith('psg.');

Item? _passageItem(String id) {
  final hit = _passages[id];
  if (hit != null) return hit;
  final m = _passageRe.firstMatch(id);
  if (m == null) return null;
  final first = _byId[m[1]!];
  final count = int.parse(m[2]!);
  if (first == null || count < 2) return null;
  final run = chapterRun(first);
  final at = run.indexWhere((x) => x.id == first.id);
  if (at + count > run.length) return null;
  final items = run.sublist(at, at + count);
  if (runVerseCount(items) > passageMax) return null;
  final a = verseRange(items.first)!, b = verseRange(items.last)!;
  final item = Item(
    id: id,
    collection: first.collection,
    number: first.number,
    prompt: '${a.book} ${a.chapter}:${a.from}–${b.to}',
    text: items.map((i) => i.text).join(' '),
    chunks: {for (final t in Track.values) t: [for (final i in items) ...i.chunks[t]!]},
    meaning: [for (final i in items) ...i.meaning],
    connected: {for (final i in items) ...i.connected}.toList(),
    reviewed: items.every((i) => i.reviewed),
  );
  _passages[id] = item;
  return item;
}

/// Makes the passages among these ids known, so [allItems] counts them (a plan's verses, a log's item ids).
void knowItems(Iterable<String> ids) {
  for (final id in ids) {
    if (isPassageId(id)) _passageItem(id);
  }
}

/// The content item an id stands on: a passage's first verse, or the item itself.
String baseItemId(String id) => _passageRe.firstMatch(id)?[1] ?? id;

/// The course a verse or passage comes from (a passage's first verse decides).
Course? homeCourse(String id) {
  final key = baseItemId(id);
  return courses.where((c) => courseItems(c).any((i) => i.id == key)).firstOrNull;
}

// ---- Looked-up verses (Dec 2026): any passage someone looks up by reference, one verse or up to [passageMax] in one
// chapter. The NASB text comes from katekize.com (/api/heir/verse?lookup=), which fetches it from the YouVersion Platform.
// It is kept with the plan on this person's device (household.dart, `plan.own`), so the verse can be learned offline. Its
// id is `nasb.<USFM>`, e.g. nasb.ROM.8.28-30. It belongs to no course and lights no window.

const ownCollection = Collection(id: 'own', title: 'Looked up', kind: 'scripture', unit: 'Verse', source: 'NASB', items: []);
final _own = <String, Item>{};

bool isOwnId(String id) => id.startsWith('nasb.');

/// Registers a looked-up passage, so [getItem] and [allItems] know it. Returns the item.
Item ownItem(String id, String ref, String text) {
  final hit = _own[id];
  if (hit != null && hit.text == text && hit.prompt == ref) return hit;
  final chunks = chunkVerse(text);
  return _own[id] = Item(
    id: id,
    collection: ownCollection.id,
    number: 0,
    prompt: ref,
    text: text,
    chunks: {for (final t in Track.values) t: chunks},
    meaning: const [],
    connected: const [],
    reviewed: true,
  );
}

final _phraseEnd = RegExp('[,;:.!?][’”")\\]\']*\$');

/// Short words a long line may break before (never after), so a line ends where a reader would breathe.
const _softBreak = {'and', 'but', 'for', 'to', 'that', 'so', 'who', 'which', 'when', 'in', 'with', 'because', 'or', 'nor', 'of', 'as', 'if', 'yet'};

/// A verse's lines to learn, one at a time: a line ends after a comma, semicolon, colon or full stop once it has four
/// words or more; a longer stretch breaks before a short joining word once it has eight, and after fourteen words in any
/// case. A short tail joins the line before it. Nothing in the text changes.
List<String> chunkVerse(String text) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final out = <String>[];
  var cur = <String>[];
  for (var i = 0; i < words.length; i++) {
    cur.add(words[i]);
    final next = i + 1 < words.length ? words[i + 1].toLowerCase() : null;
    if ((_phraseEnd.hasMatch(words[i]) && cur.length >= 4) || (cur.length >= 8 && next != null && _softBreak.contains(next)) || cur.length >= 14) {
      out.add(cur.join(' '));
      cur = [];
    }
  }
  if (cur.isNotEmpty) {
    if (out.isNotEmpty && cur.length < 3) {
      out[out.length - 1] = '${out.last} ${cur.join(' ')}';
    } else {
      out.add(cur.join(' '));
    }
  }
  return out;
}

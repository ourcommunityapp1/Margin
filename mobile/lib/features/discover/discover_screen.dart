// Discover (src/app/heir/discover/page.tsx): search every verse, answer and course by words, a reference or a title.
// A reference that isn't in Katekize ("Romans 8:28", "Romans 8:28-30") can be looked up in the NASB and learned.
// Later: by topic.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/content.dart';
import '../../data/verses.dart';
import '../../engine/types.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

final _strip = RegExp(r'[^a-z0-9\s]'), _spaces = RegExp(r'\s+');
String _norm(String t) => t.toLowerCase().replaceAll(_strip, ' ').replaceAll(_spaces, ' ').trim();

/// The courses and the verses or answers matching every word of [q] (at least two letters), as on the website.
({List<Course> courses, List<Item> items}) discover(String q) {
  final term = _norm(q);
  if (term.length < 2) return (courses: const [], items: const []);
  final words = term.split(' ');
  bool all(String hay) => words.every(hay.contains);
  final passage = passageFor(q);
  return (
    courses: courses.where((c) => all(_norm('${c.title} ${c.blurb}'))).take(6).toList(),
    items: [
      ?passage,
      ...allItems().where((i) => i.id != passage?.id && all(_norm('${i.prompt} ${i.text} ${itemLabel(i)}'))).take(30),
    ],
  );
}

final _rangeRe = RegExp(r'^\s*(.+?)\s+(\d+)\s*:\s*(\d+)\s*[-–—]\s*(\d+)\s*$');

/// A typed range ("Psalm 23:1-3") as a passage, when those verses are all in Katekize, in order, and no more than eight.
Item? passageFor(String q) {
  final m = _rangeRe.firstMatch(q);
  if (m == null) return null;
  final book = m[1]!.toLowerCase(), chapter = int.parse(m[2]!), from = int.parse(m[3]!), to = int.parse(m[4]!);
  if (to <= from) return null;
  for (final start in allItems()) {
    if (isPassageId(start.id)) continue;
    final r = verseRange(start);
    if (r == null || r.book.toLowerCase() != book || r.chapter != chapter || r.from != from) continue;
    final run = chapterRun(start);
    final at = run.indexWhere((i) => i.id == start.id);
    for (var end = at + 1; end < run.length; end++) {
      if (verseRange(run[end])!.to == to) return getItem(passageId(run.sublist(at, end + 1)));
    }
  }
  return null;
}

/// A typed reference ("Romans 8:28", "1 john 4:7-8"), or null.
final _refRe = RegExp(r'^\s*((?:[1-3]\s*)?[A-Za-z][A-Za-z ]*?)\s+(\d+)\s*:\s*(\d+)(?:\s*[-–—]\s*(\d+))?\s*$');
bool looksLikeReference(String q) => _refRe.hasMatch(q);

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  String _q = '', _lookupError = '';
  bool _looking = false;

  /// Looks the typed reference up in the NASB and opens it (the Katekize copy, if it turns out to be one we have).
  Future<void> _lookUp() async {
    final query = _q.trim();
    setState(() {
      _looking = true;
      _lookupError = '';
    });
    try {
      final r = await ref.read(verseApiProvider).lookup(query);
      if (!mounted) return;
      final ours = allItems().where((i) => !isOwnId(i.id) && i.prompt == r.ref).firstOrNull;
      final item = ours ?? ownItem('nasb.${r.usfm}', r.ref, r.text);
      setState(() => _looking = false);
      context.push('/item/${Uri.encodeComponent(item.id)}');
    } on LookupFailure catch (e) {
      if (mounted) {
        setState(() {
          _looking = false;
          _lookupError = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final hits = discover(_q);
    final term = _norm(_q);
    Widget row({required String title, String? sub, String? body, required VoidCallback onTap, bool first = false}) => InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: k.line))),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: title, style: sans(16, weight: FontWeight.w700, color: k.ink)),
                  if (sub != null) TextSpan(text: ' · $sub', style: sans(13, color: k.muted)),
                ])),
                if (body != null) ...[
                  const SizedBox(height: 4),
                  Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: sans(14, color: k.muted, height: 1.4)),
                ],
              ],
            ),
          ),
        );
    return KPage(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            KBack(label: 'Learn', onPressed: () => context.canPop() ? context.pop() : context.go('/courses')),
            const SizedBox(width: 12),
            Flexible(child: Semantics(header: true, child: Text('Discover', overflow: TextOverflow.ellipsis, style: serif(28, weight: FontWeight.w500, color: k.ink)))),
          ]),
        ),
        Semantics(
          label: 'Search verses, answers and courses',
          textField: true,
          child: TextField(
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            onChanged: (v) => setState(() {
              _q = v;
              _lookupError = '';
            }),
            style: sans(16, color: k.ink),
            decoration: InputDecoration(
              hintText: 'A word, a reference, a title',
              hintStyle: sans(16, color: k.muted),
              filled: true,
              fillColor: k.card,
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide(color: k.edge)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide(color: k.edge)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide(color: k.ink)),
            ),
          ),
        ),
        if (term.length < 2)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('Try “shepherd”, “peace”, “Lord’s Prayer”, or any verse by reference, like “Romans 8:28”.', style: sans(15, color: k.muted, height: 1.5)),
          ),
        // A reference not already among the results: look it up in the Bible.
        if (looksLikeReference(_q) && !hits.items.any((i) => _norm(i.prompt) == term))
          KCard.column(
            gap: 10,
            children: [
              Text(_q.trim(), style: serif(22, color: k.ink)),
              Text('Not in Katekize yet. Look it up in the NASB to learn it.', style: sans(15, color: k.muted, height: 1.45)),
              KButton('Look it up', busy: _looking, busyLabel: 'Looking it up…', onPressed: _lookUp),
              if (_lookupError.isNotEmpty) Text(_lookupError, style: sans(15, color: k.miss)),
            ],
          )
        else if (term.length >= 2 && hits.courses.isEmpty && hits.items.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('Nothing found for “${_q.trim()}”.', style: sans(15, color: k.muted))),
        if (hits.courses.isNotEmpty)
          KCard.column(
            gap: 4,
            children: [
              const KLabel('Courses'),
              for (final (i, c) in hits.courses.indexed) row(title: c.title, body: c.short, first: i == 0, onTap: () => context.push('/courses/${c.id}')),
            ],
          ),
        if (hits.items.isNotEmpty)
          KCard.column(
            gap: 4,
            children: [
              const KLabel('Verses and answers'),
              for (final (n, i) in hits.items.indexed)
                row(
                  title: itemLabel(i),
                  sub: getCollection(i.collection)?.title,
                  body: i.text,
                  first: n == 0,
                  onTap: () => context.push('/item/${Uri.encodeComponent(i.id)}'),
                ),
            ],
          ),
      ],
    );
  }
}

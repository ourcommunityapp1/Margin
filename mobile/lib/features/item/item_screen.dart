// One question or verse, recent recall, practice actions and memory history.
// The text is shown exactly as exported from the website, never retyped.
//
// Not yet here: "Explain" and related verses (they need the server).

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/content.dart';
import '../../engine/lesson.dart' show unitsFor;
import '../../engine/levels.dart' show levelShown, needsRefresh;
import '../../engine/tiers.dart';
import '../../engine/notes.dart' as notes;
import '../notes/note_card.dart';
import '../../engine/types.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../state/item_stats.dart';
import '../courses/plan_buttons.dart';
import '../../ui/stone.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class ItemScreen extends ConsumerWidget {
  const ItemScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final item = getItem(id);
    if (item == null) {
      return KPage(children: [
        Align(alignment: Alignment.centerLeft, child: KBack(onPressed: () => context.go('/courses'))),
        const KComingCard('We couldn’t find that one.'),
      ]);
    }
    final collection = getCollection(item.collection);
    final unit = collection?.unit ?? '';
    // A verse is named by its reference alone (it saves a line); a question or creed part by its course and number.
    final verse = isVerse(item);
    final label = verse
        ? item.prompt
        : '${collection?.title ?? ''} · ${unit == 'Question' ? 'Q' : unit == 'Commandment' ? '$unit ' : 'Part '}${item.number}';
    final track = ref.watch(meProvider)?.track ?? Track.adult;
    final mine = ref.watch(myProgressProvider);
    final now = ref.watch(clockProvider)();
    final learned = unitsFor(item, track).every((u) => mine.units.contains(u.key));
    final recent = recentRecallByItem(mine.log)[item.id];
    // The course it comes from (a passage: its first verse's).
    final owner = homeCourse(item.id);
    // The verses around a single verse that it can be widened into a passage with.
    // A verse can be in more than one course (Psalm 23:1 is in First Verses too): use the copy with the most verses around it.
    final runs = verse && !isPassageId(item.id) ? [for (final i in allItems()) if (!isPassageId(i.id) && i.prompt == item.prompt) chapterRun(i)] : <List<Item>>[];
    final run = runs.isEmpty ? const <Item>[] : runs.reduce((a, b) => b.length > a.length ? b : a);

    return KPage(
      top: 8,
      children: [
        Padding(
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              KBack(onPressed: () => context.canPop() ? context.pop() : context.go('/courses')),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: sans(15, weight: FontWeight.w600, color: k.ink))),
            ],
          ),
        ),
        // The passage sits open on the page, with the two actions straight under it.
        Semantics(
          label: 'Passage',
          container: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (unit == 'Question')
                  Text(item.prompt, style: serif(20, weight: FontWeight.w600, color: k.ink, height: 1.35))
                else if (!verse)
                  KLabel(item.prompt),
                if (!verse) const SizedBox(height: 12),
                Text(item.text, style: serif(25, color: k.ink, height: 1.45)),
              ],
            ),
          ),
        ),
        // In the plan or not, right under the verse.
        if (owner != null || isOwnId(item.id)) ItemPlanButton(item: item, course: owner),
        if (!learned && recent != null)
          KCard(child: _RecallSummary(item: item, recent: recent, level: 0, dim: false)),
        if (!learned) ...[
          if (owner != null || isOwnId(item.id))
            KButton('Learn it · 2 min', onPressed: () => context.push('/lesson?mode=learn&item=${Uri.encodeQueryComponent(item.id)}${owner == null ? '' : '&course=${owner.id}'}'))
          else
            KButton(
              'Practice this ${unit == 'Question' ? 'question' : unit == 'Verse' ? 'verse' : 'now'}',
              onPressed: () => context.push('/lesson?mode=item&item=${Uri.encodeQueryComponent(item.id)}'),
            ),
        ],
        if (run.length > 1) _PassagePicker(item: run.firstWhere((i) => i.prompt == item.prompt), run: run),
        if (learned) ...[
          const SizedBox(height: 10),
          _Status(item: item, track: track, now: now, recent: recent),
          Row(
            children: [
              Expanded(child: KButton('Practice', onPressed: () => context.push('/lesson?mode=item&item=${Uri.encodeQueryComponent(item.id)}'))),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  label: 'Review: type or say the whole ${unit == 'Question' ? 'answer' : unit == 'Verse' ? 'verse' : 'words'} from memory',
                  excludeSemantics: true,
                  child: KButton('Review', outline: true, onPressed: () => context.push('/lesson?mode=keep&items=${Uri.encodeQueryComponent(item.id)}')),
                ),
              ),
            ],
          ),
          _WordByWord(item: item, track: track),
          _StrengthOverTime(item: item, now: now),
        ],
        if (item.meaning.isNotEmpty)
          KCard.column(
            gap: 14,
            children: [
              const KLabel('What it means'),
              for (final (i, m) in item.meaning.indexed)
                Container(
                  decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: k.line))),
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.question, style: sans(16, weight: FontWeight.w600, color: k.ink)),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          style: sans(16, color: k.ink, height: 1.5),
                          children: [
                            TextSpan(text: '${m.answer}.', style: sans(16, weight: FontWeight.w700, color: k.ink, height: 1.5)),
                            TextSpan(text: ' ${m.explain}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        // Meaning notes (ADR-007): every one for this verse or answer, each exactly as its source has it.
        if (notes.shown(notes.allNotes, item.id) case final ns when ns.isNotEmpty)
          Semantics(
            label: 'Worth knowing',
            container: true,
            child: KCard.column(gap: 12, children: [const KLabel('Worth knowing'), for (final n in ns) NoteCard(note: n)]),
          ),
        if (item.connected.isNotEmpty)
          KCard.column(
            gap: 10,
            children: [
              const KLabel('Connected Scripture'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in item.connected)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: k.well, borderRadius: BorderRadius.circular(10)),
                      child: Text(r, style: sans(14, weight: FontWeight.w600, color: k.ink)),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

/// Show exactly how many steps earned the score. A single success is too
/// little evidence for a percentage, even if it was a perfect recitation.
class _RecallSummary extends StatelessWidget {
  const _RecallSummary({required this.item, required this.recent, required this.level, required this.dim});
  final Item item;
  final RecentRecall? recent;
  final int level;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final result = recent;
    final rate = result?.rate;
    final info = tierOf(level);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (result != null && rate != null)
              StrengthRing(
                value: rate,
                big: result.score,
                small: 'correct',
                band: strengthBand(rate),
                size: 92,
                label: '${itemLabel(item)}, recent recall, ${result.description}',
              )
            else
              KStone(level: level, size: 56, dim: dim),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The ring already announces the percentage and count together.
                  ExcludeSemantics(
                    excluding: rate != null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const KLabel('Recent recall'),
                        const SizedBox(height: 5),
                        Text(
                          result == null ? 'No recent attempts' : '${result.count} correct',
                          style: sans(19, weight: FontWeight.w600, color: k.ink, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(info == null ? 'In progress' : '${info.stone} · ${info.name}', style: sans(14, color: k.muted, height: 1.35)),
                  if (dim) ...[const SizedBox(height: 5), Text('Due for a refresh', style: sans(14, color: k.miss, height: 1.35))],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          rate == null
              ? 'Scores appear after ${RecentRecall.minimum} recall steps. Type, speak or enter first letters.'
              : 'We count up to ${RecentRecall.limit} recent steps. Each typed, spoken or first-letter answer counts once, even for a single line.',
          style: sans(14, color: k.muted, height: 1.4),
        ),
      ],
    );
  }
}

class _Status extends ConsumerWidget {
  const _Status({required this.item, required this.track, required this.now, required this.recent});
  final RecentRecall? recent;
  final Item item;
  final Track track;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final mine = ref.watch(myProgressProvider);
    final level = levelShown(mine, item, track);
    final dim = needsRefresh(mine, item.id, now);
    final stats = itemStats(item, mine, track);
    final perfect = recitedPerfectly(item, track, mine.log);
    final practised = timesPracticed(item, mine.log);
    String date(DateTime d) {
      final l = d.toLocal();
      return '${_months[l.month - 1]} ${l.day}${l.year == now.toLocal().year ? '' : ', ${l.year}'}';
    }

    final rows = <(String, String)>[
      if (stats.oftenMissed != null) ('Often missed', '\u201c${stats.oftenMissed}\u201d'),
    ];
    Widget num(String big, String small) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(big, style: serif(22, weight: FontWeight.w600, color: k.ink, height: 1)),
              const SizedBox(height: 4),
              Text(small, style: sans(12.5, color: k.muted, height: 1.3)),
            ],
          ),
        );

    return Semantics(
      label: 'How it is going',
      container: true,
      child: KCard.column(
        gap: 22,
        children: [
          _RecallSummary(item: item, recent: recent, level: level, dim: dim),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              num('$perfect', 'recited perfectly'),
              const SizedBox(width: 8),
              num('$practised', 'times practised'),
              const SizedBox(width: 8),
              num(stats.learnedAt == null ? '–' : date(stats.learnedAt!), 'first seen'),
            ],
          ),
          if (rows.isNotEmpty)
            Container(
              padding: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: k.line))),
              child: Column(
                children: [
                  for (final r in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(r.$1, style: sans(15, color: k.muted)),
                          const SizedBox(width: 12),
                          Flexible(child: Text(r.$2, textAlign: TextAlign.right, style: sans(15, color: k.ink))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The passage word by word (item.tsx .hr-words): every word its own chip, coloured by how reliably it's recalled.
class _WordByWord extends ConsumerWidget {
  const _WordByWord({required this.item, required this.track});
  final Item item;
  final Track track;

  static const _border = {
    WordBand.red: Color(0xFFE4745B),
    WordBand.yellow: Color(0xFFE9C464),
    WordBand.light: Color(0xFFA8D696),
    WordBand.dark: Color(0xFF3CA86E),
  };
  static const _fill = {
    WordBand.red: Color(0x47E4745B),
    WordBand.yellow: Color(0x3DE9C464),
    WordBand.light: Color(0x38A8D696),
    WordBand.dark: Color(0x663CA86E),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final cards = wordCards(item, track, ref.watch(myProgressProvider).log);
    if (!cards.any((c) => c.band != WordBand.none)) return const SizedBox.shrink();
    Widget swatch(WordBand b) => Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.only(right: 6),
          decoration: BoxDecoration(
            color: _fill[b] ?? k.well,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _border[b] ?? Colors.transparent),
          ),
        );
    Widget legend(WordBand b, String t) => Row(mainAxisSize: MainAxisSize.min, children: [swatch(b), Flexible(child: Text(t, style: sans(12.5, color: k.muted)))]);
    return Semantics(
      label: 'Word by word',
      container: true,
      child: KCard.column(
        gap: 12,
        children: [
          const KLabel('Word by word'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in cards)
                Tooltip(
                  message: c.tries > 0 ? '${c.misses} miss${c.misses == 1 ? '' : 'es'} in ${c.tries} ${c.tries == 1 ? 'try' : 'tries'}' : 'Not tried yet',
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: _fill[c.band] ?? k.well,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border[c.band] ?? Colors.transparent),
                    ),
                    child: Text(c.word, style: serif(17, color: c.band == WordBand.none ? k.muted : k.ink, height: 1.3)),
                  ),
                ),
            ],
          ),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              legend(WordBand.red, 'Missed a lot'),
              legend(WordBand.yellow, 'Missed sometimes'),
              legend(WordBand.light, 'Usually right'),
              legend(WordBand.dark, 'Consistent'),
              legend(WordBand.none, 'Not tried yet'),
            ],
          ),
        ],
      ),
    );
  }
}

/// The model's chance of recalling it, day by day (or week by week), with the 85% target as a dashed line.
class _StrengthOverTime extends ConsumerWidget {
  const _StrengthOverTime({required this.item, required this.now});
  final Item item;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final series = strengthSeries(item, ref.watch(myProgressProvider).log, now);
    if (series.length < 2) return const SizedBox.shrink();
    final last = series.last;
    final first = DateTime.fromMillisecondsSinceEpoch(series.first.at).toLocal();
    return Semantics(
      label: 'Estimated recall over time, now ${(last.chance * 100).round()}%',
      container: true,
      excludeSemantics: true,
      child: KCard.column(
        gap: 10,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Flexible(child: KLabel('Estimated recall')),
              const SizedBox(width: 12),
              Flexible(child: Text('85% target', textAlign: TextAlign.right, style: sans(13, color: k.muted))),
            ],
          ),
          Text('This estimate follows the line you’re most likely to forget. It can drop between reviews.', style: sans(14, color: k.muted, height: 1.4)),
          AspectRatio(
            aspectRatio: 320 / 150,
            child: CustomPaint(
              painter: _LinePainter(
                [for (final p in series) p.chance],
                '${_months[first.month - 1]} ${first.day}',
                grid: k.line,
                text: k.muted,
                card: k.card,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.startLabel, {required this.grid, required this.text, required this.card});
  final List<double> values;
  final String startLabel;
  final Color grid, text, card;
  static const _green = Color(0xFFB9E3B0), _peach = Color(0xFFF3D8B6);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 320;
    final l = 30 * s, r = 8 * s, t = 12 * s, b = 26 * s;
    double x(int i) => l + (size.width - l - r) * i / (values.length - 1);
    double y(double v) => t + (size.height - t - b) * (1 - v);
    void label(String str, Offset at, {TextAlign align = TextAlign.left, Color? color, FontWeight weight = FontWeight.w400}) {
      final tp = TextPainter(text: TextSpan(text: str, style: sans(10 * s, color: color ?? text, weight: weight)), textDirection: TextDirection.ltr)..layout();
      final dx = align == TextAlign.right ? at.dx - tp.width : at.dx;
      tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
    }

    final gridPaint = Paint()..color = grid..strokeWidth = 1;
    for (final v in [0.0, 0.5, 1.0]) {
      canvas.drawLine(Offset(l, y(v)), Offset(size.width - r, y(v)), gridPaint);
      label('${(v * 100).round()}%', Offset(l - 5 * s, y(v)), align: TextAlign.right);
    }
    // The 85% target, dashed.
    final dash = Paint()..color = _peach.withValues(alpha: 0.6)..strokeWidth = 1;
    for (var dx = l; dx < size.width - r; dx += 8 * s) {
      canvas.drawLine(Offset(dx, y(0.85)), Offset(math.min(dx + 4 * s, size.width - r), y(0.85)), dash);
    }
    final line = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < values.length; i++) {
      line.lineTo(x(i), y(values[i]));
    }
    final fill = Path.from(line)
      ..lineTo(x(values.length - 1), y(0))
      ..lineTo(x(0), y(0))
      ..close();
    canvas.drawPath(
      fill,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_green.withValues(alpha: 0.4), _green.withValues(alpha: 0.03)])
          .createShader(Rect.fromLTWH(0, t, size.width, size.height - t - b)),
    );
    canvas.drawPath(line, Paint()..color = _green..style = PaintingStyle.stroke..strokeWidth = 2 * s..strokeJoin = StrokeJoin.round);
    final end = Offset(x(values.length - 1), y(values.last));
    canvas.drawCircle(end, 4.5 * s, Paint()..color = _green);
    canvas.drawCircle(end, 4.5 * s, Paint()..color = card..style = PaintingStyle.stroke..strokeWidth = 2 * s);
    label('${(values.last * 100).round()}%', end + Offset(-8 * s, -11 * s), align: TextAlign.right, color: _green, weight: FontWeight.w700);
    label(startLabel, Offset(l, size.height - 8 * s));
    label('Today', Offset(size.width - r, size.height - 8 * s), align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.values != values || old.grid != grid;
}

/// A ring ([size] across, 104 by default) filled to [value] in the band's colour, with a big number and a small word in the middle.
class StrengthRing extends StatelessWidget {
  const StrengthRing({super.key, required this.value, required this.big, required this.small, this.band, this.size = 104, this.label});
  final double value;
  final String big, small;

  /// What a screen reader says, if not the two lines.
  final String? label;
  final Band? band;
  final double size;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final colour = band == null ? k.muted : bandColor(band!);
    return Semantics(
      label: label ?? '$big $small',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value.clamp(0.0, 1.0), colour, k.line),
          child: Padding(
            padding: EdgeInsets.all(size * 0.17),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(big, style: serif(26, weight: FontWeight.w500, color: k.ink, height: 1.05))),
                if (small.isNotEmpty) ...[const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(small, style: sans(11, color: k.muted)))],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.colour, this.track);
  final double value;
  final Color colour, track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawArc(rect, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, p..color = colour..strokeCap = StrokeCap.butt);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.colour != colour || old.track != track;
}


/// Widen a verse into a passage: the verses next to it in its chapter, the chosen ones highlighted. Tapping a verse stretches
/// the passage to reach it (or shortens it back); − and + move its end. At most [passageMax] verses. The passage opens on its
/// own page, where it can be learned and added to the plan as one item.
class _PassagePicker extends StatefulWidget {
  const _PassagePicker({required this.item, required this.run});
  final Item item;
  final List<Item> run;

  @override
  State<_PassagePicker> createState() => _PassagePickerState();
}

class _PassagePickerState extends State<_PassagePicker> {
  late final int _at = widget.run.indexWhere((i) => i.id == widget.item.id);
  late int _from = _at, _to = _at;

  List<Item> get _chosen => widget.run.sublist(_from, _to + 1);
  bool _fits(int from, int to) => runVerseCount(widget.run.sublist(from, to + 1)) <= passageMax;

  void _tap(int i) {
    setState(() {
      if (i < _from) {
        if (_fits(i, _to)) _from = i;
      } else if (i > _to) {
        if (_fits(_from, i)) _to = i;
      } else if (i == _from && i < _at) {
        _from = i + 1; // shorten from the start, never past the verse this page is about
      } else if (i == _to && i > _at) {
        _to = i - 1;
      }
    });
  }

  String _ref(List<Item> items) {
    if (items.length == 1) return items.first.prompt;
    final a = verseRange(items.first)!, b = verseRange(items.last)!;
    return '${a.book} ${a.chapter}:${a.from}–${b.to}';
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final n = runVerseCount(_chosen);
    final canMore = _to < widget.run.length - 1 && _fits(_from, _to + 1);
    final canLess = _to > _at;
    return KCard.column(
      gap: 10,
      children: [
        const KLabel('Make it a passage'),
        for (final (i, v) in widget.run.indexed)
          Semantics(
            button: true,
            selected: i >= _from && i <= _to,
            label: '${v.prompt}${i >= _from && i <= _to ? ', in the passage' : ''}',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _tap(i),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: i >= _from && i <= _to ? const Color(0x1AF3D8B6) : null,
                  border: Border(left: BorderSide(color: i >= _from && i <= _to ? const Color(0xFFF3D8B6) : Colors.transparent, width: 3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 26, child: Text('${verseRange(v)?.from ?? ''}', style: sans(12.5, weight: FontWeight.w700, color: k.muted))),
                    Expanded(
                      child: Text(v.text, style: serif(16.5, color: i >= _from && i <= _to ? k.ink : k.muted, height: 1.45)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: k.well, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              _StepBtn('−', canLess ? () => setState(() => _to--) : null, 'One verse fewer'),
              Expanded(
                child: Text('${_ref(_chosen)} · $n ${n == 1 ? 'verse' : 'verses'}',
                    textAlign: TextAlign.center, style: sans(15, weight: FontWeight.w700, color: k.ink)),
              ),
              _StepBtn('+', canMore ? () => setState(() => _to++) : null, 'One verse more'),
            ],
          ),
        ),
        Text(
          n >= passageMax ? 'A passage can be up to $passageMax verses.' : 'Tap a verse to start or end there.',
          textAlign: TextAlign.center,
          style: sans(13, color: k.muted),
        ),
        if (_chosen.length > 1) KButton('Open ${_ref(_chosen)}', onPressed: () => context.push('/item/${Uri.encodeComponent(passageId(_chosen))}')),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn(this.sign, this.onTap, this.label);
  final String sign, label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: k.card, borderRadius: BorderRadius.circular(12)),
          child: Text(sign, style: sans(22, color: onTap == null ? k.muted.withValues(alpha: 0.4) : k.ink)),
        ),
      ),
    );
  }
}

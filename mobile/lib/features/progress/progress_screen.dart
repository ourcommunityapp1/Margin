import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/content.dart';
import '../../engine/levels.dart' show bestDaysKept, daysKept;
import '../../engine/progress.dart';
import '../../engine/types.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../state/keep.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../window/appear_window.dart';
import '../window/light.dart';
import 'record.dart';

part 'progress_parts.dart';
part 'collections.dart';

const _mint = Color(0xffaaebcc), _peach = Color(0xfff5ca83), _cream = Color(0xfffcf5eb);
const _arrow = Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xaaffffff));

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    if (me == null) return const KPage(children: []);
    final data = LearningRecord(ref.watch(myProgressProvider), me.track, ref.watch(clockProvider)());
    final gallery = ref.watch(paintingsProvider);
    final art = data.paintings(gallery.asData?.value ?? []);
    final finished = data.completed.isNotEmpty;
    final show = finished ? data.completed : data.started;
    final keep = ref.watch(keepProvider);
    final review = keep == null ? <Item>[] : [for (final h in keep.review.isNotEmpty ? keep.review : keep.out) h.item];
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff203943), Color(0xff17272c), Color(0xff101a1d)],
          stops: [0, .38, .85],
        ),
      ),
      child: KPage(
        top: 0,
        children: [
          const KTitle('Progress'),
          for (final verses in [true, false]) _Total(data, verses, () => _items(context, data, verses, art, review)),
          _section(context, 'Time in the Word', () => _timeDetails(context, data), _TimeSummary(data), action: 'See more'),
          _section(
            context,
            finished
                ? 'Courses completed'
                : show.isEmpty
                ? 'Course windows'
                : 'Courses in progress',
            show.isEmpty ? null : () => _courses(context, data, art),
            show.isEmpty ? _hint(context, 'Complete a lesson to light the first panes of your course window.') : _Shelf(data, show.take(3).toList(), art),
            count: finished ? show.length : null,
          ),
          _section(
            context,
            'Verse paintings',
            art.isEmpty ? null : () => _gallery(context, data, art),
            gallery.hasError
                ? TextButton(onPressed: () => ref.invalidate(paintingsProvider), child: const Text('Reload paintings'))
                : gallery.isLoading
                ? const Center(child: CircularProgressIndicator())
                : art.isEmpty
                ? _hint(context, 'Memorize a verse from an illustrated course like Psalm 23 to collect its painting.')
                : _Carousel(key: ValueKey((me.id, art.first.art.path)), data: data, art: art),
          ),
        ],
      ),
    );
  }
}

Widget _hint(BuildContext context, String text) => Text(text, style: sans(14, color: context.k.muted, height: 1.45));

Widget _section(BuildContext context, String title, VoidCallback? open, Widget body, {int? count, String action = 'View all'}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  if (count != null)
                    TextSpan(
                      text: '  $count',
                      style: sans(14, color: context.k.muted),
                    ),
                ],
              ),
              style: serif(22, weight: FontWeight.w500, color: _cream, spacing: -.7, height: 1.1),
            ),
          ),
        ),
        if (open != null)
          TextButton(
            onPressed: open,
            style: TextButton.styleFrom(foregroundColor: _peach, padding: const EdgeInsets.only(left: 5)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action, style: sans(13, weight: FontWeight.w600)),
                const Icon(Icons.chevron_right_rounded, size: 16),
              ],
            ),
          ),
      ],
    ),
    const SizedBox(height: 6),
    body,
  ],
);

Future<void> _sheet(BuildContext context, String title, List<Widget> children) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xff19292d),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    clipBehavior: Clip.antiAlias,
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: serif(23, weight: FontWeight.w500, color: _cream, height: 1.15),
                    ),
                  ),
                  IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded, size: 19)),
                ],
              ),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 6, 20, 26), children: children),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _entry(BuildContext context, LearningRecord data, Item i, List<Artwork> art) {
  final painting = art.where((a) => a.art.ids.contains(i.id)).firstOrNull;
  final score = data.recall[i.id];
  final reference = isVerse(i) ? itemLabel(i) : '${getCollection(i.collection)?.title} · ${itemLabel(i)}';
  return ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(
      reference,
      style: sans(15, color: _cream, weight: FontWeight.w600),
    ),
    subtitle: Text(
      itemSubtitle(i),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: sans(13, color: context.k.muted),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (score != null) Text(score.score, style: sans(13, color: _mint)),
        _arrow,
      ],
    ),
    onTap: () => _sheet(context, itemLabel(i), [
      if (painting != null) _picture(painting, () => _painting(context, data, painting, art)),
      if (!isVerse(i)) Text(i.prompt, style: sans(17, color: _peach)),
      const SizedBox(height: 16),
      Text(i.text, style: serif(23, color: _cream, height: 1.35)),
      if (score != null) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: _hint(context, 'Recent recall · ${score.description}')),
      _route(context, 'Open lesson', '/item/${Uri.encodeComponent(i.id)}'),
    ]),
  );
}

// All Progress sheets are on the root navigator. Close them before routing
// back into the tab shell, keeping the original tab's scroll position.
Widget _route(BuildContext context, String title, String path) => KButton(
  title,
  quiet: true,
  onPressed: () {
    final router = GoRouter.of(context);
    Navigator.of(context, rootNavigator: true).popUntil((route) => route is! PopupRoute);
    router.push(path);
  },
);

void _items(BuildContext context, LearningRecord data, bool scripture, List<Artwork> art, List<Item> review) {
  final items = scripture ? data.verses : data.answers;
  final revisit = review.where((i) => isVerse(i) == scripture).toList();
  _sheet(context, scripture ? 'Verses memorized' : 'Catechism answers memorized', [
    _hint(
      context,
      items.isEmpty
          ? 'Recall a whole ${scripture ? 'verse' : 'catechism answer'} across three different days to see it here.'
          : '${items.length} memorized · Recent recall at right',
    ),
    if (items.any((i) => !data.dates.containsKey(i.id))) _hint(context, 'The chart includes only items with a known memorization date.'),
    if (revisit.isNotEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: _route(context, 'Review ${revisit.length}', '/lesson?mode=keep&items=${revisit.map((i) => i.id).join(',')}'),
      ),
    for (final i in items) _entry(context, data, i, art),
  ]);
}

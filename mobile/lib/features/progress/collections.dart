part of 'progress_screen.dart';

Widget _glass(PartWindow w, double size, {bool mini = true, List<double>? light, Key? key}) {
  final lit = light ?? w.lit;
  return AppearWindow(
    key: key,
    mini: mini,
    base: w.base,
    lit: lit,
    dusty: w.dusty,
    share: lit.fold<double>(0, (a, b) => a + b) / lit.length,
    size: size,
    started: true,
    label: '${w.title} window',
  );
}

class _Shelf extends StatelessWidget {
  const _Shelf(this.data, this.records, this.art);
  final LearningRecord data;
  final List<CourseRecord> records;
  final List<Artwork> art;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = (c.maxWidth - 16) / 3;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final r in records)
            SizedBox(
              width: width,
              child: InkWell(
                onTap: () => _window(context, data, r, art),
                child: Column(
                  children: [
                    _glass(r.window, math.min(108, width * .92), key: ValueKey((r.course.id, r.window.share))),
                    const SizedBox(height: 8),
                    Text(
                      r.course.title,
                      textAlign: TextAlign.center,
                      style: sans(12.5, color: _cream, height: 1.25),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

void _courses(BuildContext context, LearningRecord data, List<Artwork> art) {
  _sheet(context, 'Course windows', [
    _hint(context, 'Each lesson lights more of your course window.'),
    for (final group in [('Completed', data.completed), ('In progress', data.started)])
      if (group.$2.isNotEmpty) ...[
        Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: KLabel(group.$1)),
        for (final r in group.$2)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _glass(r.window, 48),
            title: Text(r.course.title, style: sans(15, color: _cream)),
            subtitle: Text('${r.learned} of ${r.total} learned'),
            trailing: _arrow,
            onTap: () => _window(context, data, r, art),
          ),
      ],
  ]);
}

void _window(BuildContext context, LearningRecord data, CourseRecord r, List<Artwork> art) {
  final parts = [
    for (var i = 0; i < r.window.count; i++) partWindow(r.course, data.track, data.progress, data.today, i),
  ].where((w) => w.share > 0).toList();
  if (parts.isEmpty) return;
  var w = parts.where((w) => w.index == r.window.index).firstOrNull ?? parts.last;
  var index = w.lit.lastIndexWhere((f) => f > 0);
  int replay = 0;
  _sheet(context, r.course.title, [
    StatefulBuilder(
      builder: (ctx, update) {
        // Only include the learner’s earned share of each item, even on replay
        // and on a course whose items have been studied out of order.
        final lit = [for (var j = 0; j < w.lit.length; j++) j <= index ? w.lit[j] : 0.0];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (parts.length > 1)
              Wrap(
                spacing: 6,
                children: [
                  for (final p in parts)
                    ChoiceChip(
                      label: Text('Part ${p.index + 1}'),
                      selected: p.index == w.index,
                      onSelected: (_) => update(() {
                        w = p;
                        index = w.lit.lastIndexWhere((f) => f > 0);
                      }),
                    ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: Text(r.learned == r.total ? 'Completed' : 'In progress', style: sans(14, color: _mint)),
                ),
                TextButton.icon(
                  onPressed: () => update(() {
                    replay++;
                    index = w.lit.lastIndexWhere((f) => f > 0);
                  }),
                  icon: const Icon(Icons.play_arrow_rounded, size: 17, color: _peach),
                  label: Text('Replay lighting', style: sans(13, color: _peach)),
                ),
              ],
            ),
            Center(
              child: _glass(w, math.min(232, MediaQuery.sizeOf(ctx).width * .6), mini: false, light: lit, key: ValueKey((w.index, index, replay))),
            ),
            const SizedBox(height: 12),
            Text(
              '${r.learned} of ${r.total} learned',
              textAlign: TextAlign.center,
              style: sans(14, color: ctx.k.muted),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              key: ValueKey((w.index, replay)),
              reverse: true,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < w.items.length; i++)
                    if (w.lit[i] > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          showCheckmark: false,
                          selectedColor: _mint,
                          shape: const StadiumBorder(),
                          labelStyle: sans(13, color: i == index ? context.k.ground : _cream),
                          selected: i == index,
                          label: Text(itemLabel(w.items[i])),
                          onSelected: (_) => update(() {
                            index = i;
                          }),
                        ),
                      ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Text(itemSubtitle(w.items[index]), style: serif(21, color: _cream, height: 1.32)),
            ),
            _route(context, 'Go to course', '/courses/${r.course.id}'),
            const SizedBox(height: 18),
            if (parts.length > 1) KLabel(w.title),
            for (var i = 0; i < w.items.length; i++)
              if (w.lit[i] > 0) _entry(context, data, w.items[i], art),
          ],
        );
      },
    ),
  ]);
}

Widget _picture(Artwork a, VoidCallback open, {int? width}) => Semantics(
  button: true,
  child: InkWell(
    onTap: open,
    child: Image.asset(a.art.path, semanticLabel: '${a.art.reference}. ${a.art.excerpt}', fit: BoxFit.contain, cacheWidth: width),
  ),
);

class _Carousel extends StatefulWidget {
  const _Carousel({required super.key, required this.data, required this.art});
  final LearningRecord data;
  final List<Artwork> art;
  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  final pages = PageController();
  int current = 0;
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.art;
    final pos = math.min(current, list.length - 1);
    final a = list[pos], date = widget.data.dates[a.item.id];
    void step(int n) => pages.animateToPage(
      (pos + n) % list.length,
      duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 1 : 320),
      curve: Curves.easeOut,
    );
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1.6,
          child: PageView.builder(
            controller: pages,
            itemCount: list.length,
            onPageChanged: (i) => setState(() => current = i),
            itemBuilder: (ctx, i) => _picture(list[i], () => _painting(context, widget.data, list[i], list)),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.art.reference,
                    style: serif(18, color: _cream, weight: FontWeight.w500),
                  ),
                  if (date != null) Text('Memorized ${shortDate(date)}', style: sans(12, color: context.k.muted)),
                ],
              ),
            ),
            if (list.length > 1) ...[
              IconButton(tooltip: 'Previous painting', icon: const Icon(Icons.chevron_left_rounded), onPressed: () => step(-1)),
              IconButton(tooltip: 'Next painting', icon: const Icon(Icons.chevron_right_rounded), onPressed: () => step(1)),
            ],
          ],
        ),
      ],
    );
  }
}

void _gallery(BuildContext context, LearningRecord data, List<Artwork> art) {
  _sheet(context, 'Verse paintings', [
    for (int i = 0; i < art.length; i += 2)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final a in art.skip(i).take(2))
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Column(
                  children: [
                    AspectRatio(aspectRatio: 1.35, child: _picture(a, () => _painting(context, data, a, art), width: 480)),
                    Text(a.art.reference, style: sans(13, color: _cream)),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          if (i + 1 == art.length) const Spacer(),
        ],
      ),
    _hint(
      context,
      'Original AI-generated artwork. Scripture taken from the New American Standard Bible® (NASB®), Copyright © 1960, 1971, 1977, 1995, 2020 by The Lockman Foundation. All rights reserved. www.lockman.org',
    ),
  ]);
}

void _painting(BuildContext context, LearningRecord data, Artwork a, List<Artwork> art) {
  final date = data.dates[a.item.id], score = data.recall[a.item.id];
  final mate = art.where((p) => p.item.id == a.item.id && p.art.path != a.art.path).firstOrNull;
  var replay = 0;
  _sheet(context, 'Painting', [
    StatefulBuilder(
      builder: (ctx, update) => Column(
        children: [
          TweenAnimationBuilder<double>(
            key: ValueKey(replay),
            duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(ctx) ? 1 : 750),
            tween: Tween(begin: 0, end: 1),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => Opacity(
              opacity: v,
              child: Transform.scale(scale: .86 + .14 * v, child: child),
            ),
            child: _picture(
              a,
              () => showDialog<void>(
                context: ctx,
                builder: (d) => Dialog.fullscreen(
                  backgroundColor: Colors.black,
                  child: SafeArea(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: InteractiveViewer(
                            maxScale: 5,
                            child: Image.asset(a.art.path, fit: BoxFit.contain, semanticLabel: a.art.excerpt),
                          ),
                        ),
                        Align(
                          alignment: Alignment.topRight,
                          child: CloseButton(color: Colors.white, onPressed: () => Navigator.pop(d)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          _hint(ctx, a.art.medium),
          TextButton.icon(
            onPressed: () => update(() => replay++),
            icon: const Icon(Icons.replay_rounded, color: _peach),
            label: Text('Replay award', style: sans(14, color: _peach)),
          ),
        ],
      ),
    ),
    Center(child: KLabel(itemLabel(a.item))),
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(
        a.item.text,
        style: serif(24, color: _cream, height: 1.32),
        textAlign: TextAlign.center,
      ),
    ),
    Center(child: _hint(context, 'NASB 2020')),
    if (mate != null)
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: SizedBox(width: 70, child: _picture(mate, () => _painting(context, data, mate, art), width: 240)),
        title: const Text('Companion painting'),
        subtitle: Text(mate.art.reference),
        trailing: _arrow,
        onTap: () => _painting(context, data, mate, art),
      ),
    if (date != null) ListTile(contentPadding: EdgeInsets.zero, title: const Text('Memorized'), trailing: Text(shortDate(date))),
    if (score != null) ListTile(contentPadding: EdgeInsets.zero, title: const Text('Recent recall'), trailing: Text(score.score)),
    _route(context, 'Open lesson', '/item/${Uri.encodeComponent(a.item.id)}'),
  ]);
}

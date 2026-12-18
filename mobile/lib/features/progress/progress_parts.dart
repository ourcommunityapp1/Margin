part of 'progress_screen.dart';

Widget _panel(VoidCallback tap, List<Color> colors, Widget child) => Container(
  decoration: BoxDecoration(
    gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
    border: Border.all(color: const Color(0x22ffffff)),
    borderRadius: BorderRadius.circular(22),
  ),
  child: Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(padding: const EdgeInsets.fromLTRB(17, 13, 17, 15), child: child),
    ),
  ),
);

class _Total extends StatelessWidget {
  const _Total(this.data, this.scripture, this.open);
  final LearningRecord data;
  final bool scripture;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final tone = scripture ? _mint : _peach;
    final items = scripture ? data.verses : data.answers;
    final points = data.trend(items);
    final first = months[(data.today.month + 5) % 12], last = months[data.today.month - 1];
    final title = scripture ? 'Verses memorized' : 'Catechism answers memorized';
    final delta = points.last - points[5];
    return _panel(
      open,
      scripture ? const [Color(0xff2e4949), Color(0xff223435)] : const [Color(0xff3c3932), Color(0xff302f2c)],
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: serif(19, color: _cream, weight: FontWeight.w500, spacing: -.5, height: 1.22),
                ),
              ),
              _arrow,
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${items.length}',
                      style: serif(51, weight: FontWeight.w500, color: _cream, height: 1.12, spacing: -2),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (delta > 0) ...[Icon(Icons.trending_up_rounded, color: tone, size: 16), const SizedBox(width: 4)],
                        Flexible(
                          child: Text(
                            delta > 0
                                ? '$delta this month'
                                : points.last < items.length
                                ? 'All time'
                                : items.isEmpty
                                ? 'Just starting'
                                : 'All time',
                            style: sans(12.5, weight: FontWeight.w500, color: tone),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (points.last > 0)
                Expanded(
                  child: Semantics(
                    label: 'Dated totals from $first through $last. ${points.join(', ')}',
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 62,
                          child: CustomPaint(painter: _Line(points, tone)),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final m in [first, last]) Text(m, style: sans(11, color: context.k.muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends CustomPainter {
  const _Line(this.values, this.tint);
  final List<int> values;
  final Color tint;
  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final (i, n) in values.indexed) Offset(7 + (size.width - 14) * i / (values.length - 1), size.height - 7 - (size.height - 15) * n / values.last),
    ];
    final line = Path()..addPolygon(points, false);
    final fill = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    final grid = Paint()..color = tint.withValues(alpha: .16);
    for (final y in [8.0, size.height / 2, size.height - 7]) {
      for (double x = 7; x < size.width - 7; x += 5) {
        canvas.drawLine(Offset(x, y), Offset(x + 2, y), grid);
      }
    }
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint.withValues(alpha: .34), tint.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    final pen = Paint()
      ..color = tint
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(line, pen);
    canvas.drawCircle(
      points.last,
      6.4,
      pen
        ..color = tint.withValues(alpha: .5)
        ..strokeWidth = 1,
    );
    for (final p in points) {
      canvas.drawCircle(
        p,
        p == points.last ? 3.9 : 2.2,
        pen
          ..color = tint
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_Line old) => old.values != values || old.tint != tint;
}

class _TimeSummary extends StatelessWidget {
  const _TimeSummary(this.data);
  final LearningRecord data;
  @override
  Widget build(BuildContext context) => _panel(
    () => _timeDetails(context, data),
    const [Color(0xff243338), Color(0xff182c2d)],
    Row(
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (data.trimmed) _hint(context, 'Recent history'),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  timeSpent(data.totalMs),
                  style: serif(35, weight: FontWeight.w500, color: _cream, spacing: -1),
                ),
              ),
              Text('${timeSpent(data.weekMs)} this week', style: sans(12.5, color: const Color(0xffbdd2cf))),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(flex: 5, child: _Heat(data, 8)),
      ],
    ),
  );
}

class _Heat extends StatelessWidget {
  const _Heat(this.data, this.weeks);
  final LearningRecord data;
  final int weeks;
  @override
  Widget build(BuildContext context) {
    final cells = data.heat(weeks);
    final peak = data.peak;
    return Column(
      children: [
        for (int row = 0; row < 7; row++)
          Row(
            children: [
              for (int col = 0; col < weeks; col++)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.78,
                    child: Container(
                      margin: const EdgeInsets.all(1.4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: Color.lerp(const Color(0xff374849), _mint, math.sqrt(cells[col * 7 + row] / peak)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 5),
        Text('Last $weeks weeks', style: sans(11, color: context.k.muted)),
      ],
    );
  }
}

void _timeDetails(BuildContext context, LearningRecord data) {
  final current = daysKept(data.progress.days, dateKey(data.today));
  final best = math.max(current, bestDaysKept(data.progress.days));
  _sheet(context, 'Time in the Word', [
    Text(timeSpent(data.totalMs), style: serif(40, color: _cream)),
    _hint(
      context,
      data.trimmed
          ? 'Practice time in the most recent answers saved on this device. Older activity may be missing.'
          : 'Time spent practicing verses and answers in Katekize.',
    ),
    const SizedBox(height: 18),
    _Heat(data, 12),
    const SizedBox(height: 15),
    _hint(context, 'Each column starts on Sunday. Brighter days show more practice time.'),
    for (final row in [
      ('This week', timeSpent(data.weekMs)),
      ('Days practiced', '${data.progress.days.toSet().length}'),
      ('Current streak', '$current'),
      ('Longest streak', '$best'),
    ])
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(row.$1),
        trailing: Text(row.$2, style: sans(16, color: _cream)),
      ),
  ]);
}

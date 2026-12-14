import 'package:material_ui/material_ui.dart';

import '../../engine/progress.dart' show grades;
import '../../state/item_stats.dart' show RecentRecall;
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Keep the explanation on Plan and How it works in sync with the scores.
class RecallGuide extends StatelessWidget {
  const RecallGuide({super.key, required this.heading, required this.fontSize});
  final Widget heading;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return KCard.column(
      gap: 12,
      children: [
        heading,
        Text(
          'Recent recall counts the first try on up to ${RecentRecall.limit} recent steps for each verse or answer. '
          'Typing, speaking and first letters count. '
          'A separate grade for the session helps decide when you review again.',
          style: sans(fontSize, color: k.muted, height: 1.5),
        ),
        for (final grade in grades.values)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 92, child: Text(grade.word, style: sans(16, weight: FontWeight.w600, color: k.ink))),
              const SizedBox(width: 12),
              Expanded(child: Text(grade.means, style: sans(fontSize, color: k.muted, height: 1.45))),
            ],
          ),
      ],
    );
  }
}

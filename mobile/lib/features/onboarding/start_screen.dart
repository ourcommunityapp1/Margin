// First run (src/app/heir/start/page.tsx): a name, what to memorize, a daily goal, then Today. Each step fits on one
// screen (owner, 2026-12-01): a few courses with "More courses" for the rest, and four goals in a grid with when the
// course would be learned. The fuller dates and what long-term memory means are on the plan screen.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/household.dart';
import '../../engine/content.dart';
import '../../engine/types.dart';
import '../../engine/planner.dart' show defaultGoal;
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'choices.dart';
import '../../platform/analytics.dart';

enum _Step { name, course, goal }

class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  final _name = TextEditingController();
  _Step _step = _Step.name;
  String? _course;
  int? _minutes = defaultGoal;
  String _tracked = '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _begin(bool hasSomeone) {
    final course = _course;
    if (course == null) return;
    final id = newId(), now = ref.read(clockProvider)();
    ref.read(householdProvider.notifier).update(
          (h) => setPlan(hasSomeone ? h : addMember(h, _name.text, Track.adult, id, now), Plan(course: course, minutes: _minutes ?? defaultGoal)),
        );
    final h = ref.read(householdProvider);
    Analytics.track('setup_completed', {
      'daily_minutes': _minutes ?? defaultGoal,
      'course_count': 1,
      'has_children': h.members.any((m) => m.track == Track.child),
    });
    context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final household = ref.watch(householdProvider);
    final hasSomeone = household.members.isNotEmpty;
    final askName = _step == _Step.name && !hasSomeone;
    final now = ref.watch(clockProvider)();
    // Each setup step once as it comes into view (the analytics plan's setup funnel).
    final stepName = askName ? 'name' : _step == _Step.goal && _course != null ? 'goal' : 'course';
    if (stepName != _tracked) {
      _tracked = stepName;
      Analytics.track('setup_step_viewed', {'step': stepName, 'step_index': const {'name': 1, 'course': 2, 'goal': 3}[stepName]});
    }

    Widget heading(String text) => Semantics(header: true, child: Text(text, style: serif(28, weight: FontWeight.w600, color: k.ink, height: 1.2)));

    final Widget card;
    if (askName) {
      card = KCard.column(children: [
        heading('What’s your name?'),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KTextField(
                controller: _name,
                label: 'First name',
                hint: 'First name',
                autofocus: true,
                maxLength: 40,
                autofillHints: const [AutofillHints.givenName],
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) {
                  if (_name.text.trim().isNotEmpty) setState(() => _step = _Step.course);
                },
              ),
              const SizedBox(height: 16),
              KButton('Continue', onPressed: _name.text.trim().isEmpty ? null : () => setState(() => _step = _Step.course)),
            ],
          ),
        ),
      ]);
    } else if (_step == _Step.goal && _course != null) {
      final course = courseFor(_course)!;
      card = KCard.column(children: [
        heading('How long each day?'),
        StartGoalChoices(value: _minutes, onChanged: (m) => setState(() => _minutes = m), course: course, now: now),
        KButton('Start', onPressed: _minutes == null ? null : () => _begin(hasSomeone)),
        KButton('Back', quiet: true, onPressed: () => setState(() => _step = _Step.course)),
      ]);
    } else {
      card = KCard.column(children: [
        heading('What would you like to memorize?'),
        StartCourseChoices(value: _course, onChanged: (c) => setState(() => _course = c)),
        KButton('Continue', onPressed: _course == null ? null : () => setState(() => _step = _Step.goal)),
        if (!hasSomeone) KButton('Back', quiet: true, onPressed: () => setState(() => _step = _Step.name)),
      ]);
    }

    return KPage(
      // A new step starts at the top, not where the last one was scrolled to.
      key: ValueKey(askName ? 'name' : _step),
      bare: true,
      pushDown: true,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const KMark(width: 24, height: 28),
              const SizedBox(width: 10),
              Text('Katekize', style: serif(24, weight: FontWeight.w500, color: k.ink)),
            ],
          ),
        ),
        card,
      ],
    );
  }
}

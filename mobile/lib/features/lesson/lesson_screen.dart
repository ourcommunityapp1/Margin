// Runs a lesson (src/app/heir/ui/lesson.tsx LessonRunner): a progress bar, the step's card, a feedback sheet after each
// answer, and a second try at the end for anything missed. Every answer is recorded; when the last one is done the
// lesson is saved to the person's progress (finishSession, settle) and Today's record, and the done screen shows how
// it went.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/verses.dart';
import '../../engine/content.dart';
import '../../platform/analytics.dart';
import '../../platform/haptics.dart';
import '../../engine/dayplan.dart';
import '../../engine/lesson.dart' as lesson;
import '../../engine/levels.dart';
import '../../engine/observe.dart' show testedPositions;
import '../../engine/tiers.dart';
import '../../ui/stone.dart';
import '../../engine/measures.dart';
import '../../engine/memory.dart';
import '../../engine/notes.dart';
import '../notes/note_card.dart';
import '../../state/notes_ledger.dart';
import '../../engine/models.dart';
import '../../engine/planner.dart' as planner;
import '../../engine/progress.dart';
import '../../engine/types.dart';
import '../../data/household.dart' show addVerse, newId;
import '../../state/feedback.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../today/today_cards.dart' show RoseCard;
import '../window/light.dart';
import '../window/reveal_window.dart';
import 'labels.dart';
import '../onboarding/keep_card.dart' show KeepFinishCard;
import 'outcome.dart';
import 'session.dart';
import 'step_frame.dart';
import 'steps.dart';


/// The text before a part's lead-in: the verse or answer up to where the part being practised starts.
String contextBefore(Item item, Track track, String lead) {
  if (lead.isEmpty) return '';
  final c = item.chunks[track]!;
  final at = c.indexOf(lead);
  return at > 0 ? c.sublist(0, at).join(' ') : '';
}

/// How a lesson went, for the done screen.
class _Finished {
  const _Finished({required this.right, required this.total, required this.minutes, required this.ups, required this.awards, required this.kept});
  final int right, total, minutes, kept;
  final List<({String itemId, int from, int to})> ups;
  final List<String> awards;
}

class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.session, required this.track});

  final Session session;
  final Track track;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  late List<lesson.Step> _queue = [...widget.session.steps];
  int _pos = 0;
  Outcome? _feedback;
  _Finished? _finished;
  final Set<String> _retried = {};

  /// One meaning note beside a right answer, once a session (ADR-007): not in lock-in checkpoints or the night and morning
  /// recalls.
  ({Note note, bool verse})? _noteNow;

  /// The note chosen for this lesson, on its own screen after the answer it came with (owner, 2026-12-03): at most one a
  /// lesson, always about the verse or answer just practised.
  ({Note note, bool verse, String itemId})? _thinkOn;
  bool _noteUsed = false;
  NoteKind? _lastNoteKind;

  /// The NASB text of this session's verses, fetched as the lesson starts so it is ready when the verse comes up.
  final Map<String, NasbVerse> _nasb = {};

  @override
  void initState() {
    super.initState();
    if (widget.session.steps.isNotEmpty) {
      Analytics.track('lesson_started', {
        'kind': widget.session.kind,
        'course_id': widget.session.courseId,
        'step_count': widget.session.steps.length,
        'from': widget.session.cardId != null ? 'today' : widget.session.mode,
      });
    }
    final api = ref.read(verseApiProvider);
    for (final step in widget.session.steps.where((s) => s.kind == 'verse')) {
      api.nasb(step.itemId).then((v) {
        if (v != null && mounted) setState(() => _nasb[step.itemId] = v);
      });
    }
  }

  /// One result per step, the first time it was answered.
  final Map<String, StepResult> _results = {};
  DateTime _stepStart = DateTime.now();
  int _activeMs = 0;

  static String _key(lesson.Step s) => s.id.replaceAll(RegExp(r':typed$'), '');

  Session get _session => widget.session;

  void _report(Outcome o) {
    // Checking an answer puts the keyboard away, so the feedback has the room.
    FocusManager.instance.primaryFocus?.unfocus();
    final step = _queue[_pos];
    // The welcome lesson's easy questions teach about the catechism, not the answer: not graded or repeated.
    if (step.kind == 'quiz') {
      o.ok ? Haptics.right() : Haptics.wrong();
      setState(() => _feedback = o);
      return;
    }
    o.ok ? Haptics.right() : Haptics.wrong();
    final now = ref.read(clockProvider)();
    final key = _key(step);
    final mine = ref.read(myProgressProvider);
    // The chance the model gave before this answer, kept beside it so we can check the model is right.
    final chance = const ['type', 'say', 'letters'].contains(step.kind) ? predictedChance(mine.cards[step.itemId], now) : null;
    _results.putIfAbsent(
      key,
      () => StepResult(
        itemId: step.itemId,
        kind: step.kind,
        correct: o.ok,
        hints: o.hints ?? 0,
        ms: DateTime.now().difference(_stepStart).inMilliseconds,
        review: step.review,
        p: chance,
        part: step.part,
        of: step.partOf,
        words: step.text != null && step.kind != 'verse' ? wordCount(step.text!) : null,
        misses: o.misses,
        // A wrong spot answer missed the word it asked about (as the website records it).
        missed: o.missedAt != null && o.missedAt!.isNotEmpty
            ? o.missedAt!.take(60).toList()
            : step.kind == 'spot' && !o.ok && step.wrongIndex != null
            ? [step.wrongIndex!]
            : null,
        // The words a quick step asked about (blanks, spot), so the word-by-word view moves only those.
        tested: testedPositions(kind: step.kind, blanks: step.blanks, wrongIndex: step.wrongIndex)?.take(60).toList(),
      ),
    );
    final session = _session;
    final store = ref.read(storeProvider);
    if (o.ok && !_noteUsed && session.kind != 'checkpoint' && !session.night && !session.rise && !_retried.contains(key)) {
      final ledger = readLedger(store);
      final n = nextPeriodic(allNotes, step.itemId, ledger, now.millisecondsSinceEpoch, _lastNoteKind);
      if (n != null) _noteNow = (note: n, verse: showVerseFirst(ledger, n.id));
    }
    setState(() {
      if (!o.ok && !_retried.contains(key)) {
        _retried.add(key);
        _queue = [..._queue, step];
      }
      _feedback = o;
    });
  }

  void _advance() {
    final note = _noteNow;
    if (note != null) {
      markSeen(ref.read(storeProvider), [note.note.id], ref.read(clockProvider)().millisecondsSinceEpoch);
      _noteUsed = true;
      _lastNoteKind = note.note.kind;
      _noteNow = null;
      // Show it on its own screen first; its Continue moves on.
      setState(() => _thinkOn = (note: note.note, verse: note.verse, itemId: note.note.itemId));
      return;
    }
    _thinkOn = null;
    _activeMs += DateTime.now().difference(_stepStart).inMilliseconds.clamp(0, 120000);
    _stepStart = DateTime.now();
    final n = _pos + 1;
    if (n < _queue.length) {
      setState(() {
        _feedback = null;
        _pos = n;
      });
      return;
    }
    _finish();
  }

  /// Saves the lesson: the answers into the person's progress, the stones they have now earned, and Today's record.
  void _finish() {
    final now = ref.read(clockProvider)();
    final session = _session;
    final recorded = _results.values.toList();
    final mine = memberProgress(ref.read(progressProvider), session.memberId);
    final next = finishSession(
      mine,
      results: recorded,
      learned: session.units,
      courseId: session.courseId,
      checkpoint: session.kind == 'checkpoint' ? session.group?.key : null,
      now: now,
      grading: 'v2',
      keepRules: (tz: null),
    );
    final settled = settle(next, allItems(), widget.track, now);
    final marked = session.rise
        ? markRisen(settled.progress)
        : session.night
            ? markNight(settled.progress, {for (final s in session.steps) s.itemId}.toList(), now)
            : settled.progress;
    final secs = (_activeMs / 1000).round().clamp(1, 1 << 30);
    // Today's record: what kind of session this was, so Today ticks off its card and adds up the minutes.
    final kind = session.rise
        ? 'rise'
        : session.night
            ? 'night'
            : session.mode == 'extra' || session.mode == 'item' || (session.mode == 'keep' && session.cardId == null)
                ? 'extra'
                : session.kind == 'review'
                    ? 'review'
                    : 'lesson';
    final saved = marked.copyWith(
      today: withSession(
        marked.today,
        localDay(now),
        DaySession(newId(), iso(now), secs, session.dayCourse, kind, session.cardId),
      ),
    );
    ref.read(progressProvider.notifier).update((all) => {...all, session.memberId: saved});
    // Learning a verse on its own puts it in the plan (its reviews follow), without bringing its whole course along.
    if (session.mode == 'learn' && session.units.isNotEmpty) {
      ref.read(householdProvider.notifier).update((h) => addVerse(h, session.units.first.itemId, session.courseId));
    }
    Haptics.finished();
    // A new level from Recalled up (the news the finish screen shows): felt once the window's new light has arrived (about
    // three and a half seconds in). Familiar comes with every lesson, so it isn't news.
    if (settled.ups.any((u) => u.to >= recalled && tierIndex(u.to) > tierIndex(u.from))) {
      Future<void>.delayed(const Duration(milliseconds: 3600), () {
        if (mounted) Haptics.stone();
      });
    }
    final recall = recorded.where((r) => r.kind != 'intro').toList();
    for (final u in settled.ups) {
      if (u.to >= recalled && tierIndex(u.to) > tierIndex(u.from)) Analytics.track('level_reached', {'level': u.to, 'course_id': session.courseId});
    }
    // A window fully lit by this lesson.
    final dayCourse = courseFor(session.dayCourse);
    final before = session.before;
    if (dayCourse != null && before != null && before.share < 0.999 && windowLight(courseItems(dayCourse), widget.track, settled.progress, now).share >= 0.999) {
      Analytics.track('window_completed', {'course_id': dayCourse.id});
    }
    Analytics.track('lesson_completed', {
      'kind': session.kind,
      'course_id': session.courseId,
      'seconds': secs,
      'steps_wrong': recall.where((r) => !r.correct).length,
    });
    setState(() {
      _feedback = null;
      _finished = _Finished(
        right: recall.where((r) => r.correct).length,
        total: recall.length,
        minutes: (_activeMs / 60000).round().clamp(1, 1 << 30),
        ups: settled.ups,
        awards: settled.awards,
        kept: daysKept(settled.progress.days, localDay(now)),
      );
    });
  }

  /// Left before the last step: which step, so the steps that make people quit can be found (analytics plan).
  @override
  void dispose() {
    if (_finished == null && _queue.isNotEmpty) {
      Analytics.track('lesson_abandoned', {
        'kind': _session.kind,
        'course_id': _session.courseId,
        'step_index': _pos + 1,
        'step_count': _queue.length,
        'step_kind': _queue[_pos.clamp(0, _queue.length - 1)].kind,
        'wrong_so_far': _results.values.where((r) => !r.correct).length,
        'seconds': (_activeMs / 1000).round(),
      });
    }
    super.dispose();
  }

  /// Say steps become typing; a typing step that would then repeat the same words right after is dropped.
  void _cantSpeak() {
    setState(() {
      final mapped = [for (final (i, s) in _queue.indexed) i >= _pos ? lesson.withoutSpeaking(s) : s];
      _queue = [
        for (final (i, s) in mapped.indexed)
          if (!(i > _pos && i > 0 && s.kind == 'type' && mapped[i - 1].kind == 'type' && mapped[i - 1].itemId == s.itemId && mapped[i - 1].text == s.text)) s,
      ];
    });
  }

  void _exit() => context.canPop() ? context.pop() : context.go('/today');

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final pad = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    if (_queue.isEmpty) {
      return KPage(bare: true, pushDown: true, children: [
        const SizedBox(height: 40),
        KCard.column(gap: 16, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Nothing to review yet.', style: serif(26, weight: FontWeight.w600, color: k.ink, height: 1.25)),
            TextSpan(text: ' Finish a lesson first, and it will come back here.', style: serif(26, color: k.muted, height: 1.25)),
          ])),
          KButton('Back to Today', onPressed: _exit),
        ]),
      ]);
    }
    if (_finished != null) return _Done(session: _session, finished: _finished!, onExit: _exit, track: widget.track);

    final step = _queue[_pos];
    final item = getItem(step.itemId)!;
    final feedback = _feedback;
    final retry = _retried.contains(_key(step)) && _queue.indexOf(step) != _pos;
    final band = feedback == null ? null : bandFor(ok: feedback.ok, slip: feedback.slip, misses: feedback.misses, share: feedback.share, close: feedback.close);
    // A whole answer from memory, perfect: celebrated.
    final celebrate = band == FeedbackBand.perfect && (step.kind == 'type' || step.kind == 'say');

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              KSize.pageSide + pad.left,
              8 + pad.top,
              KSize.pageSide + pad.right,
              (keyboard > pad.bottom ? 8 + keyboard : KSize.pageTop + pad.bottom),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: KSize.pageMaxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Semantics(
                          button: true,
                          label: 'End lesson',
                          child: Material(
                            color: k.card,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _exit,
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: Center(child: KIcon('<path d="M6 6l12 12M18 6L6 18"/>', size: 16, color: k.ink, strokeWidth: 2.2)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            label: 'Lesson progress',
                            value: '$_pos of ${_queue.length}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Container(
                                height: 6,
                                color: k.card,
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: _pos / _queue.length,
                                  child: Container(decoration: BoxDecoration(color: k.ink, borderRadius: BorderRadius.circular(3))),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_session.kind == 'checkpoint' && _pos == 0 && feedback == null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: 'Lock it in.', style: sans(15, weight: FontWeight.w700, color: k.ink, height: 1.45)),
                            TextSpan(
                              text: ' Each of ${_session.group != null ? groupLabel(_session.group!) : 'these'}, from memory. This is meant to be hard.',
                            ),
                          ]),
                          style: sans(15, color: k.ink, height: 1.45),
                        ),
                      ),
                    const SizedBox(height: 8),
                    if (_thinkOn case final t?) ...[
                      Expanded(child: _ThinkOn(note: t.note, verse: t.verse, itemId: t.itemId)),
                      const SizedBox(height: 10),
                      KButton('Continue', onPressed: _advance),
                    ] else
                    Expanded(
                      child: StepChrome(
                        locked: feedback != null,
                        header: _header(step, item, retry),
                        lead: step.lead != null && !const {'intro', 'info', 'verse', 'quiz', 'match', 'meaning'}.contains(step.kind)
                            ? ContextBefore(contextBefore(item, widget.track, step.lead!))
                            : null,
                        child: KeyedSubtree(key: ValueKey('${step.id}-$_pos'), child: _stepWidget(step, item)),
                      ),
                    ),
                    if (feedback != null && _thinkOn == null) ...[const SizedBox(height: 10), _Feedback(feedback: feedback, band: band!, celebrate: celebrate, retryLater: !feedback.ok && !retry && step.kind != 'quiz', onContinue: _advance)],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── What goes at the top of a step's card ──

  List<Widget> _header(lesson.Step step, Item item, bool retry) {
    final k = context.k;
    final units = _session.steps.where((s) => s.unit != null).map((s) => s.unit!);
    final u = units.where((x) => x.itemId == step.itemId).firstOrNull;
    final part = !step.review && u != null && u.of > 1 ? ' · Part ${u.part} of ${u.of}' : '';
    final title = '${itemLabel(item)}$part';
    // A lock-in says so on every question; elsewhere, practice on earlier questions is marked Review.
    final tag = _session.kind == 'checkpoint' ? 'Lock it in · ${(_pos + 1).clamp(1, _queue.length)} of ${_queue.length}' : step.review ? 'Review' : null;
    final second = retry ? ' · Second try' : '';

    Widget tagged(String text) => Row(
          children: [
            if (tag != null) ...[KTag(tag), const SizedBox(width: 8)],
            Flexible(child: KLabel(text)),
          ],
        );
    // While the keyboard is up, only what's needed to answer: the question, smaller, with no label line. (The "last practised ·
    // strength" line is gone: too much on a step.)
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    switch (step.kind) {
      case 'intro' || 'info' || 'verse':
        return const [];
      case 'quiz':
        return const [KLabel('Welcome')];
      case 'match' || 'meaning':
        return [tagged('${step.kind == 'meaning' ? title : 'Match'}$second')];
      default:
            return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // No course label, question number or "Review" tag: the question is enough. Only a lock-in or a second try says so.
              if (!typing && (_session.kind == 'checkpoint' || second.isNotEmpty)) ...[
                Row(children: [if (_session.kind == 'checkpoint') KTag(tag!) else KTag(second.replaceFirst(' · ', ''))]),
                const SizedBox(height: 8),
              ],
              Text(item.prompt, style: serif(typing ? 18 : 21, weight: FontWeight.w500, color: k.ink, height: 1.3)),
            ],
          ),
        ];
    }
  }

  Widget _stepWidget(lesson.Step step, Item item) => switch (step.kind) {
        'intro' => IntroStep(item: item, track: widget.track, step: step, onNext: _advance),
        'info' => InfoStep(step: step, onNext: _advance),
        'verse' => VerseStep(step: step, onNext: _advance, nasb: _nasb[step.itemId]),
        'quiz' || 'meaning' => MeaningStep(step: step, onReport: _report),
        'next' => NextStep(step: step, onReport: _report),
        'match' => MatchStep(step: step, onReport: _report),
        'spot' => SpotStep(step: step, onReport: _report),
        'order' => OrderStep(step: step, onReport: _report),
        'blanks' => BlanksStep(step: step, onReport: _report),
        'letters' => LettersStep(step: step, onReport: _report),
        'type' => TypeStep(step: step, onReport: _report),
        'say' => SayStep(step: step, onReport: _report, onCantSpeak: _cantSpeak),
        _ => KCard(child: Text('Unknown step: ${step.kind}')),
      };
}

/// The lesson is done and saved (lesson.tsx Done, without the window or the share).
class _Done extends ConsumerWidget {
  const _Done({required this.session, required this.finished, required this.onExit, required this.track});
  final Session session;
  final _Finished finished;
  final VoidCallback onExit;
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.k;
    final mine = ref.watch(myProgressProvider);
    final now = ref.read(clockProvider)();
    final course = courseFor(session.courseId);
    final items = course == null ? const <Item>[] : courseItems(course);
    final upNext = course == null ? null : planner.planNext(courseId: course.id, items: items, track: track, p: mine, now: now);
    final first = session.units.isEmpty ? null : session.units.first;
    final partial = first != null && first.part < first.of;
    final kind = session.label == 'Welcome' ? 'Welcome lesson complete' : '${session.label} complete';
    // Only a move to a new level from Recalled up is news (Familiar comes with every lesson).
    final tierUps = [for (final u in finished.ups) if (u.to >= recalled && tierIndex(u.to) > tierIndex(u.from)) u];
    final top = tierUps.isEmpty ? null : tierUps.first;
    final topItem = top == null ? null : getItem(top.itemId);
    final topLevel = top == null ? null : tierOf(top.to);
    final message = session.kind == 'checkpoint'
        ? 'From here they come back on a spaced schedule: soon for any you found hard, then further apart each time you remember them.'
        : session.kind == 'review'
            ? 'Each review waits until you’re close to forgetting, which is when recalling it helps most.'
            : partial
                ? 'Part ${first.part} of ${first.of} learned. The next lesson continues it.'
                : '';
    // Started from the course (not Today's cards): offer the next one straight away.
    final cta = session.cardId != null || session.courseId.isEmpty || upNext == null ? null : upNext.kind == 'checkpoint' ? 'Lock them in now' : 'Next lesson';

    // The window: as it was, then the new light arriving (a lesson that lit nothing still shows the window).
    final before = session.before;
    final dayCourse = courseFor(session.dayCourse);
    Widget? window;
    if (before != null && dayCourse != null) {
      final all = courseItems(dayCourse);
      final after = windowLight(all, track, mine, now);
      final fresh = [for (final (i, it) in all.indexed) if (after.lit[i] > (i < before.lit.length ? before.lit[i] : 0) + 1e-6) it];
      final part = fresh.isNotEmpty ? partOf(dayCourse, fresh.first.id) : partWindow(dayCourse, track, mine, now).index;
      final at = {for (final (i, it) in all.indexed) it.id: i};
      final partItems = courseParts(dayCourse)[part].items;
      List<T> pick<T>(List<T> v, T zero) => [for (final it in partItems) (at[it.id] ?? 0) < v.length ? v[at[it.id] ?? 0] : zero];
      final names = fresh.map(itemLabel).join(', ');
      window = RoseCard(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        children: [
          RevealWindow(
            base: windowBase(dayCourse.id, part),
            before: pick(before.lit, 0.0),
            after: pick(after.lit, 0.0),
            dustyBefore: pick(before.dusty, false),
            dustyAfter: pick(after.dusty, false),
            label: names.isEmpty ? 'Your window' : 'Your window: new light for $names',
          ),
          if (names.isNotEmpty) Text('New light: $names', textAlign: TextAlign.center, style: serif(19, color: const Color(0xFFF4EFE6))),
        ],
      );
    }

    return KPage(
      bare: true,
      pushDown: true,
      children: [
        window ?? const SizedBox(height: 40),
        KCard.column(
          gap: 14,
          children: [
            Semantics(header: true, child: Text(kind, style: serif(28, weight: FontWeight.w600, color: k.ink, height: 1.2))),
            if (finished.total > 0) Text('${finished.right} of ${finished.total} right the first time.', style: sans(18, color: k.ink, height: 1.5)),
            Text(
              '${finished.minutes} ${finished.minutes == 1 ? 'minute' : 'minutes'}'
              '${finished.kept > 0 ? ' · ${finished.kept} ${finished.kept == 1 ? 'day' : 'days'} kept' : ''}',
              style: sans(15, color: k.muted),
            ),
            if (topItem != null && topLevel != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: k.well, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    KStone(level: top!.to, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${itemLabel(topItem)} reached ${topLevel.name}', style: sans(16, weight: FontWeight.w600, color: k.ink)),
                          const SizedBox(height: 2),
                          Text('${topLevel.stone} · ${topLevel.means}', style: sans(14, color: k.muted, height: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (message.isNotEmpty) Text(message, style: sans(15, color: k.muted, height: 1.5)),
            // Signed out, the first lesson this phone finishes: keep it in an account (ADR-0011). Above the lesson's own buttons.
            const KeepFinishCard(),
            if (cta != null) KButton(cta, onPressed: () => context.pushReplacement('/lesson')),
            KButton(session.cardId != null ? 'Back to Today' : 'Done', quiet: cta != null, onPressed: onExit),
          ],
        ),
        // Under the buttons, so a long note never pushes them off the screen.
        if (session.kind == 'learn' && first != null) _DoneNotes(itemId: first.itemId),
      ],
    );
  }
}

/// What the check found: any correction, then a small pill in one of five bands (state/feedback.dart) right above
/// Continue, which takes the band's colour. Never red: a miss says "you're still learning". A perfect whole answer is
/// celebrated with a bigger, glowing pill.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.feedback, required this.band, required this.celebrate, required this.retryLater, required this.onContinue});
  final Outcome feedback;
  final FeedbackBand band;
  final bool celebrate, retryLater;
  final VoidCallback onContinue;

  // The website's colours (heir.css .hr-fb-pill, .hr-fb-go); in light mode the pill's words use a deeper shade to stay readable.
  static const _fill = {
    // Perfect: a brighter, fuller green than "good", so a whole answer right reads as done, and never as the Gold level.
    FeedbackBand.perfect: Color(0xFF6FD69A),
    FeedbackBand.good: Color(0xFFB9E3B0),
    FeedbackBand.growing: Color(0xFFE9C48A),
    FeedbackBand.learning: Color(0xFF9FB8E8),
  };
  static const _deep = {
    FeedbackBand.perfect: Color(0xFF1E6B3E),
    FeedbackBand.good: Color(0xFF3B6E35),
    FeedbackBand.growing: Color(0xFF85581A),
    FeedbackBand.learning: Color(0xFF3E5E9E),
  };
  static const _star = '<path d="M12 3l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.4 6.8 19.2l1-5.9L3.5 9.2l5.9-.8z"/>';
  static const _check = '<path d="M5 12l5 5 9-10"/>';
  static const _heart = '<path d="M12 21s-7-4.5-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 11c0 5.5-7 10-7 10z"/>';

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = band == FeedbackBand.pass ? k.good : _fill[band]!;
    final ink = band == FeedbackBand.pass ? k.good : dark ? fill : _deep[band]!;
    final wash = band == FeedbackBand.pass ? k.goodWash : fill.withValues(alpha: dark ? 0.16 : 0.28);
    final icon = band == FeedbackBand.perfect ? _star : band == FeedbackBand.pass || band == FeedbackBand.good ? _check : _heart;
    final details = [
      if (feedback.note != null) Text(feedback.note!, style: sans(16, weight: FontWeight.w500, color: k.ink, height: 1.45)),
      ?feedback.reveal,
      if (retryLater) Text('It’ll come back once more at the end.', style: sans(14, color: k.muted)),
    ];
    Widget pill = Container(
      padding: celebrate ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10) : const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: wash,
        borderRadius: BorderRadius.circular(999),
        boxShadow: celebrate ? const [BoxShadow(color: Color(0x736FD69A), blurRadius: 28)] : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KIcon(icon, size: celebrate ? 18 : 16, color: ink, strokeWidth: 2.6),
          const SizedBox(width: 6),
          Flexible(child: Text(bandWords[band]!, textAlign: TextAlign.center, style: sans(celebrate ? 18 : 15, weight: FontWeight.w700, color: ink))),
        ],
      ),
    );
    if (celebrate && !MediaQuery.disableAnimationsOf(context)) {
      // As .hr-fb-pill[data-big]: pops up a little past full size and settles (1.6 s, once).
      pill = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeOut,
        builder: (context, t, child) => Transform.scale(scale: t < 0.4 ? 0.85 + (t / 0.4) * 0.23 : 1.08 - ((t - 0.4) / 0.6) * 0.08, child: child),
        child: pill,
      );
    }
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (details.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final (i, d) in details.indexed) ...[if (i > 0) const SizedBox(height: 12), d]],
                ),
              ),
            ),
          if (details.isNotEmpty) const SizedBox(height: 16),
          Center(child: pill),
          const SizedBox(height: 10),
          KButton('Continue', onPressed: onContinue, color: fill, ink: const Color(0xFF15181B)),
        ],
      ),
    );
  }
}

/// What was just learned: one or two notes about it (ADR-007), shown once, here at the end of its lesson.
class _DoneNotes extends ConsumerStatefulWidget {
  const _DoneNotes({required this.itemId});
  final String itemId;

  @override
  ConsumerState<_DoneNotes> createState() => _DoneNotesState();
}

class _DoneNotesState extends ConsumerState<_DoneNotes> {
  late final List<({Note note, bool verse})> _notes;

  @override
  void initState() {
    super.initState();
    final store = ref.read(storeProvider);
    final ledger = readLedger(store);
    _notes = [
      for (final n in firstNotes(allNotes, widget.itemId))
        if (!ledger.containsKey(n.id)) (note: n, verse: showVerseFirst(ledger, n.id)),
    ];
    if (_notes.isNotEmpty) markSeen(store, _notes.map((n) => n.note.id), ref.read(clockProvider)().millisecondsSinceEpoch);
  }

  @override
  Widget build(BuildContext context) {
    if (_notes.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: 'Something to think on',
      container: true,
      child: KCard.column(
        gap: 12,
        children: [
          const KLabel('Something to think on'),
          for (final n in _notes) NoteCard(note: n.note, verse: n.verse),
        ],
      ),
    );
  }
}


/// "Something to think on": one note (a quote, a definition or a passage) on its own screen between steps, about the verse
/// or answer just practised. Headed with the word a definition of it defines ("Justification"), else with its reference.
class _ThinkOn extends StatelessWidget {
  const _ThinkOn({required this.note, required this.verse, required this.itemId});
  final Note note;
  final bool verse;
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final item = getItem(itemId);
    final theme = allNotes.where((n) => n.itemId == itemId && n.kind == NoteKind.definition && (n.headword ?? '').isNotEmpty).firstOrNull?.headword;
    final about = theme ?? (item == null ? null : itemLabel(item));
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Semantics(header: true, child: KLabel('Something to think on${about == null ? '' : ' · $about'}')),
          const SizedBox(height: 12),
          NoteCard(note: note, verse: verse),
          if (item != null) ...[
            const SizedBox(height: 14),
            KCard.column(
              gap: 8,
              children: [
                KLabel(isVerse(item) ? 'Scripture' : itemLabel(item)),
                if (!isVerse(item)) Text(item.prompt, style: sans(15, weight: FontWeight.w600, color: k.ink, height: 1.4)),
                Text(item.text, style: serif(17, color: k.ink, height: 1.5)),
                if (isVerse(item)) Text(item.prompt, style: sans(13, color: k.muted)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

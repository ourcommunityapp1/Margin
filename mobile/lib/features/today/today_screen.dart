// Today (src/app/heir/page.tsx, ui/today.tsx, heir.css .hr-b4-*): one big thing at a time. The big card follows the time of
// day: "When you rise" in the morning, the next lesson or review by day, "When you lie down" from 7 pm, otherwise "Done for
// today". The rest of the day is quiet rows (not tappable): what's up next, then what follows, then "This evening", then Done.
// The plan is made once a day (engine/dayplan.dart). See docs/memory/ADR-002.

import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/household.dart' show dailyCourse;
import '../../data/photos.dart';
import '../../engine/content.dart';
import '../../engine/dayplan.dart';
import '../../engine/keep.dart';
import '../../engine/planner.dart' as planner;
import '../../engine/progress.dart';
import '../../engine/memory.dart' show recalledRecently;
import '../../engine/season.dart' show greeting, timeOfDay;
import '../../engine/social.dart' show monthsLong;
import '../../engine/types.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../../state/keep.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../window/appear_window.dart';
import '../window/glass_window.dart';
import '../window/light.dart';
import 'photo_circle.dart';
import 'today_pull.dart';
import 'today_glass.dart';
import '../../platform/haptics.dart';
import '../onboarding/keep_card.dart';
import 'today_banners.dart' show KeepWarning;
import '../../platform/analytics.dart';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String _weekday(DateTime d) => _weekdays[d.toLocal().weekday - 1];

Set<String> _ids(Course c) => courseItems(c).map((i) => i.id).toSet();

/// About half a minute a question, at least one minute.
int _recallMinutes(int n) => (n * 0.5).round().clamp(1, 1 << 30);
String _mins(num n) => '${n.round().clamp(1, 1 << 30)} min';

// Today's own colours (heir.css .hr-b4-*).
const _ink = Color(0xFFF4EFE6);
const _grey = Color(0xFFC9C1B3);
const _peach = Color(0xFFF3D8B6);
const _paleBlue = Color(0xFFC9D7F6);
const _evening = Color(0xFFA9BDE8);
const _dark = Color(0xFF15181B);

const _sun = '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5"/>';
const _moon = '<path d="M21 14A9 9 0 0 1 10 3a9 9 0 1 0 11 11Z"/>';

Photo _skyPhoto(String period) => switch (period) {
  'dawn' => dawnPhotos[4],
  'day' => dawnPhotos[6],
  'dusk' => dawnPhotos[3],
  _ => duskPhotos[2],
};

/// The sky follows the clock independently of which activity is due.
class _Sky extends StatelessWidget {
  const _Sky(this.period, this.scroll);
  final Animation<double> scroll;
  final String period;

  @override
  Widget build(BuildContext context) {
    final photo = _skyPhoto(period);
    return ColoredBox(
      color: KColors.frame,
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: double.infinity,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _SkyMotion(
                period: period,
                scroll: scroll,
                child: Image.asset(photo.file, fit: BoxFit.cover, excludeFromSemantics: true),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x9811161C), Color(0x6411161C), Color(0x7311161C), Color(0xBA11161C)],
                    stops: [0, .32, .63, 1],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keep the photograph still and move the atmosphere behind the contrast gradient.
class _SkyMotion extends StatefulWidget {
  const _SkyMotion({required this.period, required this.scroll, required this.child});
  final String period;
  final Animation<double> scroll;
  final Widget child;

  @override
  State<_SkyMotion> createState() => _SkyMotionState();
}

class _SkyMotionState extends State<_SkyMotion> with WidgetsBindingObserver {
  final _elapsed = Stopwatch();
  final _phase = ValueNotifier<double>(0);
  Timer? _timer;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled && !MediaQuery.disableAnimationsOf(context);
    _sync(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync(state);

  void _sync(AppLifecycleState? state) {
    if (!_enabled || (state != null && state != AppLifecycleState.resumed)) {
      _timer?.cancel();
      _timer = null;
      _elapsed.stop();
    } else if (_timer == null) {
      _elapsed.start();
      // Subpixel steps at idle. Drag feedback still updates every scroll frame.
      _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
        _phase.value = _elapsed.elapsedMilliseconds / 1000;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final (light, mist, pace) = switch (widget.period) {
      'dawn' => (const Color(0xffffc293), const Color(0xffffe3d3), 1.0),
      'day' => (const Color(0xffffe5ae), const Color(0xfff4f9ff), 1.15),
      'dusk' => (const Color(0xffff9a59), const Color(0xfff9bf99), .86),
      _ => (const Color(0xff97bdfc), const Color(0xffb8cdef), .52),
    };
    final night = widget.period == 'night';
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: widget.child),
        AnimatedBuilder(
          animation: _phase,
          builder: (context, _) {
            final angle = _phase.value * math.pi / 9;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(.42 + .30 * math.sin(angle), -.45),
                  radius: .64,
                  colors: [
                    light.withValues(alpha: (night ? .09 : .21) + .06 * math.sin(angle)),
                    light.withAlpha(0),
                  ],
                ),
              ),
            );
          },
        ),
        _bank(
          'shade',
          top: -.05,
          height: .37,
          speed: pace / 47,
          color: const Color(0xFF3A354E).withValues(alpha: night ? .16 : .34),
        ),
        _bank(
          'clouds',
          top: -.03,
          height: .39,
          speed: pace / 43,
          color: mist.withValues(alpha: night ? .23 : .55),
        ),
        _bank(
          'haze',
          top: .12,
          height: .26,
          speed: pace / 105,
          color: light.withValues(alpha: night ? .10 : .17),
        ),
      ],
    );
  }

  // Repeat a horizontally seamless noise texture. Its transparent upper and
  // lower edges leave the mountain silhouettes and lake stationary.
  Widget _bank(String name, {required double top, required double height, required double speed, required Color color}) {
    final near = name == 'haze';
    return LayoutBuilder(
      builder: (_, box) => Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 0,
            width: box.maxWidth * 2,
            top: box.maxHeight * top,
            height: box.maxHeight * height,
            child: AnimatedBuilder(
              animation: Listenable.merge([widget.scroll, _phase]),
              child: RepaintBoundary(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 2; i++)
                      Expanded(
                        child: Image.asset(
                          'assets/images/today-clouds.png',
                          color: color,
                          colorBlendMode: BlendMode.srcIn,
                          fit: BoxFit.fill,
                          excludeFromSemantics: true,
                        ),
                      ),
                  ],
                ),
              ),
              builder: (context, child) {
                final offset = widget.scroll.value;
                final pull = offset / 36;
                final phase =
                    (_phase.value * speed +
                        (near
                            ? .47
                            : name == 'shade'
                            ? .18
                            : .13)) %
                    1;
                return FractionalTranslation(key: ValueKey(name), translation: Offset((phase - 1) * .5, (near ? .095 : .025) * pull), child: child);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final _motion = TodayPull(this);
  static DateTime? _viewedAt;
  // The day changes at 4 am. Today redraws (and so plans the new day) when it does, with the app open, and when the app comes
  // back after the day has changed.
  Timer? _tick;
  String? _shownDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _checkDay());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkDay();
  }

  void _checkDay() {
    if (!mounted) return;
    final day = localDay(ref.read(clockProvider)());
    if (_shownDay != null && day != _shownDay) setState(() {});
  }

  @override
  void dispose() {
    _motion.dispose();
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Makes the day's plan once, the first time Today opens on a new day; adds a fix found later in the day at the end.
  void _ensurePlan() {
    final me = ref.read(meProvider);
    if (me == null) return;
    final now = ref.read(clockProvider)();
    final h = ref.read(householdProvider);
    final mine = ref.read(myProgressProvider);
    final keep = ref.read(keepProvider);
    final focus = dailyCourse(h.plan);
    final goal = h.plan?.minutes ?? planner.defaultGoal;
    final day = localDay(now);
    final started = startedCourses(mine, me.track, focus, h.plan?.removed ?? const [], h.plan?.verses ?? const []);
    final fixIds = [for (final x in keep?.tryAgain ?? const <Held>[]) x.item.id];
    final today = mine.today;
    final planned = today?.day == day && today?.cards != null;
    final cards = planned
        ? null
        : planDay(p: mine, track: me.track, started: started, focus: focus, goal: goal, now: now, fix: fixIds, verses: h.plan?.verses ?? const []);
    final lateFixes = planned
        ? planDay(
            p: mine,
            track: me.track,
            started: started,
            focus: null,
            goal: 0,
            now: now,
            fix: fixIds,
          ).where((c) => c.kind == 'fix' && !today!.cards!.any((x) => x.course == c.course && x.kind != 'lesson')).toList()
        : <DayCard>[];
    if (planned && lateFixes.isEmpty) return;
    ref.read(progressProvider.notifier).update((all) {
      final p = memberProgress(all, me.id);
      if (p.today?.day == day && p.today?.cards != null && lateFixes.isEmpty) return all;
      final next = cards != null ? withPlan(p.today, day, cards) : lateFixes.fold(p.today!, withFix);
      return {...all, me.id: p.copyWith(today: next)};
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final h = ref.watch(householdProvider);
    final mine = ref.watch(myProgressProvider);
    final keep = ref.watch(keepProvider);
    final now = ref.watch(clockProvider)();
    _shownDay = localDay(now);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensurePlan();
    });
    final k = context.k;
    if (me == null) return const KPage(children: []);

    final focus = dailyCourse(h.plan);
    final track = me.track;
    final day = localDay(now);
    final started = startedCourses(mine, track, focus, h.plan?.removed ?? const [], h.plan?.verses ?? const []);
    final today = mine.today;
    final sameDay = today?.day == day;
    final sessions = sameDay ? today!.sessions : const <DaySession>[];

    bool satisfied(DayCard c) {
      final course = courseFor(c.course);
      if (course == null) return true;
      if (c.kind == 'fix') return !(keep?.tryAgain.any((x) => _ids(course).contains(x.item.id)) ?? false);
      if (c.kind == 'review') return dueCards(mine, now, _ids(course)).isEmpty && sessions.any((s) => s.course == c.course);
      return false;
    }

    final states = sameDay ? cardStates(today, satisfied) : <CardState>[];
    final allDone = states.isNotEmpty && states.every((s) => s.done);
    final minutes = minutesToday(sameDay ? today : null);
    final focusCourse = courseFor(focus) ?? started.firstOrNull;

    // "When you rise" and "When you lie down" are on Today every day from 5 am (once something is learned): the morning
    // recall until it's done or the evening comes, and the evening one shown all day, startable from 7 pm.
    final focusIds = focusCourse == null ? <String>{} : _ids(focusCourse);
    final hour = now.toLocal().hour;
    bool doneToday(String kind) => sessions.any((x) => x.kind == kind);
    final riseItems = focusCourse != null && hour >= planner.morningFrom && hour < planner.eveningFrom && !doneToday('rise')
        ? planner.morningPicks(mine, focusIds, now)
        : const <String>[];
    final rise = riseItems.isNotEmpty ? riseItems : null;
    final nightOpen = hour >= planner.eveningFrom || hour < dayStartsAt;
    String eveningOf(DateTime d) => localDay(d);
    final nightDone = mine.night != null && eveningOf(DateTime.parse(mine.night!.at)) == eveningOf(now);
    List<String>? nightFallback() {
      final m = planner.morningPicks(mine, focusIds, now);
      return m.isNotEmpty ? m : null;
    }

    List<String>? night;
    if (focusCourse != null) {
      if (nightOpen) {
        night = nightDone ? null : planner.nightOffer(mine, focusIds, now) ?? nightFallback();
      } else if (hour >= planner.morningFrom && !doneToday('night')) {
        final preview = planner.bedtimePicks(mine, focusIds, now);
        night = preview.isNotEmpty ? preview : nightFallback();
      }
    }

    // The day's cards: what is left, then what is done.
    final todo = [
      for (final s in states)
        if (!s.done) ?_card(s, mine, keep, track, now),
    ];
    final finished = [
      for (final s in states)
        if (s.done) ?_card(s, mine, keep, track, now),
    ];

    var extraOffer = false;
    final most = [...states]..sort((a, b) => b.secs.compareTo(a.secs));
    final doneCourse = courseFor(most.firstOrNull?.card.course) ?? focusCourse;
    if (allDone) {
      final allIds = {for (final c in started) ..._ids(c)};
      final recent = recalledRecently(mine.log, now);
      extraOffer = planner.riskOrder(mine, allIds, now).any((x) => x.recall < 0.85 && !waitingForSleep(mine, x.itemId, now) && !recent.contains(x.itemId));
    }

    // Warnings: words about to leave your count, or already gone. One line, at most.
    final soon = [
      for (final x in keep?.review ?? const <Held>[])
        if (x.state is DueForReview && (x.state as DueForReview).deadline.difference(now) < const Duration(days: 4)) x,
    ];
    DateTime deadline(Held x) => (x.state as DueForReview).deadline;
    final String? warning = keep != null && keep.wordsOut > 0
        ? '${_thousands(keep.wordsOut)} words have left your count. Review to bring them back.'
        : soon.length == 1
        ? 'Review ${itemLabel(soon.first.item)} by ${_weekday(deadline(soon.first))} to keep it in your count.'
        : soon.length > 1
        ? '${soon.length} need a review by ${_weekday(deadline(soon.first))} to stay in your count.'
        : null;

    // The big card follows the time of day.
    // "When you rise" comes first whenever it isn't done yet (until the evening takes over at 7 pm): the screen is in time order.
    final riseFirst = rise != null;
    final hero = riseFirst
        ? _Hero.rise
        : todo.isNotEmpty
        ? _Hero.card
        : rise != null
        ? _Hero.rise
        : night != null && nightOpen
        ? _Hero.night
        : _Hero.done;
    final first = hero == _Hero.card ? todo.first : null;
    final later = first != null ? todo.sublist(1) : todo;
    final dawn = photoFor(dawnPhotos, day), dusk = photoFor(duskPhotos, day, 7);

    // The rows after the big card, in order: what's next, then what follows, then the evening.
    final upcoming = <_Row>[];
    for (final (i, c) in later.indexed) {
      final r = c.items.any(isVerse) ? refList(c.items) : heroRefs(c.items);
      upcoming.add(
        _Row(
          label: i == 0 ? 'Up next' : 'Then',
          left: AppearWindow(
            mini: true,
            base: c.window.base,
            lit: c.window.lit,
            dusty: c.window.dusty,
            share: c.window.share,
            size: 48,
            started: c.window.share > 0,
            label: '${c.course.title} window',
          ),
          title: c.course.title.replaceFirst("Westminster ", ""),
          detail: r,
          right: _mins(c.state.card.est),
        ),
      );
    }
    if (rise != null && hero != _Hero.rise) {
      upcoming.add(
        _Row(
          label: upcoming.isEmpty ? 'Up next' : 'Then',
          left: PhotoThumb(photo: dawn),
          title: 'When you rise',
          detail: refList(_items(rise)),
          right: _mins(_recallMinutes(rise.length)),
        ),
      );
    }
    if (night != null && hero != _Hero.night) {
      upcoming.add(
        _Row(
          label: 'This evening',
          evening: true,
          locked: !nightOpen,
          left: PhotoThumb(photo: dusk),
          title: 'When you lie down',
          detail: refList(_items(night)),
          right: nightOpen ? _mins(_recallMinutes(night.length)) : 'Opens at ${planner.eveningFrom - 12} PM',
        ),
      );
    }

    // Finished today, at the bottom: small and dim, with a tick where the minutes were.
    final doneRows = <_Row>[];
    for (final c in finished) {
      final at = sessions.where((y) => y.card == c.state.card.id).firstOrNull;
      final r = refList(at == null ? const [] : sessionItems(mine, at, c.course));
      final word = c.state.card.kind == 'fix'
          ? 'fix '
          : c.state.card.kind == 'review'
          ? 'review '
          : '';
      final w = windowFor(c.course, c.state.card.kind, track, mine, now);
      doneRows.add(
        _Row(
          left: AppearWindow(
            mini: true,
            base: w.base,
            lit: w.lit,
            dusty: w.dusty,
            share: w.share,
            size: 30,
            started: w.share > 0,
            label: '${c.course.title} window',
          ),
          title: c.course.title,
          detail: r.isEmpty ? null : '$word$r',
          right: _elapsed(c.state.secs),
        ),
      );
    }
    if (sameDay) {
      for (final x in extraSessions(today)) {
        final course = courseFor(x.course);
        if (course == null) continue;
        final r = refList(sessionItems(mine, x, course));
        if (x.kind == 'night' || x.kind == 'rise') {
          doneRows.add(
            _Row(
              left: PhotoThumb(photo: x.kind == 'night' ? dusk : dawn, small: true),
              title: x.kind == 'night' ? 'When you lie down' : 'When you rise',
              detail: r,
              right: _elapsed(x.secs),
            ),
          );
          continue;
        }
        final w = windowFor(course, 'extra', track, mine, now);
        final word = x.kind == 'fix'
            ? 'fix '
            : x.kind == 'lesson'
            ? ''
            : 'review ';
        doneRows.add(
          _Row(
            left: AppearWindow(
              mini: true,
              base: w.base,
              lit: w.lit,
              dusty: w.dusty,
              share: w.share,
              size: 30,
              started: w.share > 0,
              label: '${course.title} window',
            ),
            title: course.title,
            detail: r.isEmpty ? null : '$word$r',
            right: _elapsed(x.secs),
          ),
        );
      }
    }

    final _HeroBlock big = switch (hero) {
      _Hero.rise => _HeroBlock(
        art: FittedBox(child: PhotoCircle(photo: dawn, night: false)),
        eyebrow: 'WHEN YOU RISE',
        icon: _sun,
        title: heroRefs(_items(rise!), named: true),
        button: 'Start',
        minutes: _mins(_recallMinutes(rise.length)),
        onStart: () => context.push('/lesson?mode=rise'),
      ),
      _Hero.night => _HeroBlock(
        art: FittedBox(child: PhotoCircle(photo: dusk, night: true)),
        eyebrow: 'WHEN YOU LIE DOWN',
        icon: _moon,
        title: heroRefs(_items(night!), named: true),
        button: 'Start',
        minutes: _mins(_recallMinutes(night.length)),
        night: true,
        onStart: () => context.push('/lesson?mode=night'),
      ),
      _Hero.card => _HeroBlock(
        art: AppearWindow(
          key: ValueKey('hero-${first!.window.base}'),
          base: first.window.base,
          lit: first.window.lit,
          dusty: first.window.dusty,
          share: first.window.share,
          started: first.window.share > 0,
          size: 100,
          mini: true,
          feel: true,
          beam: const CircleMotion(),
          label: '${first.course.title} window',
        ),
        eyebrow: first.state.card.kind != 'lesson'
            ? 'REVIEW'
            : first.button == 'Lock it in'
            ? 'LOCK-IN'
            : 'NEW LESSON',
        title: first.course.title.replaceFirst("Westminster ", ""),
        line: heroRefs(first.items, reviewOf: first.state.card.kind != 'lesson' ? first.course.title : null),
        button: first.button,
        minutes: _mins(first.state.card.est),
        onStart: () => context.push(first.href),
      ),
      _Hero.done => () {
        final w = doneCourse == null ? null : partWindow(doneCourse, track, mine, now);
        return _HeroBlock(
          // The course you spent longest on today, lit only as far as you've learned.
          art: w == null
              ? null
              : AppearWindow(
                  key: ValueKey('done-${w.base}'),
                  base: w.base,
                  lit: w.lit,
                  dusty: w.dusty,
                  share: w.share,
                  started: w.share > 0,
                  size: 100,
                  mini: true,
                  feel: true,
                  beam: const CircleMotion(),
                  label: '${doneCourse!.title} window',
                ),
          // The evening recall is still to come: not "done for today" yet.
          eyebrow: states.isEmpty ? null : 'PLAN COMPLETE',
          title: states.isEmpty
              ? 'Today'
              : night != null
              ? 'Done for now'
              : 'Done for today',
          line: states.isEmpty
              ? ''
              : '$minutes minute${minutes == 1 ? '' : 's'}'
                    '${night == null
                        ? ''
                        : nightOpen
                        ? ' · one light recall tonight'
                        : ' · one light recall tonight, from ${planner.eveningFrom - 12} pm'}',
          button: extraOffer ? 'Extra practice' : null,
          onStart: extraOffer ? () => context.push('/lesson?mode=extra') : null,
        );
      }(),
    };

    // A visit to Today, at most once in 15 minutes (the analytics plan's tab visits).
    final at = DateTime.now();
    if (_viewedAt == null || at.difference(_viewedAt!) > const Duration(minutes: 15)) {
      _viewedAt = at;
      Analytics.track('today_viewed', {'cards_total': states.length, 'cards_done': states.where((c) => c.done).length});
    }

    // "Done for today": felt once, the first time Today shows it that day.
    if (hero == _Hero.done && states.isNotEmpty) {
      final store = ref.read(storeProvider);
      if (store.read('hr-done-felt') != day) {
        store.write('hr-done-felt', day);
        Analytics.track('today_completed', {'cards_total': states.length, 'minutes': minutes});
        WidgetsBinding.instance.addPostFrameCallback((_) => Haptics.doneForToday());
      }
    }

    // Signed out with 3, then 10, learned: offer to keep them in an account (ADR-0011).
    Widget? keepCard;
    if (keepCanAsk(ref)) {
      final learned = learnedCount(mine, me.track);
      final at = keepThreshold(learned, ref.read(storeProvider).read(keepAskedKey));
      if (at != null) {
        final ids = {for (final u in mine.units) u.split('#').first};
        final verses = ids.map(getItem).whereType<Item>().where(isVerse).length;
        final noun = verses == ids.length
            ? 'verses'
            : verses == 0
            ? 'answers'
            : 'verses and answers';
        keepCard = KeepTodayCard(key: ValueKey('keep-$at'), learned: learned, threshold: at, noun: noun);
      }
    }

    final period = timeOfDay(now);
    final hello = greeting(period);
    final local = now.toLocal();
    final emptyPlan = h.plan != null && (h.plan!.verses.isEmpty) && started.isEmpty;
    const shadow = [Shadow(blurRadius: 9, offset: Offset(0, 2), color: Color(0xAA12161C))];
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: _Sky(period, _motion.offset)),
        NotificationListener<ScrollNotification>(
          onNotification: still ? null : _motion.onScroll,
          child: CustomScrollView(
            scrollBehavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
            physics: still ? const ClampingScrollPhysics() : const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: KPage(
                  scroll: false,
                  top: 14,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          KIcon(period == 'night' ? _moon : _sun, color: _ink),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_weekday(local)}, ${monthsLong[local.month - 1]} ${local.day}',
                              style: sans(15, weight: FontWeight.w600, color: _ink).copyWith(shadows: shadow),
                            ),
                          ),
                          KInitial(me.initial, label: 'You: ${me.name}, settings and family', onTap: () => context.push('/you')),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                      child: Semantics(
                        header: true,
                        child: Text(
                          '$hello,\n${me.firstName}.',
                          style: serif(38, weight: FontWeight.w500, color: _ink, height: 1.1).copyWith(letterSpacing: -1, shadows: shadow),
                        ),
                      ),
                    ),
                    if (warning != null) KeepWarning(warning),
                    if (keepCard != null) keepCard,
                    // Everything taken out of the plan: nothing for Today to fill (progress in removed courses is kept).
                    _motion.move(
                      emptyPlan
                          ? KCard.column(
                              gap: 12,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Your plan is empty',
                                    textAlign: TextAlign.center,
                                    style: serif(24, weight: FontWeight.w500, color: k.ink),
                                  ),
                                ),
                                Text(
                                  'Add a course and Today will fill with its lessons and reviews. Your progress in the courses you removed is kept.',
                                  textAlign: TextAlign.center,
                                  style: sans(15, color: k.muted, height: 1.5),
                                ),
                                KButton('Add a course', onPressed: () => context.go('/courses')),
                              ],
                            )
                          : Semantics(
                              container: true,
                              label: 'Now',
                              child: TweenAnimationBuilder<double>(
                                key: ValueKey((hero, first?.state.card.id)),
                                tween: Tween(begin: 0, end: 1),
                                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                builder: (_, value, child) => Transform.translate(
                                  offset: Offset(0, 8 * (1 - value)),
                                  child: Opacity(opacity: .7 + .3 * value, child: child),
                                ),
                                child: TodayGlass(
                                  photo: big.onStart == null ? null : _skyPhoto(period).file,
                                  pull: _motion.offset,
                                  night: big.night,
                                  child: big,
                                ),
                              ),
                            ),
                    ),
                    if (!emptyPlan && (upcoming.isNotEmpty || doneRows.isNotEmpty))
                      _motion.move(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final u in upcoming) _RowView(row: u),
                            for (final d in doneRows) _RowView(row: d, done: true),
                          ],
                        ),
                        amount: .78,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static List<Item> _items(List<String> ids) => [for (final id in ids) ?getItem(id)];

  static String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
}

enum _Hero { rise, card, night, done }

/// One of the day's cards: its course, window, where it starts, its button and what it covers.
class _Card {
  const _Card({required this.state, required this.course, required this.window, required this.href, required this.button, required this.items});
  final CardState state;
  final Course course;
  final PartWindow window;
  final String href, button;
  final List<Item> items;
}

_Card? _card(CardState s, MemberProgress mine, KeepSummary? keep, Track track, DateTime now) {
  final course = courseFor(s.card.course);
  if (course == null) return null;
  final ids = _ids(course);
  final fixHeld = [
    for (final x in keep?.tryAgain ?? const <Held>[])
      if (ids.contains(x.item.id)) x.item,
  ];
  final card = Uri.encodeQueryComponent(s.card.id);
  final href = s.card.kind == 'fix' && fixHeld.isNotEmpty
      ? '/lesson?mode=keep&items=${fixHeld.map((i) => i.id).join(',')}&course=${course.id}&card=$card'
      : s.card.item != null
      ? '/lesson?mode=learn&item=${Uri.encodeQueryComponent(s.card.item!)}&course=${course.id}&card=$card'
      : '/lesson?mode=${s.card.kind == 'lesson' ? 'lesson' : 'review'}&course=${course.id}&card=$card';
  final lessonNo = (mine.courseLessons[course.id] ?? 0) + 1;
  final lockIn = s.card.kind == 'lesson' && s.card.item == null && nextLine(mine, track, course, now).text == 'Lock-in next';
  final button = s.card.kind != 'lesson'
      ? 'Start review'
      : s.card.item != null
      ? 'Learn it'
      : lockIn
      ? 'Lock it in'
      : lessonNo == 1
      ? 'Begin'
      : 'Start lesson $lessonNo';
  final items = switch (s.card.kind) {
    'lesson' => s.card.item != null ? [?getItem(s.card.item!)] : lessonItems(course, mine, track, now),
    'fix' => fixHeld,
    _ => [for (final d in dueCards(mine, now, ids)) ?getItem(d.itemId)],
  };
  return _Card(state: s, course: course, window: windowFor(course, s.card.kind, track, mine, now), href: href, button: button, items: items);
}

/// What the next lesson will teach (or lock in, or practise), as items.
List<Item> lessonItems(Course course, MemberProgress p, Track track, DateTime now) {
  final plan = planner.planNext(courseId: course.id, items: courseItems(course), track: track, p: p, now: now);
  if (plan == null) return const [];
  if (plan.kind == 'learn' || plan.kind == 'welcome') return [for (final u in plan.units) ?getItem(u.itemId)];
  if (plan.kind == 'checkpoint') return plan.group?.items ?? const [];
  return [for (final x in plan.picks) ?getItem(x.itemId)];
}

/// The questions or verses answered in a finished session: the answers logged in its time, from its course.
List<Item> sessionItems(MemberProgress p, DaySession s, Course course) {
  final end = DateTime.parse(s.at).millisecondsSinceEpoch;
  final start = end - (s.secs * 1000).round() - 120000;
  final mine = _ids(course);
  final out = <Item>[];
  for (final e in p.log) {
    final t = DateTime.parse(e.at).millisecondsSinceEpoch;
    if (t < start || t > end + 10000) continue;
    if (s.kind != 'night' && s.kind != 'rise' && !mine.contains(e.itemId)) continue;
    final i = getItem(e.itemId);
    if (i != null) out.add(i);
  }
  return out;
}

String shortLabel(Item i) => isVerse(i)
    ? i.prompt
    : getCollection(i.collection)?.unit == 'Question'
    ? 'Q${i.number}'
    : 'Part ${i.number}';

/// Only combine an unbroken run. Never imply that a skipped verse is in the session.
String? _verseSpan(List<Item> items) {
  if (items.length < 2) return null;
  final first = verseRange(items.first);
  if (first == null) return null;
  var end = first.to;
  for (final item in items.skip(1)) {
    final next = verseRange(item);
    if (next == null || next.book != first.book || next.chapter != first.chapter || next.from != end + 1) return null;
    end = next.to;
  }
  return '${first.book} ${first.chapter}:${first.from}–$end';
}

/// The references, short: "Q4, Q9", "Luke 2:11", "Q1, Q2, Q3 +2". In course order.
String refList(List<Item> items) {
  final seen = <String>{};
  final list = [
    for (final i in items)
      if (seen.add(i.id)) i,
  ];
  // A stable sort by number within a collection, as the website's (it compares only items of the same collection).
  final sorted = [...list];
  for (var a = 1; a < sorted.length; a++) {
    final x = sorted[a];
    var b = a - 1;
    while (b >= 0 && sorted[b].collection == x.collection && sorted[b].number > x.number) {
      sorted[b + 1] = sorted[b];
      b--;
    }
    sorted[b + 1] = x;
  }
  final span = _verseSpan(sorted);
  if (span != null) return span;
  final shown = sorted.take(3).map(shortLabel).join(', ');
  return sorted.length > 3 ? '$shown +${sorted.length - 3}' : shown;
}

/// What the big card is about, in words: "Questions 1–4", "Questions 1, 2 and 4", "Luke 2:11". Several verses on a review
/// shorten to "Christmas review". With no course title above (the morning and evening recalls), it says whose questions.
String heroRefs(List<Item> items, {String? reviewOf, bool named = false}) {
  final seen = <String>{};
  final list = [
    for (final i in items)
      if (seen.add(i.id)) i,
  ];
  if (list.isEmpty) return '';
  final verses = list.where(isVerse).toList();
  final numbered = list.where((i) => !isVerse(i)).toList();
  final out = <String>[];
  if (verses.isNotEmpty) {
    out.add(
      verses.length > 1 && reviewOf != null
          ? '$reviewOf review'
          : _verseSpan(verses) ?? verses.take(3).map((v) => v.prompt).join(', ') + (verses.length > 3 ? ' +${verses.length - 3}' : ''),
    );
  }
  if (numbered.isNotEmpty) {
    final collection = getCollection(numbered.first.collection);
    final unit = collection?.unit == 'Question' ? 'Question' : 'Part';
    final nums = numbered.map((i) => i.number).toSet().toList()..sort();
    final parts = <String>[];
    for (var i = 0; i < nums.length;) {
      var j = i;
      while (j + 1 < nums.length && nums[j + 1] == nums[j] + 1) {
        j++;
      }
      if (j - i >= 2) {
        parts.add('${nums[i]}–${nums[j]}');
      } else {
        for (var k = i; k <= j; k++) {
          parts.add('${nums[k]}');
        }
      }
      i = j + 1;
    }
    final joined = parts.length > 1 ? '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}' : parts.first;
    final word = '$unit${nums.length > 1 ? 's' : ''}';
    out.add(named ? '${collection?.title.replaceFirst('Westminster ', '') ?? ''} ${word.toLowerCase()} $joined'.trim() : '$word $joined');
  }
  return out.join(' · ');
}

class _HeroBlock extends StatelessWidget {
  const _HeroBlock({
    required this.art,
    this.eyebrow,
    this.icon,
    required this.title,
    this.line = '',
    required this.button,
    this.minutes,
    this.night = false,
    this.onStart,
  });
  final Widget? art;
  final String title, line;
  final String? eyebrow, icon, button, minutes;
  final bool night;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final accent = night ? _paleBlue : _peach;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Row(
            children: [
              if (icon != null) ...[KIcon(icon!, size: 16, color: accent), const SizedBox(width: 5)],
              Flexible(
                child: Text(
                  eyebrow!,
                  style: sans(11, weight: FontWeight.w700, color: accent).copyWith(letterSpacing: 1.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            style: serif(title.length > 22 ? 23 : 28, weight: FontWeight.w500, color: _ink, height: 1.12),
          ),
        ),
        if (line.isNotEmpty) ...[const SizedBox(height: 6), Text(line, style: sans(14, color: _grey, height: 1.35))],
      ],
    );
    final picture = art == null ? null : SizedBox.square(dimension: 106, child: Center(child: art));
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 15, 21, 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              if (picture == null) return words;
              if (box.maxWidth < MediaQuery.textScalerOf(context).scale(155) + 116) {
                return Column(children: [picture, const SizedBox(height: 8), words]);
              }
              return Row(
                children: [
                  Expanded(child: words),
                  const SizedBox(width: 10),
                  picture,
                ],
              );
            },
          ),
          if (button != null && onStart != null) ...[
            const SizedBox(height: 12),
            Semantics(
              button: true,
              label: minutes == null ? button : '$button, $minutes',
              excludeSemantics: true,
              onTap: onStart,
              child: Material(
                color: accent,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onStart,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 54),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: button),
                                if (minutes != null)
                                  TextSpan(
                                    text: ' · $minutes',
                                    style: sans(15, weight: FontWeight.w500, color: _dark.withValues(alpha: 0.76)),
                                  ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: sans(16, weight: FontWeight.w700, color: _dark),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const KIcon('<path d="M4 12h16m-7-7 7 7-7 7"/>', color: _dark),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row {
  const _Row({this.label, this.detail, this.evening = false, this.locked = false, required this.left, required this.title, this.right});
  final String? label, detail;
  final bool evening, locked;
  final Widget left;
  final String title;
  final String? right;
}

String? _elapsed(num seconds) => seconds <= 0
    ? null
    : seconds < 60
    ? '<1 min'
    : '${(seconds / 60).round()} min';

/// The next and completed activities share a quieter surface. Only the
/// primary card starts a session.
class _RowView extends StatelessWidget {
  const _RowView({required this.row, this.done = false});
  final _Row row;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final muted = row.locked || done;
    final contrast = MediaQuery.highContrastOf(context);
    final diameter = muted ? 50.0 : 62.0;
    final caption = [if (row.detail?.isNotEmpty == true) row.detail!, ?row.right].join(' · ');
    const radius = BorderRadius.all(Radius.circular(25));
    final content = Container(
      constraints: BoxConstraints(minHeight: muted ? 103 : 113),
      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 15),
      decoration: BoxDecoration(
        borderRadius: radius,
        color: contrast ? const Color(0xff1b232d) : Color(muted ? 0x82151B29 : 0x9C151C2A),
        border: Border.all(color: Color(muted ? 0x36FFFFFF : 0x54FFFFFF)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Center(
              child: SizedBox.square(
                dimension: diameter,
                child: FittedBox(child: row.left),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        done ? 'DONE' : (row.label ?? '').toUpperCase(),
                        style: sans(
                          10.5,
                          weight: FontWeight.w700,
                          color: done
                              ? _grey
                              : row.evening
                              ? _evening
                              : _peach,
                        ).copyWith(letterSpacing: 1.26),
                      ),
                    ),
                    if (done)
                      Semantics(
                        label: 'Done',
                        child: const KIcon('<path d="M5 12l5 5 9-10"/>', size: 17, color: _ink),
                      )
                    else if (row.locked)
                      Semantics(
                        label: 'Locked',
                        child: const KIcon(
                          '<rect x="5" y="10" width="14" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3M12 14v3"/>',
                          size: 16,
                          color: _ink,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  row.title,
                  style: serif(20, weight: FontWeight.w500, color: _ink, height: 1.16),
                ),
                if (caption.isNotEmpty) ...[const SizedBox(height: 5), Text(caption, style: sans(13, color: const Color(0xffe1dcd6), height: 1.35))],
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: radius,
        child: contrast
            ? content
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: muted ? 5 : 9, sigmaY: muted ? 5 : 9),
                child: content,
              ),
      ),
    );
  }
}

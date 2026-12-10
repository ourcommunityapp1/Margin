// Asking a signed-out person to keep what they learned (ADR-0011, docs/app/PLAN-2026-12-06-onboarding.md §2 and §6).
// Two moments only, each shown until answered:
// - the finish screen of the first lesson this phone finishes ([KeepFinishCard]): email straight in, then the code;
// - Today, once 3 and once 10 verses or answers are learned ([KeepTodayCard]).
// "Not now" (or the X) is remembered in [keepAskedKey], so there is never a third showing.

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../engine/content.dart';
import '../../engine/lesson.dart' show unitsFor;
import '../../engine/progress.dart';
import '../../engine/types.dart';
import '../../platform/analytics.dart';
import '../../state/auth.dart';
import '../../state/household.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// What the person said last: "lesson" (Not now on the finish screen), "3" or "10" (closed on Today at that many).
const keepAskedKey = 'hr-keep-asked';

/// Set the first time the finish-screen card appears, so it appears on one finish screen only.
const keepShownKey = 'hr-keep-shown';

/// Signed out, accounts on, and an adult is the active member: the only time either card can show.
bool keepCanAsk(WidgetRef ref) {
  final me = ref.watch(meProvider);
  return ref.watch(accountsProvider) && ref.watch(emailProvider).value == null && me != null && me.track == Track.adult;
}

/// The verses and answers fully learned by this person.
int learnedCount(MemberProgress p, Track track) {
  final units = p.units.toSet();
  final ids = {for (final u in p.units) u.split('#').first};
  return ids.where((id) {
    final item = getItem(id);
    return item != null && unitsFor(item, track).every((u) => units.contains(u.key));
  }).length;
}

/// The Today threshold to ask at now (3 or 10), or null.
int? keepThreshold(int learned, String? asked) {
  if (learned >= 10 && asked != '10') return 10;
  if (learned >= 3 && asked != '3' && asked != '10') return 3;
  return null;
}

/// The 13+ and privacy line, as on the sign-in screen.
class KeepFinePrint extends StatefulWidget {
  const KeepFinePrint({super.key});

  @override
  State<KeepFinePrint> createState() => _KeepFinePrintState();
}

class _KeepFinePrintState extends State<KeepFinePrint> {
  late final TapGestureRecognizer _tap = TapGestureRecognizer()..onTap = () => launchUrl(Uri.parse('https://katekize.com/privacy'), mode: LaunchMode.externalApplication);

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = sans(13, color: context.k.muted, height: 1.5);
    return Text.rich(TextSpan(style: style, children: [
      const TextSpan(text: 'By signing in you confirm you’re 13 or older. '),
      TextSpan(text: 'How Katekize uses it', recognizer: _tap, style: style.copyWith(decoration: TextDecoration.underline)),
      const TextSpan(text: '.'),
    ]));
  }
}

/// "Keep what you learned" on the first finish screen: an email field and "Email me a code", or "Not now". It decides once,
/// when the finish screen opens, whether it belongs there (the first lesson this phone finishes, signed out, an adult), and
/// shows nothing otherwise.
class KeepFinishCard extends ConsumerStatefulWidget {
  const KeepFinishCard({super.key});

  @override
  ConsumerState<KeepFinishCard> createState() => _KeepFinishCardState();
}

class _KeepFinishCardState extends ConsumerState<KeepFinishCard> {
  final _email = TextEditingController();
  bool _busy = false, _show = false;
  String _error = '';

  static final _looksLikeEmail = RegExp(r'.+@.+\..+');

  @override
  void initState() {
    super.initState();
    final me = ref.read(meProvider);
    final store = ref.read(storeProvider);
    _show = ref.read(accountsProvider) &&
        ref.read(authProvider).email == null &&
        me != null &&
        me.track == Track.adult &&
        (store.read(keepAskedKey) ?? '').isEmpty &&
        (store.read(keepShownKey) ?? '').isEmpty &&
        // The first day of learning on this phone: people who learned here before this version never see it.
        ref.read(myProgressProvider).days.length <= 1;
    if (_show) {
      store.write(keepShownKey, '1');
      Analytics.track('account_prompt_shown', {'where': 'lesson_finish'});
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (_busy || !_looksLikeEmail.hasMatch(email)) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await ref.read(authProvider).sendCode(email, from: 'lesson_finish');
      if (!mounted) return;
      context.push('/signin?email=${Uri.encodeQueryComponent(email)}&step=code&next=${Uri.encodeQueryComponent('/ready')}&from=lesson_finish');
    } catch (_) {
      if (mounted) setState(() => _error = 'We couldn’t send a code. Check the address and try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _notNow() {
    ref.read(storeProvider).write(keepAskedKey, 'lesson');
    Analytics.track('account_prompt_dismissed', {'where': 'lesson_finish'});
    setState(() => _show = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final k = context.k;
    return Semantics(
      container: true,
      label: 'Keep what you learned',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: k.well, borderRadius: BorderRadius.circular(16)),
        child: ListenableBuilder(
          listenable: _email,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Keep what you learned', style: sans(17, weight: FontWeight.w700, color: k.ink)),
              const SizedBox(height: 4),
              Text('Save your progress to an account so it’s kept if you change phones. Free, no password.', style: sans(14, color: k.muted, height: 1.45)),
              const SizedBox(height: 12),
              KTextField(
                controller: _email,
                label: 'Your email',
                hint: 'Your email',
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
              ),
              const SizedBox(height: 10),
              KButton('Email me a code', busy: _busy, busyLabel: 'Sending…', onPressed: _looksLikeEmail.hasMatch(_email.text.trim()) ? _send : null),
              KButton('Not now', quiet: true, onPressed: _notNow),
              if (_error.isNotEmpty) Text(_error, style: sans(14, color: k.miss)),
              const SizedBox(height: 4),
              const KeepFinePrint(),
            ],
          ),
        ),
      ),
    );
  }
}

/// On Today, at 3 and at 10 learned: "(n) verses live only on this phone", with "Save my progress".
class KeepTodayCard extends ConsumerStatefulWidget {
  const KeepTodayCard({super.key, required this.learned, required this.threshold, required this.noun});
  final int learned, threshold;

  /// "verses", "answers" or "verses and answers".
  final String noun;

  @override
  ConsumerState<KeepTodayCard> createState() => _KeepTodayCardState();
}

class _KeepTodayCardState extends ConsumerState<KeepTodayCard> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    Analytics.track('account_prompt_shown', {'where': 'today_card'});
  }

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    final k = context.k;
    return Semantics(
      container: true,
      label: '${widget.learned} ${widget.noun} live only on this phone',
      child: KCard.column(
        gap: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text('${widget.learned} ${widget.noun} live only on this phone', style: sans(17, weight: FontWeight.w700, color: k.ink, height: 1.3))),
              Semantics(
                button: true,
                label: 'Close',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    ref.read(storeProvider).write(keepAskedKey, '${widget.threshold}');
                    Analytics.track('account_prompt_dismissed', {'where': 'today_card'});
                    setState(() => _closed = true);
                  },
                  child: Padding(padding: const EdgeInsets.all(6), child: KIcon('<path d="M6 6l12 12M18 6L6 18"/>', size: 18, color: k.muted, strokeWidth: 2.2)),
                ),
              ),
            ],
          ),
          Text('Save them to an account so a new phone, or a lost one, doesn’t cost you what you’ve learned.', style: sans(14, color: k.muted, height: 1.45)),
          KButton('Save my progress', onPressed: () => context.push('/signin?next=/ready&from=today_card')),
        ],
      ),
    );
  }
}

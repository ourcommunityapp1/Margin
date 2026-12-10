// Opening a friend's invite (src/app/heir/ui/invite.tsx). Signed out (ADR-0011 §8): who invited you and their course, then
// first name, last name and email, and "Join". That sends the code; after sign-in "You're set" makes the profile, and back
// here the invite is accepted by itself and setup continues. Signed in: see who invited you and choose to accept.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/household.dart';
import '../../data/social.dart';
import '../../engine/content.dart' show courseFor;
import '../../engine/types.dart';
import '../../platform/analytics.dart';
import '../../state/auth.dart';
import '../../state/clock.dart';
import '../../state/household.dart';
import '../onboarding/keep_card.dart' show KeepFinePrint;
import '../onboarding/ready_screen.dart' show pendingLastKey;
import '../../state/social.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// The invite a person joined from signed out, accepted by itself once they're signed in with a profile.
const pendingInviteKey = 'hr-pending-invite';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.code});
  final String code;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  InvitePeek? _peek;
  String? _done;
  bool _busy = false, _asked = false;
  String _error = '';

  Future<void> _ask() async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    try {
      final p = await api.peekFriendInvite(widget.code);
      if (mounted) setState(() => _peek = p);
    } catch (_) {
      if (mounted) setState(() => _peek = const InvitePeek('invalid'));
    }
  }

  Future<void> _accept() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final name = await ref.read(socialApiProvider)!.acceptFriendInvite(widget.code);
      Analytics.track('invite_accepted', {'kind': 'friend'});
      if (mounted) setState(() => _done = name);
    } catch (e) {
      if (mounted) setState(() => _error = e is SocialFailure ? e.message : 'Something went wrong. Try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Joined from this invite while signed out: accept it now, then carry on setting up (or to Community).
  Future<void> _acceptJoined() async {
    ref.read(storeProvider).write(pendingInviteKey, '');
    try {
      await ref.read(socialApiProvider)!.acceptFriendInvite(widget.code);
      Analytics.track('invite_accepted', {'kind': 'friend'});
    } catch (_) {
      // Used or expired meanwhile: nothing to accept. Setup goes on.
    }
    if (mounted) context.go(ref.read(householdProvider).plan == null ? '/start' : '/friends');
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    if (ref.watch(emailProvider).value == null && ref.watch(accountsProvider)) return _SignedOutInvite(code: widget.code);
    final profile = ref.watch(myProfileProvider);
    final has = profile.value != null;
    if (has && !_asked && widget.code.isNotEmpty) {
      _asked = true;
      final joined = ref.read(storeProvider).read(pendingInviteKey) == widget.code;
      Future.microtask(joined ? _acceptJoined : _ask);
    }
    Widget heading(String t) => Text(t, style: serif(28, weight: FontWeight.w600, color: k.ink, height: 1.18));
    Widget muted(String t) => Text(t, style: sans(16, color: k.muted, height: 1.5));
    final peek = _peek;
    final List<Widget> body;
    if (widget.code.isEmpty) {
      body = [heading('This invite link is incomplete.'), muted('Ask for a new one.')];
    } else if (profile.isLoading && !profile.hasValue) {
      body = [heading('One moment…')];
    } else if (!has) {
      body = [
        heading('Someone invited you to Katekize.'),
        muted('Make a profile first so your friend can find you. It takes a minute. Friends see your name and progress, never your answers.'),
        KButton('Make my profile', onPressed: () => context.push('/profile?next=${Uri.encodeComponent('/invite?code=${widget.code}')}')),
      ];
    } else if (_done != null) {
      body = [
        heading('You and $_done are friends.'),
        muted('You can see each other’s streaks and words in memory, and you’re on each other’s community board.'),
        KButton('See my friends', onPressed: () => context.go('/friends')),
      ];
    } else if (peek == null) {
      body = [heading('One moment…')];
    } else if (peek.status == 'ok') {
      body = [
        heading('${peek.name} invited you to be friends on Katekize.'),
        muted('Friends see each other’s streaks, words in memory, stones and courses. Never answers.'),
        if (_error.isNotEmpty) Text(_error, style: sans(15, color: k.miss)),
        KButton('Be friends with ${peek.name}', busy: _busy, busyLabel: 'Adding…', onPressed: _accept),
        KButton('Not now', quiet: true, onPressed: () => context.go('/today')),
      ];
    } else if (peek.status == 'friends') {
      body = [heading('You and ${peek.name} are already friends.'), KButton('See my friends', onPressed: () => context.go('/friends'))];
    } else if (peek.status == 'own') {
      body = [heading('This is your own invite.'), muted('Send it to someone who isn’t on Katekize yet.'), KButton('Back to Friends', onPressed: () => context.go('/friends'))];
    } else if (peek.status == 'used') {
      body = [heading('This invite was already used or has expired.'), muted('Ask your friend to send a new one.')];
    } else {
      body = [heading('That invite didn’t work.'), muted('Ask your friend to send a new one.')];
    }
    return KPage(bare: true, children: [const SizedBox(height: 24), KCard.column(gap: 16, children: body)]);
  }
}

/// A friend's invite opened signed out: who invited you, then join with your name and email.
class _SignedOutInvite extends ConsumerStatefulWidget {
  const _SignedOutInvite({required this.code});
  final String code;

  @override
  ConsumerState<_SignedOutInvite> createState() => _SignedOutInviteState();
}

class _SignedOutInviteState extends ConsumerState<_SignedOutInvite> {
  final _first = TextEditingController(), _last = TextEditingController(), _email = TextEditingController();
  PublicInvite? _peek;
  bool _busy = false;
  String _error = '';
  static final _looksLikeEmail = RegExp(r'.+@.+\..+');

  @override
  void initState() {
    super.initState();
    final adult = ref.read(householdProvider).members.where((m) => m.track == Track.adult).firstOrNull;
    if (adult != null) _first.text = adult.name.trim().split(RegExp(r'\s+')).first;
    _last.text = ref.read(storeProvider).read(pendingLastKey) ?? '';
    Future.microtask(_load);
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    PublicInvite p;
    try {
      final api = ref.read(socialApiProvider);
      p = widget.code.isEmpty || api == null ? const PublicInvite('invalid') : await api.peekInvitePublic(widget.code);
    } catch (_) {
      p = const PublicInvite('invalid');
    }
    if (!mounted) return;
    setState(() => _peek = p);
    if (p.status == 'ok') Analytics.track('account_prompt_shown', {'where': 'invite'});
  }

  bool get _ready => _first.text.trim().isNotEmpty && _last.text.trim().isNotEmpty && _looksLikeEmail.hasMatch(_email.text.trim()) && !_busy;

  Future<void> _join() async {
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      // As setup does: the first person on the phone, named, before anything else.
      if (ref.read(householdProvider).members.isEmpty) {
        final now = ref.read(clockProvider)();
        ref.read(householdProvider.notifier).update((h) => addMember(h, _first.text.trim(), Track.adult, newId(), now));
      }
      final store = ref.read(storeProvider);
      store.write(pendingLastKey, _last.text.trim());
      store.write(pendingInviteKey, widget.code);
      await ref.read(authProvider).sendCode(email, from: 'invite');
      if (!mounted) return;
      final next = '/invite?code=${widget.code}';
      context.go('/signin?email=${Uri.encodeQueryComponent(email)}&step=code&next=${Uri.encodeQueryComponent(next)}&from=invite');
    } catch (_) {
      if (mounted) setState(() => _error = 'We couldn’t send a code. Check the address and try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(String label, TextEditingController c, {List<String>? hints, TextInputType? keyboard, TextCapitalization cap = TextCapitalization.words}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KLabel(label),
          const SizedBox(height: 6),
          KTextField(controller: c, label: label, autofillHints: hints, keyboardType: keyboard, textCapitalization: cap, maxLength: label == 'Your email' ? null : 40, onChanged: (_) => setState(() {})),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final peek = _peek;
    Widget heading(String t) => Text(t, style: serif(28, weight: FontWeight.w600, color: k.ink, height: 1.18));
    Widget muted(String t) => Text(t, style: sans(16, color: k.muted, height: 1.5));
    final List<Widget> body;
    if (peek == null) {
      body = [heading('One moment…')];
    } else if (peek.status != 'ok') {
      body = [
        heading('This invite has expired.'),
        muted('You can still start on your own, and add friends later.'),
        KButton('Get started', onPressed: () => context.go('/start')),
      ];
    } else {
      final who = (peek.firstName ?? '').isEmpty ? 'A friend' : peek.firstName!;
      final course = courseFor(peek.courseId)?.title;
      body = [
        heading('$who invited you'),
        muted(course == null ? 'Memorize Scripture and the catechism together on Katekize.' : '$who is learning $course on Katekize.'),
        _field('First name', _first, hints: const [AutofillHints.givenName]),
        _field('Last name', _last, hints: const [AutofillHints.familyName]),
        _field('Your email', _email, hints: const [AutofillHints.email], keyboard: TextInputType.emailAddress, cap: TextCapitalization.none),
        if (_error.isNotEmpty) Text(_error, style: sans(15, color: k.miss)),
        KButton('Join $who', busy: _busy, busyLabel: 'Sending…', onPressed: _ready ? _join : null),
        KButton('I have an account', quiet: true, onPressed: () => context.push('/signin?next=${Uri.encodeQueryComponent('/invite?code=${widget.code}')}&from=invite')),
        const KeepFinePrint(),
      ];
    }
    return KPage(bare: true, children: [const SizedBox(height: 24), KCard.column(gap: 14, children: body)]);
  }
}

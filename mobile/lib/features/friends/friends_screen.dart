// Community (Dec 3 redesign, src/app/heir/ui/social.tsx FriendsScreen): the leaderboard first, right on the tab. A friend
// request shows only when one is waiting, as one line you answer in place. Under the board: your friends, requests (when
// there are any) and an invite. The + opens "Add a friend" (search and invite in one sheet). The database decides what
// each person may see; this only shows what it returns.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/social.dart';
import '../../platform/analytics.dart';
import '../../state/auth.dart';
import '../../state/social.dart';
import '../../ui/screen_parts.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'add_friend_sheet.dart';
import 'avatar.dart';
import 'board_rows.dart' show boardGold;
import 'community_screen.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  bool _promptTracked = false;
  List<FriendRow>? _friends;
  List<RequestRow> _incoming = const [], _outgoing = const [];
  String _error = '';
  bool _loadedFor = false, _answering = false;
  int _boardKey = 0;

  Future<void> _load() async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    try {
      final f = await api.listFriends();
      if (mounted) {
        setState(() {
          _friends = f;
          _error = '';
        });
        Analytics.setPeople({'friends_count': f.length});
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t load your friends. Check your connection.');
    }
    try {
      final r = await api.listRequests();
      if (mounted) {
        setState(() {
          _incoming = r.incoming;
          _outgoing = r.outgoing;
        });
      }
    } catch (_) {
      /* requests are a convenience here; their own page says if they fail */
    }
  }

  /// After a change that may add someone to the board: friends, requests, and the board again.
  Future<void> _refresh() async {
    await _load();
    if (mounted) setState(() => _boardKey++);
  }

  Future<void> _answer(RequestRow r, bool yes) async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    setState(() => _answering = true);
    try {
      await api.answerRequest(r.id, yes);
      Analytics.track('friend_request_answered', {'accepted': yes});
      await (yes ? _refresh() : _load());
    } catch (e) {
      if (mounted) setState(() => _error = e is SocialFailure ? e.message : 'Something went wrong. Try again.');
    }
    if (mounted) setState(() => _answering = false);
  }

  Future<void> _add() async {
    await showAddFriend(context);
    if (mounted) await _refresh();
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    // Signed out (ADR-0011): one card that asks to sign in, nothing else.
    if (ref.watch(emailProvider).value == null) {
      if (!_promptTracked) {
        _promptTracked = true;
        Analytics.track('account_prompt_shown', {'where': 'friends_tab'});
      }
      return KPage(
        children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: KTitle('Community')),
          KCard.column(
            gap: 14,
            children: [
              Text(
                'Find friends and keep your progress on every phone',
                style: serif(22, weight: FontWeight.w600, color: k.ink, height: 1.25),
              ),
              Text(
                'Sign in to see friends’ streaks and words in memory, and to keep what you’ve learned if you change phones.',
                style: sans(15, color: k.muted, height: 1.5),
              ),
              KButton('Sign in', onPressed: () => context.push('/signin?next=/friends&from=friends_tab')),
            ],
          ),
        ],
      );
    }
    final profile = ref.watch(myProfileProvider);
    final has = profile.value != null;
    if (has && !_loadedFor) {
      _loadedFor = true;
      Future.microtask(_load);
    }
    if (!has) _loadedFor = false;
    final requests = _incoming.length + _outgoing.length;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff233e48), Color(0xff17282e), Color(0xff0e1b1e)],
        ),
      ),
      child: KPage(
        top: 10,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Expanded(child: KTitle('Community')),
                if (has)
                  Semantics(
                    button: true,
                    label: 'Add a friend',
                    excludeSemantics: true,
                    child: Material(
                      color: const Color(0xfff7d19b),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _add,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(child: KIcon('<path d="M12 5v14M5 12h14"/>', size: 22, color: const Color(0xff192225), strokeWidth: 2.4)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (profile.isLoading && !profile.hasValue)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('Loading…', style: sans(16, color: k.muted)),
            )
          else if (profile.hasError)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('Couldn’t load. Check your connection.', style: sans(16, color: k.miss)),
            )
          else if (!has)
            KCard.column(
              gap: 14,
              children: [
                Text('Memorize with friends. Make a profile to find people and be found.', style: serif(24, color: k.ink, height: 1.2)),
                Text(
                  'Friends see your streak, words in memory, stones and courses. Never your answers. Children are never shown.',
                  style: sans(15, color: k.muted, height: 1.5),
                ),
                KButton('Make my profile', onPressed: () => context.push('/profile')),
              ],
            )
          else ...[
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(_error, style: sans(15, color: k.miss)),
              ),
            if (_incoming.isNotEmpty) _RequestLine(r: _incoming.first, busy: _answering, onAnswer: (yes) => _answer(_incoming.first, yes)),
            CommunityBoard(refresh: _boardKey, onAddFriend: _add),
            KCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
              child: Column(
                children: [
                  _LinkRow(
                    first: true,
                    label: 'Your friends',
                    value: _friends == null ? '' : '${_friends!.length}',
                    semantics: 'Your friends${_friends == null ? '' : ', ${_friends!.length}'}',
                    onTap: () => _open('/friends/list'),
                  ),
                  if (requests > 0)
                    _LinkRow(
                      label: 'Requests',
                      value: '$requests',
                      dot: _incoming.isNotEmpty,
                      semantics: 'Friend requests${_incoming.isNotEmpty ? ', ${_incoming.length} waiting' : ''}',
                      onTap: () => _open('/friends/requests'),
                    ),
                  _LinkRow(label: 'Invite someone to Katekize', onTap: _add),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A waiting friend request as one line: who, then Not now and Accept.
class _RequestLine extends StatelessWidget {
  const _RequestLine({required this.r, required this.busy, required this.onAnswer});
  final RequestRow r;
  final bool busy;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Semantics(
      container: true,
      label: 'Friend request from ${r.name}',
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: k.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: boardGold.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Monogram(r.name),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: r.name,
                      style: sans(15, weight: FontWeight.w700, color: k.ink),
                    ),
                    const TextSpan(text: ' wants to be friends'),
                  ],
                ),
                style: sans(15, color: k.ink, height: 1.3),
              ),
            ),
            TextButton(
              onPressed: busy ? null : () => onAnswer(false),
              child: Text(
                'Not now',
                style: sans(14, weight: FontWeight.w600, color: k.muted),
              ),
            ),
            SmallButton('Accept', onPressed: busy ? null : () => onAnswer(true)),
          ],
        ),
      ),
    );
  }
}

/// One row under the board: a label, an optional count, and a chevron.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap, this.value = '', this.first = false, this.dot = false, this.semantics});
  final String label, value;
  final VoidCallback onTap;
  final bool first, dot;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Semantics(
      button: true,
      label: semantics ?? label,
      excludeSemantics: true,
      child: KRow(
        first: first,
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: const BoxDecoration(color: boardGold, shape: BoxShape.circle),
              ),
            if (value.isNotEmpty)
              Text(
                value,
                style: sans(16, weight: FontWeight.w600, color: k.muted),
              ),
            const SizedBox(width: 6),
            KIcon('<path d="M9 6l6 6-6 6"/>', size: 16, color: k.muted, strokeWidth: 2.2),
          ],
        ),
        child: Text(
          label,
          style: sans(16, weight: FontWeight.w600, color: k.ink),
        ),
      ),
    );
  }
}

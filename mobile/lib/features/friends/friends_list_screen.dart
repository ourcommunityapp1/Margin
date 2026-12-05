// Your friends (Dec 3 Community redesign): the list that used to open under the Friends box, now its own page from the
// "Your friends" row. Each friend's streak and words in memory; tap one for their page.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/social.dart';
import '../../engine/util.dart' show localDay;
import '../../state/clock.dart';
import '../../state/social.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'add_friend_sheet.dart';
import 'avatar.dart';
import 'board_rows.dart' show fmtWords;

class FriendsListScreen extends ConsumerStatefulWidget {
  const FriendsListScreen({super.key});

  @override
  ConsumerState<FriendsListScreen> createState() => _FriendsListScreenState();
}

class _FriendsListScreenState extends ConsumerState<FriendsListScreen> {
  List<FriendRow>? _friends;
  String _error = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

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
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t load your friends. Check your connection.');
    }
  }

  Future<void> _add() async {
    await showAddFriend(context);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final today = localDay(ref.watch(clockProvider)());
    final friends = _friends;
    return KPage(
      bare: true,
      children: [
        Padding(padding: const EdgeInsets.only(top: 8), child: Align(alignment: Alignment.centerLeft, child: KBack(onPressed: () => context.canPop() ? context.pop() : context.go('/friends')))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Semantics(header: true, child: Text('Your friends', style: serif(32, weight: FontWeight.w500, color: k.ink)))),
        if (_error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(_error, style: sans(15, color: k.miss))),
        if (friends == null && _error.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('Loading…', style: sans(16, color: k.muted)))
        else if (friends != null && friends.isEmpty)
          KCard.column(gap: 14, children: [
            Text('No friends yet.', style: serif(22, color: k.ink)),
            Text('Find someone on Katekize, or send an invite to someone who isn’t here yet.', style: sans(15, color: k.muted, height: 1.5)),
            KButton('Add a friend', onPressed: _add),
          ])
        else if (friends != null)
          Semantics(
            label: 'Your friends',
            child: KCard.column(
              gap: 4,
              children: [
                Row(
                  children: [
                    Expanded(child: KLabel(friendsCount(friends.length))),
                    Text('words in memory', style: sans(12, color: k.muted)),
                  ],
                ),
                for (final (i, f) in friends.indexed)
                  KRow(
                    first: i == 0,
                    onTap: () => context.push('/u/${Uri.encodeComponent(f.username)}'),
                    trailing: Text(fmtWords(f.wordsInMemory), style: sans(16, weight: FontWeight.w700, color: k.ink)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          KAvatar(f.name, size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.name, style: sans(16, weight: FontWeight.w700, color: k.ink)),
                                Text(streakLine(f.streak, f.lastDay, today), style: sans(13, color: k.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

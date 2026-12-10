// "Add a friend" (Dec 3 Community redesign): search and invite in one sheet, because both answer "I want someone here".
// Opened from the + on Community, from "Invite someone", and from an empty board or friends list. The database decides
// who can be found; this only shows what it returns.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/social.dart';
import '../../platform/share.dart';
import '../../state/social.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'avatar.dart';
import '../../platform/analytics.dart';

/// Opens the sheet. Completes when it closes, so the caller can reload friends and the board.
Future<void> showAddFriend(BuildContext context) {
  final k = context.k;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true, // above the tab bar
    backgroundColor: k.card,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const AddFriendSheet(),
  );
}

class AddFriendSheet extends ConsumerStatefulWidget {
  const AddFriendSheet({super.key});

  @override
  ConsumerState<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends ConsumerState<AddFriendSheet> {
  final _q = TextEditingController();
  Timer? _timer;
  List<Person>? _results;
  String _error = '', _link = '', _inviteNote = '';
  bool _busy = false, _inviteBusy = false;

  @override
  void dispose() {
    _timer?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _search(String text) {
    _timer?.cancel();
    final term = text.trim();
    if (term.length < 2) {
      setState(() => _results = null);
      return;
    }
    _timer = Timer(const Duration(milliseconds: 350), () async {
      try {
        final r = await ref.read(socialApiProvider)!.search(term);
        if (mounted) {
          setState(() {
            _results = r;
            _error = '';
          });
        }
      } catch (e) {
        if (mounted) setState(() => _error = e is SocialFailure ? e.message : 'Couldn’t search. Check your connection.');
      }
    });
  }

  Future<void> _act(Person p) async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      Relation next;
      if (p.relation == Relation.incoming) {
        final r = await api.listRequests();
        final req = r.incoming.where((x) => x.username == p.username).firstOrNull;
        if (req != null) await api.answerRequest(req.id, true);
        if (req != null) Analytics.track('friend_request_answered', {'accepted': true});
        next = Relation.friend;
      } else {
        next = (await api.sendRequest(p.username)) == 'friends' ? Relation.friend : Relation.requested;
        Analytics.track('friend_request_sent', {'from': 'search'});
      }
      if (mounted) setState(() => _results = _results?.map((x) => x.username == p.username ? x.withRelation(next) : x).toList());
    } catch (e) {
      if (mounted) setState(() => _error = e is SocialFailure ? e.message : 'Something went wrong. Try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _invite() async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    setState(() {
      _inviteBusy = true;
      _inviteNote = '';
    });
    try {
      final url = _link.isNotEmpty ? _link : '$siteOrigin/heir/invite?code=${await api.createFriendInvite()}';
      final note = await shareOrCopy(ref, title: 'Memorize with me on Katekize', text: 'Memorize with me on Katekize:', url: url);
      Analytics.track('invite_shared', {'kind': 'friend'});
      if (mounted) {
        setState(() {
          _link = url;
          _inviteNote = note ?? '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _inviteNote = e is SocialFailure && e.message.isNotEmpty ? e.message : 'Couldn’t make an invite. Try again.');
    }
    if (mounted) setState(() => _inviteBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final results = _results;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.6),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: k.edge, borderRadius: BorderRadius.circular(3)))),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text('Add a friend', style: serif(26, weight: FontWeight.w500, color: k.ink)))),
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Done', style: sans(16, weight: FontWeight.w600, color: k.muted))),
                ],
              ),
              const SizedBox(height: 12),
              KTextField(controller: _q, hint: 'Search by name or username', label: 'Search by name or username', onChanged: _search),
              if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10, left: 4), child: Text(_error, style: sans(15, color: k.miss))),
              if (results != null)
                Semantics(
                  label: 'Search results',
                  child: results.isEmpty
                      ? Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 4), child: Text('No one found. They may not have turned on “Let people find me”.', style: sans(16, color: k.muted, height: 1.4)))
                      : Column(
                          children: [
                            for (final (i, p) in results.indexed)
                              KRow(
                                first: i == 0,
                                onTap: () => context.push('/u/${Uri.encodeComponent(p.username)}'),
                                trailing: _RelationButton(p, _busy, () => _act(p)),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Row(
                                    children: [
                                      KAvatar(p.name),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.name, style: sans(16, weight: FontWeight.w700, color: k.ink)),
                                            Text('@${p.username}${place(p.city, p.region).isEmpty ? '' : ' · ${place(p.city, p.region)}'}', style: sans(13, color: k.muted)),
                                            Text('${friendsCount(p.friendsCount)}${p.mutual > 0 ? ' · ${p.mutual} in common' : ''}', style: sans(13, color: k.muted)),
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
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: k.well, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Not on Katekize yet?', style: sans(16, weight: FontWeight.w700, color: k.ink)),
                    const SizedBox(height: 6),
                    Text('Send a link that works once, for a week. When they make a profile and accept, you’re friends.', style: sans(15, color: k.muted, height: 1.45)),
                    const SizedBox(height: 14),
                    KButton(_link.isNotEmpty ? 'Send it again' : 'Send an invite', busy: _inviteBusy, busyLabel: 'Making your link…', onPressed: _invite),
                    if (_inviteNote.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_inviteNote, style: sans(15, color: k.muted))),
                    if (_link.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: SelectableText(_link, style: sans(13, color: k.muted))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RelationButton extends StatelessWidget {
  const _RelationButton(this.p, this.busy, this.onTap);
  final Person p;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (p.relation == Relation.friend) return const KTag('Friends');
    if (p.relation == Relation.requested) return const KTag('Sent');
    if (p.relation == Relation.me) return const KTag('You');
    return SmallButton(p.relation == Relation.incoming ? 'Accept' : 'Add', onPressed: busy ? null : onTap);
  }
}

/// A small filled button that sits at the end of a row (Add, Accept).
class SmallButton extends StatelessWidget {
  const SmallButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Material(
      color: k.button,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Center(widthFactor: 1, child: Text(label, style: sans(14, weight: FontWeight.w700, color: k.buttonInk))),
          ),
        ),
      ),
    );
  }
}

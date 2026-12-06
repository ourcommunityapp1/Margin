// The community leaderboard (src/app/heir/ui/community.tsx): you, your friends and their friends, by words in memory, this
// month or all time. It sits on the Community tab itself (Dec 3 redesign), so there is no second screen to open. Your move
// since you last looked is shown as it happens. The database decides who is on the board and in what order. Children's
// progress is never on it.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/board.dart';
import '../../state/board.dart';
import '../../state/social.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'board_rows.dart';

const _rowH = 58.0, _gapH = 22.0;

/// The board in one card: This month / All time, the rows, and how it's counted. With only you on it, it says so and
/// offers [onAddFriend].
class CommunityBoard extends ConsumerStatefulWidget {
  const CommunityBoard({super.key, required this.onAddFriend});
  final VoidCallback onAddFriend;

  @override
  ConsumerState<CommunityBoard> createState() => _CommunityBoardState();
}

class _CommunityBoardState extends ConsumerState<CommunityBoard> {
  Period _period = Period.all;
  Board? _board;
  BoardStatus? _status;
  String _error = '';
  bool _animate = true;
  int _mark = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(_period));
  }

  Future<void> _load(Period p) async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    final mark = ++_mark;
    setState(() => _error = '');
    try {
      final b = await api.getBoard(p);
      final s = p == Period.all ? await api.getBoardStatus() : null;
      if (!mounted || mark != _mark) return;
      setState(() {
        _board = b;
        _status = s;
      });
      await api.markBoardSeen(p);
      ref.read(boardProvider.notifier).seen();
    } catch (_) {
      if (mounted && mark == _mark) setState(() => _error = 'Couldn’t load the board. Check your connection.');
    }
  }

  void _pick(Period p) {
    if (p == _period) return;
    setState(() {
      _animate = false;
      _period = p;
      _board = null;
    });
    _load(p);
  }

  void _explain() {
    final k = context.k;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // above the tab bar
      backgroundColor: k.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('How it’s counted', style: serif(22, color: k.ink)),
              const SizedBox(height: 12),
              Text('A word counts once you’ve typed or said its verse or answer from memory, with no hints, on a later day than you first learned it.', style: sans(16, color: k.ink, height: 1.5)),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'All time:', style: sans(16, weight: FontWeight.w700, color: k.ink)),
                  const TextSpan(text: ' every word that counts now. '),
                  TextSpan(text: 'This month:', style: sans(16, weight: FontWeight.w700, color: k.ink)),
                  const TextSpan(text: ' the words added since the 1st.'),
                ]),
                style: sans(16, color: k.ink, height: 1.5),
              ),
              const SizedBox(height: 10),
              Text('Your community is you, your friends, and their friends. The arrow shows how many places you’ve moved since you last looked. Children’s progress is never on the board.', style: sans(14, color: k.muted, height: 1.5)),
              const SizedBox(height: 16),
              KButton('Got it', onPressed: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final board = _board;
    final note = _status == null ? '' : _status!.topTenNote;
    final alone = board != null && board.total <= 1;
    final me = board?.rows.where((r) => r.isMe).firstOrNull;
    return Semantics(
      container: true,
      label: 'Leaderboard',
      explicitChildNodes: true,
      child: KCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KSegmented<Period>(options: const {Period.month: 'This month', Period.all: 'All time'}, value: _period, onChanged: _pick),
            const SizedBox(height: 12),
            if (_error.isNotEmpty)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: Text(_error, style: sans(15, color: k.miss)))
            else if (board == null)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: Text('Loading…', style: sans(16, color: k.muted)))
            else if (alone) ...[
              BoardRowView(
                me ?? const BoardRow(place: 1, idx: 1, username: 'me', relation: 'me', words: 0, name: 'You', isMe: true),
                note: 'Just you so far',
                height: 58,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Memorize alongside friends.', style: serif(22, color: k.ink, height: 1.25)),
                    const SizedBox(height: 8),
                    Text('Friends see your streak, words in memory, stones and courses. Never your answers. Their friends join your board too.', style: sans(15, color: k.muted, height: 1.5)),
                    const SizedBox(height: 16),
                    KButton('Add a friend', onPressed: widget.onAddFriend),
                  ],
                ),
              ),
            ] else
              _Rows(key: ValueKey(board.period), rows: board.rows, animate: _animate, note: note, onOpen: (u) => context.push('/u/${Uri.encodeComponent(u)}')),
            if (board != null && !alone)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${_period == Period.all ? 'Words in memory' : 'Words added to memory this month'} · ${board.total} ${board.total == 1 ? 'person' : 'people'} · ', style: sans(13, color: k.muted)),
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: _explain,
                        child: Text('How it’s counted', style: sans(13, color: k.muted).copyWith(decoration: TextDecoration.underline)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Rows extends StatefulWidget {
  const _Rows({super.key, required this.rows, required this.animate, required this.note, required this.onOpen});
  final List<BoardRow> rows;
  final bool animate;
  final String note;
  final ValueChanged<String> onOpen;

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  late bool _end = !widget.animate;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_end) return;
    // With "reduce motion" on there is no move: the board opens in its place.
    if (MediaQuery.disableAnimationsOf(context)) {
      _end = true;
    } else {
      _timer ??= Timer(const Duration(milliseconds: 700), () {
        if (mounted) setState(() => _end = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final rows = widget.rows;
    final (:start, :end) = slots(rows);
    final gaps = gapsAfter(rows);
    int gapsBefore(int slot) => gaps.where((g) => g < slot).length;
    double y(BoardRow r) => _end ? end[r.username]! * _rowH + gapsBefore(end[r.username]!) * _gapH : start[r.username]! * _rowH;
    final height = rows.length * _rowH + gaps.length * _gapH;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Community leaderboard',
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            for (final r in rows)
              AnimatedPositioned(
                key: ValueKey(r.username),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 1100),
                curve: const Cubic(0.22, 0.9, 0.24, 1),
                left: 0,
                right: 0,
                top: y(r),
                height: _rowH - 4,
                child: BoardRowView(
                  r,
                  note: widget.note,
                  lifted: !_end && r.isMe && start[r.username] != end[r.username],
                  onTap: r.relation == 'friend' || r.relation == 'fof' ? () => widget.onOpen(r.username) : null,
                ),
              ),
            if (_end)
              for (final g in gaps)
                Positioned(
                  left: 0,
                  right: 0,
                  top: (g + 1) * _rowH + gaps.where((x) => x < g).length * _gapH,
                  height: _gapH,
                  child: ExcludeSemantics(child: Center(child: Text('···', style: sans(13, color: k.muted, spacing: 4)))),
                ),
          ],
        ),
      ),
    );
  }
}

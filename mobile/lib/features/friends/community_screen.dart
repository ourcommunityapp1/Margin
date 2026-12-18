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
import 'avatar.dart';
import '../../data/social.dart';
import '../../engine/content.dart' show getCourse;
import '../../engine/util.dart' show localDay;
import '../../engine/levels.dart' show daysKept;
import '../../state/household.dart';
import '../../state/clock.dart';
import '../window/light.dart' show windowBase;

part 'standing_details.dart';

const _gapH = 22.0;

/// The board in one card: This month / All time, the rows, and how it's counted. With only you on it, it says so and
/// offers [onAddFriend].
class CommunityBoard extends ConsumerStatefulWidget {
  const CommunityBoard({super.key, this.refresh = 0, required this.onAddFriend});
  final VoidCallback onAddFriend;
  final int refresh;

  @override
  ConsumerState<CommunityBoard> createState() => _CommunityBoardState();
}

class _CommunityBoardState extends ConsumerState<CommunityBoard> {
  Period _period = Period.all;
  Board? _board;

  String _error = '';
  int _replay = 0;
  bool _busy = false;
  @override
  void didUpdateWidget(CommunityBoard old) {
    super.didUpdateWidget(old);
    if (old.refresh != widget.refresh) _load(_period);
  }

  int _mark = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) _load(_period);
    });
  }

  Future<void> _load(Period p) async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    final mark = ++_mark;
    setState(() {
      _error = '';
      _busy = true;
    });
    try {
      final b = await api.getBoard(p);

      if (!mounted || mark != _mark) return;
      setState(() {
        _board = b;
        _busy = false;
      });
      await api.markBoardSeen(p);
      if (!mounted || mark != _mark) return;
      ref.read(boardProvider.notifier).seen();
    } catch (_) {
      if (mounted && mark == _mark && _busy) {
        setState(() {
          _busy = false;
          _board = null;
          _error = 'Couldn’t load the board. Check your connection.';
        });
      }
    }
  }

  void _pick(Period p) {
    if (p == _period) return;
    setState(() {
      _period = p;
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('How it’s counted', style: serif(22, color: k.ink)),
              const SizedBox(height: 12),
              Text(
                'A word counts once you’ve typed or said its verse or answer from memory, with no hints, on a later day than you first learned it.',
                style: sans(16, color: k.ink, height: 1.5),
              ),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'All time:',
                      style: sans(16, weight: FontWeight.w700, color: k.ink),
                    ),
                    const TextSpan(text: ' every word that counts now. '),
                    TextSpan(
                      text: 'This month:',
                      style: sans(16, weight: FontWeight.w700, color: k.ink),
                    ),
                    const TextSpan(text: ' the words added since the 1st.'),
                  ],
                ),
                style: sans(16, color: k.ink, height: 1.5),
              ),
              const SizedBox(height: 10),
              Text(
                'Your community is you, your friends, and their friends. Equal word counts share a place. The arrow shows how many places you’ve moved since you last looked. Children’s progress is never on the board.',
                style: sans(14, color: k.muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              KButton('Got it', onPressed: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BoardRow row) async {
    final board = _board!;
    final replay = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xff1a2d32),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => _Details(row, board),
    );
    if (!mounted) return;
    if (replay == true) {
      setState(() => _replay++);
    }
    if (replay == false) {
      await context.push('/u/${Uri.encodeComponent(row.username)}');
      if (mounted) _load(_period);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _board;
    final alone = b != null && b.total <= 1;
    final me = b?.rows.where((r) => r.isMe).firstOrNull;
    final tied = me != null && b!.rows.any((r) => !r.isMe && r.place == me.place);
    final note = me == null
        ? ''
        : movement(me) != 0
        ? 'since last visit'
        : tied
        ? 'Tied for ${ordinal(me.place)} place'
        : '${ordinal(me.place)} of ${b!.total}';
    final reduce = MediaQuery.disableAnimationsOf(context);
    final period = b?.period ?? _period;
    return Semantics(
      container: true,
      label: 'Leaderboard',
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Switch(_period, _pick),
          if (_busy) const LinearProgressIndicator(minHeight: 2, color: Color(0xffa3dfc7)),
          if (_error.isNotEmpty) TextButton(onPressed: () => _load(_period), child: Text('$_error Tap to retry.')),
          if (b != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      period == Period.all ? 'Words in memory' : 'Words added this month',
                      style: serif(21, color: const Color(0xfffbf5e9), spacing: -.7),
                    ),
                  ),
                  TextButton(
                    onPressed: _explain,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${b.total} ${b.total == 1 ? 'person' : 'people'}', style: sans(13, color: context.k.muted)),
                        const SizedBox(width: 5),
                        Icon(Icons.info_outline_rounded, size: 16, color: context.k.muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0x0effffff),
                border: Border.all(color: const Color(0x22ffffff)),
                borderRadius: BorderRadius.circular(24),
              ),
              child: alone
                  ? BoardRowView(
                      me ?? const BoardRow(place: 1, idx: 1, username: 'me', relation: 'me', words: 0, name: 'You', isMe: true),
                      note: 'Just you so far',
                    )
                  : _Rows(key: ValueKey(_replay), rows: b.rows, animate: !reduce, note: note, onOpen: _open),
            ),
            if (alone) ...[
              const SizedBox(height: 16),
              KCard.column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/photos/dawn/dawn-2.webp', height: 105, fit: BoxFit.cover),
                  ),
                  Text('Learn alongside a friend', style: serif(22, color: context.k.ink)),
                  Text('Share your progress as you memorize Scripture together. Your answers stay private.', style: sans(15, color: context.k.muted)),
                  KButton('Add a friend', onPressed: widget.onAddFriend),
                ],
              ),
            ],
            TextButton(
              onPressed: _explain,
              child: Text('How words are counted', style: sans(13, color: context.k.muted)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.value, this.pick);
  final Period value;
  final ValueChanged<Period> pick;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragEnd: (event) {
      if ((event.primaryVelocity ?? 0).abs() > 100) pick(event.primaryVelocity! > 0 ? Period.all : Period.month);
    },
    onHorizontalDragUpdate: (event) {
      final w = context.size!.width;
      if (event.localPosition.dx < w * .42) pick(Period.month);
      if (event.localPosition.dx > w * .58) pick(Period.all);
    },
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0x900c1c22), borderRadius: BorderRadius.circular(15)),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: value == Period.all ? Alignment.centerRight : Alignment.centerLeft,
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 365),
              curve: Curves.easeOutBack,
              child: FractionallySizedBox(
                widthFactor: .5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xff465c62), Color(0xff374c52)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final p in [Period.month, Period.all])
                Expanded(
                  child: Semantics(
                    selected: p == value,
                    button: true,
                    child: InkWell(
                      onTap: () => pick(p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          p == Period.all ? 'All time' : 'This month',
                          textAlign: TextAlign.center,
                          style: sans(14, color: p == value ? Colors.white : context.k.muted, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Rows extends StatefulWidget {
  const _Rows({super.key, required this.rows, required this.animate, required this.note, required this.onOpen});
  final List<BoardRow> rows;
  final bool animate;
  final String note;
  final ValueChanged<BoardRow> onOpen;

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  late bool _end = !widget.animate;
  Timer? _timer;
  Set<String> _added = {};
  @override
  void didUpdateWidget(_Rows old) {
    super.didUpdateWidget(old);
    if (identical(widget.rows, old.rows)) return;
    _timer?.cancel();
    _end = true;
    final previous = old.rows.map((r) => r.username).toSet();
    _added = widget.rows.map((r) => r.username).where((u) => !previous.contains(u)).toSet();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_end) return;
    // With "reduce motion" on there is no move: the board opens in its place.
    if (MediaQuery.disableAnimationsOf(context)) {
      _end = true;
    } else {
      _timer ??= Timer(const Duration(milliseconds: 610), () {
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
    final rowHeight = 59.0 + (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 100) * 2.8;
    final (:start, :end) = slots(rows);
    final gaps = gapsAfter(rows);
    int gapsBefore(int slot) => gaps.where((g) => g < slot).length;
    double y(BoardRow r) => _end ? end[r.username]! * rowHeight + gapsBefore(end[r.username]!) * _gapH : start[r.username]! * rowHeight;
    final height = rows.length * rowHeight + gaps.length * _gapH;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Community leaderboard',
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            for (final r in [...rows.where((e) => !e.isMe), ...rows.where((e) => e.isMe)])
              AnimatedPositioned(
                key: ValueKey(r.username),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 760),
                curve: const Cubic(0.22, 0.9, 0.24, 1),
                left: 0,
                right: 0,
                top: y(r),
                height: rowHeight - 4,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: !reduce && _added.contains(r.username) ? 0.0 : 1.0, end: 1.0),
                  duration: reduce ? Duration.zero : const Duration(milliseconds: 430),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, child) => Opacity(
                    opacity: v,
                    child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
                  ),
                  child: BoardRowView(
                    r,
                    note: widget.note,
                    place: _end ? r.place : r.prevPlace,
                    glow: _end && r.isMe && movement(r) > 0,
                    lifted: !_end && r.isMe && start[r.username] != end[r.username],
                    onTap: () => widget.onOpen(r),
                  ),
                ),
              ),
            if (_end)
              for (final g in gaps)
                Positioned(
                  left: 0,
                  right: 0,
                  top: (g + 1) * rowHeight + gaps.where((x) => x < g).length * _gapH,
                  height: _gapH,
                  child: ExcludeSemantics(
                    child: Center(
                      child: Text('···', style: sans(13, color: k.muted, spacing: 4)),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

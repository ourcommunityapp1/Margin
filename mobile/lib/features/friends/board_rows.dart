// One row of the community board (ui/community.tsx RowBody): place, avatar, name with the line under it, words in memory.
// You are picked out in gold. Shared by the full board and the Progress preview.

import 'package:material_ui/material_ui.dart';

import '../../data/board.dart';
import '../../ui/theme.dart';
import 'avatar.dart';

const boardGold = Color(0xFFE8B867);

const _meSub = Color(0xFFE8CFA0);

String fmtWords(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class BoardRowView extends StatelessWidget {
  const BoardRowView(this.r, {super.key, this.note, this.height = 54, this.onTap, this.lifted = false, this.glow = false, this.place});
  final BoardRow r;

  /// The line under "You" (for example "3rd of 12").
  final String? note;
  final double height;
  final VoidCallback? onTap;

  /// A row that is moving: lifted with a shadow.
  final bool lifted, glow;
  final int? place;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final sub = r.isMe ? (note ?? '') : rowSub(r);
    final move = r.isMe ? movement(r) : 0;
    final body = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        gradient: r.isMe ? const LinearGradient(colors: [Color(0xff543f29), Color(0xff382e21)]) : null,
        borderRadius: BorderRadius.circular(16),
        border: r.isMe ? Border.all(color: boardGold.withValues(alpha: .65)) : null,
        boxShadow: lifted ? const [BoxShadow(color: Color(0x73000000), blurRadius: 16, offset: Offset(0, 6))] : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 25,
            child: Text(
              '${place ?? r.place}',
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              textAlign: TextAlign.right,
              style: sans(r.place > 999 ? 10 : 14, weight: FontWeight.w600, color: r.isMe ? boardGold : k.muted),
            ),
          ),
          const SizedBox(width: 10),
          Monogram(r.isMe ? 'You' : r.name, mine: r.isMe),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.isMe ? 'You' : r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(16, weight: FontWeight.w600, color: r.isMe ? _meSub : k.ink, height: 1.25),
                ),
                if (sub.isNotEmpty || move != 0)
                  Text.rich(
                    TextSpan(
                      children: [
                        if (move != 0)
                          TextSpan(
                            text: '${move > 0 ? '↑' : '↓'} ${move.abs()} ${move.abs() == 1 ? 'place' : 'places'}',
                            style: sans(12.5, weight: FontWeight.w700, color: move > 0 ? const Color(0xffacf0cf) : _meSub),
                          ),
                        if (move != 0 && sub.isNotEmpty) const TextSpan(text: ' '),
                        if (sub.isNotEmpty) TextSpan(text: sub),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sans(12.5, color: r.isMe ? _meSub : k.muted, height: 1.25),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 360),
            transitionBuilder: (child, a) => ClipRect(
              child: FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, .7), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                  child: child,
                ),
              ),
            ),
            child: Text(
              fmtWords(r.words),
              key: ValueKey(r.words),
              style: sans(16, weight: FontWeight.w600, color: r.isMe ? _meSub : k.ink),
            ),
          ),
        ],
      ),
    );
    final tile = glow && !MediaQuery.disableAnimationsOf(context)
        ? TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1400),
            child: body,
            builder: (context, t, child) {
              final x = ((t - .37) / .63).clamp(0.0, 1.0) * 4 - 2;
              return DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment(x - .7, -.2),
                    end: Alignment(x + .7, .2),
                    colors: const [Colors.transparent, Color(0x30fff1bd), Colors.transparent],
                  ),
                ),
                child: child,
              );
            },
          )
        : body;
    return Semantics(
      container: true,
      label:
          '${r.place}. ${r.isMe ? 'You' : r.name}, ${fmtWords(r.words)} words${move == 0 ? '' : ', ${move > 0 ? 'up' : 'down'} ${move.abs()} places'}',
      excludeSemantics: true,
      button: onTap != null,
      child: onTap == null ? tile : InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: tile),
    );
  }
}

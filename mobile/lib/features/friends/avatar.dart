// A round initial in a colour picked from the name (ui/social.tsx Avatar), so each person looks the same every time.

import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

const _colors = [
  Color(0xFF9AD1D4),
  Color(0xFFFFD6A5),
  Color(0xFFC3B1E1),
  Color(0xFFB5E48C),
  Color(0xFFFFADAD),
  Color(0xFFA0C4FF),
  Color(0xFFCAFFBF),
  Color(0xFFFDFFB6),
  Color(0xFFFFC6FF),
];

class KAvatar extends StatelessWidget {
  const KAvatar(this.name, {super.key, this.size = 40});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final sum = name.runes.fold<int>(0, (n, c) => n + c);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: _colors[sum % _colors.length], shape: BoxShape.circle),
        child: Text(
          name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase(),
          style: sans(size * 0.4, weight: FontWeight.w700, color: const Color(0xFF11161C), height: 1),
        ),
      ),
    );
  }
}

/// The board keeps the same name-derived colour as the friends list.
class Monogram extends StatelessWidget {
  const Monogram(this.name, {super.key, this.mine = false, this.size = 36});
  final String name;
  final bool mine;
  final double size;
  @override
  Widget build(BuildContext context) {
    final seed = name.runes.fold<int>(0, (a, b) => a + b);
    final tint = _colors[seed % _colors.length];
    final ink = mine ? const Color(0xff382819) : tint;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: mine ? const Color(0xffffe4ad) : tint.withValues(alpha: .38)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: mine
                ? const [Color(0xffffe6b3), Color(0xffeeb568)]
                : [Color.lerp(const Color(0xff19262d), tint, .22)!, Color.lerp(const Color(0xff13232e), tint, .08)!],
          ),
        ),
        child: CustomPaint(
          painter: _Ring(ink.withValues(alpha: .5), seed % 12 * .52),
          child: Center(
            child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: serif(size * .48, color: ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.color, this.angle);
  final Color color;
  final double angle;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: size.width * .423);
    final pen = Paint()
      ..color = color
      ..strokeWidth = size.width * .016
      ..style = PaintingStyle.stroke;
    for (final a in [angle, angle + 3.14159]) {
      canvas.drawArc(rect, a, 1.48, false, pen);
      canvas.drawCircle(center + Offset.fromDirection(a + 1.72, rect.width / 2), size.width * .024, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.color != color || old.angle != angle;
}

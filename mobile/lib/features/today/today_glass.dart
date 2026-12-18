import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// One optical surface under the primary action. The label, artwork and
/// button paint normally on top, outside the shader.
class TodayGlass extends StatefulWidget {
  const TodayGlass({super.key, required this.photo, required this.pull, required this.night, required this.child});
  final String? photo;
  final Animation<double> pull;
  final bool night;
  final Widget child;

  @override
  State<TodayGlass> createState() => _TodayGlassState();
}

class _TodayGlassState extends State<TodayGlass> with SingleTickerProviderStateMixin {
  late final _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 145), reverseDuration: const Duration(milliseconds: 310));
  final _touch = ValueNotifier(Offset.zero);
  late final _listener = ImageStreamListener(_receive);
  ImageStream? _stream;
  ImageInfo? _frame;
  ui.FragmentShader? _shader;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(TodayGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) _resolve();
  }

  void _resolve() {
    final asset = widget.photo;
    // A low-pass copy keeps fine details like the sailboat mast out of the text.
    final stream = asset == null || MediaQuery.highContrastOf(context)
        ? null
        : ResizeImage(AssetImage(asset), width: 80).resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream?.key) return;
    _stream?.removeListener(_listener);
    _frame?.dispose();
    _frame = null;
    _stream = stream;
    stream?.addListener(_listener);
    if (stream != null && !_requested) {
      _requested = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/today_glass.frag');
      if (mounted) setState(() => _shader = program.fragmentShader());
    } catch (error) {
      // Keep the original solid background on renderers without runtime effects.
      debugPrint('Today glass unavailable: $error');
    }
  }

  void _receive(ImageInfo frame, bool synchronous) {
    _frame?.dispose();
    _frame = frame;
    if (!synchronous) setState(() {});
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _frame?.dispose();
    _shader?.dispose();
    _touch.dispose();
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    final frame = _frame;
    if (shader == null || frame == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x26FFFFFF)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.night ? const [Color(0xFF2B344E), Color(0xFF192235)] : const [Color(0xFF29353E), Color(0xFF1A252E)],
          ),
        ),
        child: widget.child,
      );
    }
    final still = MediaQuery.disableAnimationsOf(context);
    final size = MediaQuery.sizeOf(context);
    final height = 410.0 + MediaQuery.paddingOf(context).top;
    final position = Scrollable.maybeOf(context)?.position;
    shader.setImageSampler(0, frame.image, filterQuality: ui.FilterQuality.low);
    return Listener(
      onPointerDown: still
          ? null
          : (e) {
              _touch.value = e.localPosition;
              _press.forward();
            },
      onPointerMove: still ? null : (e) => _touch.value = e.localPosition,
      onPointerCancel: (_) => _press.reverse(),
      onPointerUp: (_) => _press.reverse(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x42030913), blurRadius: 22, offset: Offset(0, 9), spreadRadius: -4)],
        ),
        child: CustomPaint(
          painter: _Lens(
            shader,
            Size(size.width, height.clamp(0.0, size.height)),
            () => (context.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
            widget.pull,
            _press,
            _touch,
            still,
            position,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _Lens extends CustomPainter {
  _Lens(this.shader, this.sky, this.origin, this.pull, this.press, this.touch, this.still, ScrollPosition? position)
    : super(repaint: Listenable.merge([pull, press, touch, position]));

  final ui.FragmentShader shader;
  final Size sky;
  final Offset Function() origin;
  final Animation<double> pull, press;
  final ValueNotifier<Offset> touch;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final point = origin();
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, point.dx)
      ..setFloat(3, point.dy)
      ..setFloat(4, sky.width)
      ..setFloat(5, sky.height)
      ..setFloat(6, touch.value.dx)
      ..setFloat(7, touch.value.dy)
      ..setFloat(8, still ? 0 : press.value)
      ..setFloat(9, still ? 0 : pull.value / 12);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(30)), Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_Lens oldDelegate) => true;
}

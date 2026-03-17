import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'chain_reaction_logic.dart';

class ChainReactionScreen extends StatefulWidget {
  const ChainReactionScreen({super.key});

  @override
  State<ChainReactionScreen> createState() => _ChainReactionScreenState();
}

class _ChainReactionScreenState extends State<ChainReactionScreen> {
  static const Duration _frame = Duration(milliseconds: 16);

  final FocusNode _focusNode = FocusNode();
  late final ChainReactionLogic _logic;
  Timer? _timer;
  DateTime _lastFrameAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _logic = ChainReactionLogic(level: 14);
    _startLoop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _startLoop() {
    _timer?.cancel();
    _lastFrameAt = DateTime.now();
    _timer = Timer.periodic(_frame, (_) {
      if (!mounted) return;
      final DateTime now = DateTime.now();
      final double dt = now.difference(_lastFrameAt).inMicroseconds / 1000000;
      _lastFrameAt = now;
      setState(() {
        _logic.tick(dt);
      });
    });
  }

  void _restart() {
    setState(() {
      _logic.restart();
    });
  }

  void _togglePause() {
    setState(() {
      _logic.togglePause();
    });
  }

  void _boost() {
    setState(() {
      _logic.activateBoost();
    });
  }

  void _impulseToward(Offset localPosition, Size size) {
    final Rect field = _fieldRect(size);
    final double tx = ((localPosition.dx - field.left) / field.width).clamp(
      0,
      1,
    );
    final double ty = ((localPosition.dy - field.top) / field.height).clamp(
      0,
      1,
    );
    double dx = tx - _logic.sparkX;
    double dy = ty - _logic.sparkY;
    final double length = sqrt((dx * dx) + (dy * dy));
    if (length < 0.0001) return;
    dx /= length;
    dy /= length;
    setState(() {
      _logic.applyImpulse(dx * 0.34, dy * 0.34);
    });
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      setState(() => _logic.applyDirectionalInput(ChainDirection.up));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      setState(() => _logic.applyDirectionalInput(ChainDirection.right));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      setState(() => _logic.applyDirectionalInput(ChainDirection.down));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      setState(() => _logic.applyDirectionalInput(ChainDirection.left));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      _togglePause();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _restart();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final double charge = (_logic.energy / 100).clamp(0, 1);
    final double multiplier =
        (1 + (_logic.safeHits * 0.12) - (_logic.hazardHits * 0.07))
            .clamp(1, 4)
            .toDouble();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0417),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0630), Color(0xFF0B0316), Color(0xFF080212)],
          ),
        ),
        child: SafeArea(
          child: Focus(
            autofocus: true,
            focusNode: _focusNode,
            onKeyEvent: (_, KeyEvent event) => _onKey(event),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildTopBar(charge),
                  const SizedBox(height: 12),
                  Expanded(child: _buildArena()),
                  const SizedBox(height: 12),
                  _buildBottomBar(multiplier),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(double charge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x33000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x44E953FF)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _circleIconButton(
                icon: _logic.isPaused ? Icons.play_arrow : Icons.pause,
                onTap: _togglePause,
              ),
              const Spacer(),
              const Text(
                'LEVEL 14',
                style: TextStyle(
                  color: Color(0xFFE748FF),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              _circleIconButton(icon: Icons.refresh, onTap: _restart),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'CHARGE',
                style: TextStyle(
                  color: Color(0xFF9EA8D0),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                '${_logic.energy.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Color(0xFFAAB5DF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              minHeight: 9,
              value: charge,
              backgroundColor: const Color(0xFF222D47),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFD653FF),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArena() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x44F15CFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x442F013E),
            blurRadius: 28,
            spreadRadius: 4,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = constraints.biggest;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) {
                final double dx = details.delta.dx / size.width * 2.3;
                final double dy = details.delta.dy / size.height * 2.3;
                setState(() {
                  _logic.applyImpulse(dx, dy);
                });
              },
              onTapUp: (details) => _impulseToward(details.localPosition, size),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: _ChainReactionPainter(logic: _logic)),
                  if (_logic.isPaused || _logic.isGameOver || _logic.isWon)
                    _buildStateOverlay(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomBar(double multiplier) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0x22000000),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x35A14DF6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFFD635FF), size: 24),
                const SizedBox(width: 6),
                Text(
                  'x${multiplier.toStringAsFixed(1)}',
                  style: const TextStyle(
                    color: Color(0xFFE5D6FF),
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(width: 18),
                const Icon(
                  Icons.timer_outlined,
                  color: Color(0xFFD635FF),
                  size: 24,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatTime(_logic.timeRemaining),
                  style: const TextStyle(
                    color: Color(0xFFE5D6FF),
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: _boost,
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6E0F8E), Color(0xFF2B073B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: const Color(0xFFCB52FF), width: 1.4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66C92CFF),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.rocket_launch,
              color: Color(0xFFE06AFF),
              size: 34,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStateOverlay() {
    String title = 'Paused';
    String subtitle = 'Press Space to resume';
    Color color = const Color(0xFFD563FF);

    if (_logic.isGameOver) {
      title = 'Signal Lost';
      subtitle = 'Tap Restart or press R';
      color = const Color(0xFFFF4F96);
    } else if (_logic.isWon) {
      title = 'Exit Reached';
      subtitle = 'You survived the chain reaction';
      color = const Color(0xFF5CC8FF);
    }

    return Container(
      color: const Color(0x88080212),
      child: Center(
        child: Container(
          width: 270,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xCC180427),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.7)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFDBC8FF), fontSize: 14),
              ),
              const SizedBox(height: 12),
              Text(
                'Score ${_logic.score}',
                style: const TextStyle(
                  color: Color(0xFFE8DBFF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x33000000),
          border: Border.all(color: const Color(0x44A955FF)),
        ),
        child: Icon(icon, color: const Color(0xFFD4BCFF), size: 20),
      ),
    );
  }

  String _formatTime(double seconds) {
    final int safeSeconds = max(0, seconds.floor());
    final int m = safeSeconds ~/ 60;
    final int s = safeSeconds % 60;
    final String mm = m.toString().padLeft(2, '0');
    final String ss = s.toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}

class _ChainReactionPainter extends CustomPainter {
  _ChainReactionPainter({required this.logic});

  final ChainReactionLogic logic;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Rect field = _fieldRect(size);
    final double scale = min(field.width, field.height);

    _paintBackground(canvas, bounds, field);
    _paintVoidZones(canvas, field, scale);
    _paintBlackHoles(canvas, field, scale);
    _paintExit(canvas, field, scale);
    _paintTrail(canvas, field, scale);
    _paintShapes(canvas, field, scale);
    _paintSpark(canvas, field, scale);
    _paintFlash(canvas, bounds);
  }

  void _paintBackground(Canvas canvas, Rect bounds, Rect field) {
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF210934), Color(0xFF130422), Color(0xFF0A0216)],
      ).createShader(bounds);
    canvas.drawRect(bounds, bg);

    final Paint stars = Paint()..color = const Color(0x18FFFFFF);
    for (int i = 0; i < 120; i++) {
      final double fx = (sin(i * 13.17) + 1) / 2;
      final double fy = (cos(i * 5.87) + 1) / 2;
      final Offset p = Offset(
        field.left + (fx * field.width),
        field.top + (fy * field.height),
      );
      canvas.drawCircle(p, (i % 3) * 0.4 + 0.7, stars);
    }
  }

  void _paintVoidZones(Canvas canvas, Rect field, double scale) {
    for (final ChainVoidZone zone in logic.voidZones) {
      final Offset center = _map(zone.x, zone.y, field);
      final double radius = zone.radius * scale;
      final Paint p = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xAA0D0018),
            const Color(0x990B0013),
            Colors.transparent,
          ],
          stops: const [0, 0.7, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, p);
    }
  }

  void _paintBlackHoles(Canvas canvas, Rect field, double scale) {
    for (final ChainBlackHole blackHole in logic.blackHoles) {
      final Offset center = _map(blackHole.x, blackHole.y, field);
      final double radius = blackHole.radius * scale;
      final Color color = _colorFor(blackHole.color);

      final Paint outer = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.45), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.5));
      canvas.drawCircle(center, radius * 1.5, outer);

      final Paint core = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white54,
            color.withValues(alpha: 0.8),
            Colors.black87,
          ],
          stops: const [0, 0.35, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.9));
      canvas.drawCircle(center, radius * 0.9, core);
    }
  }

  void _paintExit(Canvas canvas, Rect field, double scale) {
    final Offset center = _map(logic.exitX, logic.exitY, field);
    final double radius = ChainReactionLogic.exitRadius * scale;

    final Paint glow = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0x99D6CEFF), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.8));
    canvas.drawCircle(center, radius * 1.8, glow);

    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFCCCBDA);
    canvas.drawCircle(center, radius, ring);

    final Paint core = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xAAFFFFFF), Color(0x33000000)],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.75));
    canvas.drawCircle(center, radius * 0.72, core);
  }

  void _paintTrail(Canvas canvas, Rect field, double scale) {
    final Color sparkColor = _colorFor(logic.sparkColor);
    for (final ChainTrailPoint point in logic.trail) {
      final Offset center = _map(point.x, point.y, field);
      final double radius = ChainReactionLogic.sparkRadius * scale * point.life;
      final Paint p = Paint()
        ..color = sparkColor.withValues(alpha: 0.18 * point.life)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 9);
      canvas.drawCircle(center, radius * 1.4, p);
    }
  }

  void _paintShapes(Canvas canvas, Rect field, double scale) {
    for (final ChainShape shape in logic.shapes) {
      final Offset center = _map(shape.x, shape.y, field);
      final double radius = shape.radius * scale;
      final Color color = _colorFor(shape.color);

      final Paint glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = color.withValues(alpha: 0.20)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 10);

      final Paint stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = color;

      switch (shape.type) {
        case ChainShapeType.circle:
          canvas.drawCircle(center, radius, glow);
          canvas.drawCircle(center, radius, stroke);
          break;
        case ChainShapeType.square:
          _drawRotatedSquare(canvas, center, radius, shape.rotation, glow);
          _drawRotatedSquare(canvas, center, radius, shape.rotation, stroke);
          break;
        case ChainShapeType.diamond:
          _drawRotatedSquare(
            canvas,
            center,
            radius,
            shape.rotation + (pi / 4),
            glow,
          );
          _drawRotatedSquare(
            canvas,
            center,
            radius,
            shape.rotation + (pi / 4),
            stroke,
          );
          break;
      }
    }
  }

  void _paintSpark(Canvas canvas, Rect field, double scale) {
    final Offset center = _map(logic.sparkX, logic.sparkY, field);
    final double radius = ChainReactionLogic.sparkRadius * scale;
    final Color color = _colorFor(logic.sparkColor);

    final Paint glow = Paint()
      ..color = color.withValues(alpha: 0.52)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 16);
    canvas.drawCircle(center, radius * 1.5, glow);

    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: 0.95);
    canvas.drawCircle(center, radius, ring);

    final Paint core = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, color.withValues(alpha: 0.85)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius * 0.72, core);
  }

  void _paintFlash(Canvas canvas, Rect bounds) {
    if (logic.flashSeconds <= 0 || logic.lastCollisionEvent == null) return;
    final bool hazard = logic.lastCollisionEvent!.hazard;
    final Color color = hazard
        ? const Color(0x33FF3A84)
        : _colorFor(logic.lastCollisionEvent!.color).withValues(alpha: 0.18);
    canvas.drawRect(bounds, Paint()..color = color);
  }

  void _drawRotatedSquare(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Paint paint,
  ) {
    final Rect rect = Rect.fromCenter(
      center: center,
      width: radius * 1.8,
      height: radius * 1.8,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  Offset _map(double x, double y, Rect field) {
    return Offset(
      field.left + (x * field.width),
      field.top + (y * field.height),
    );
  }

  Color _colorFor(ChainColor color) {
    switch (color) {
      case ChainColor.red:
        return const Color(0xFFFF4D6A);
      case ChainColor.amber:
        return const Color(0xFFFFCC33);
      case ChainColor.green:
        return const Color(0xFF27E286);
      case ChainColor.blue:
        return const Color(0xFF61A8FF);
      case ChainColor.magenta:
        return const Color(0xFFDE5DFF);
      case ChainColor.cyan:
        return const Color(0xFF6CEEFF);
    }
  }

  @override
  bool shouldRepaint(covariant _ChainReactionPainter oldDelegate) => true;
}

Rect _fieldRect(Size size) {
  const double pad = 20;
  return Rect.fromLTWH(
    pad,
    pad,
    size.width - (pad * 2),
    size.height - (pad * 2),
  );
}

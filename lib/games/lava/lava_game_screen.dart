import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'lava_game_logic.dart';

class LavaGameScreen extends StatefulWidget {
  const LavaGameScreen({super.key});

  @override
  State<LavaGameScreen> createState() => _LavaGameScreenState();
}

class _LavaGameScreenState extends State<LavaGameScreen> {
  static const Duration _tickInterval = Duration(milliseconds: 100);

  late final LavaGameLogic _logic;
  final FocusNode _focusNode = FocusNode();
  Timer? _timer;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _logic = LavaGameLogic(rows: 8, columns: 8);
    _startTicker();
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

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(_tickInterval, (_) {
      if (!mounted) return;
      setState(() {
        _logic.tick(_tickInterval.inMilliseconds / 1000);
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

  void _move(LavaDirection direction) {
    final LavaMoveResult result = _logic.move(direction);
    if (!result.moved) return;

    setState(() {});

    if (result.collectedPowerUp != null && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 900),
          content: Text(_powerUpMessage(result.collectedPowerUp!)),
        ),
      );
    }
  }

  String _powerUpMessage(LavaPowerUpType type) {
    switch (type) {
      case LavaPowerUpType.freeze:
        return 'Freeze: decay halted for 5s';
      case LavaPowerUpType.doubleJump:
        return 'Double Jump: one gap-jump charge gained';
      case LavaPowerUpType.ghostTrace:
        return 'Ghost Trace: temporary air trail enabled';
    }
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      _move(LavaDirection.up);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      _move(LavaDirection.down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _move(LavaDirection.left);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      _move(LavaDirection.right);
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
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('The Floor Is Lava'),
        actions: [
          IconButton(
            tooltip: _logic.isPaused ? 'Resume' : 'Pause',
            onPressed: (_logic.isGameOver || _logic.isWon)
                ? null
                : _togglePause,
            icon: Icon(_logic.isPaused ? Icons.play_arrow : Icons.pause),
          ),
          IconButton(
            tooltip: 'Restart',
            onPressed: _restart,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Focus(
          autofocus: true,
          focusNode: _focusNode,
          onKeyEvent: (_, event) => _onKey(event),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _buildHud(),
                const SizedBox(height: 12),
                Expanded(child: _buildBoard()),
                const SizedBox(height: 10),
                _buildControlsToggle(),
                if (_showControls) ...[
                  const SizedBox(height: 8),
                  _buildControls(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHud() {
    String state = 'RUNNING';
    Color stateColor = Colors.greenAccent.shade400;
    if (_logic.isPaused) {
      state = 'PAUSED';
      stateColor = Colors.amber.shade300;
    }
    if (_logic.isGameOver) {
      state = 'FELL';
      stateColor = Colors.redAccent.shade200;
    }
    if (_logic.isWon) {
      state = 'ESCAPED';
      stateColor = Colors.lightBlueAccent.shade100;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          Text(
            'State: $state',
            style: TextStyle(color: stateColor, fontWeight: FontWeight.w700),
          ),
          Text('Score: ${_logic.score}'),
          Text('Freeze: ${_logic.freezeSecondsLeft.toStringAsFixed(1)}s'),
          Text('Ghost: ${_logic.ghostTraceSecondsLeft.toStringAsFixed(1)}s'),
          Text('Double Jump: ${_logic.doubleJumpCharges}'),
        ],
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int rows = _logic.rows;
        final int cols = _logic.columns;

        final double tileWidthFromWidth =
            constraints.maxWidth * 2 / (rows + cols + 1);
        final double tileWidthFromHeight =
            constraints.maxHeight * 2 / ((rows + cols) * 0.55);
        final double tileWidth = min(
          68,
          max(28, min(tileWidthFromWidth, tileWidthFromHeight)),
        );
        final double tileHeight = tileWidth * 0.55;
        final double depth = tileHeight * 0.35;

        final double boardWidth = (rows + cols) * tileWidth / 2;
        final double boardHeight = (rows + cols) * tileHeight / 2 + depth + 26;
        final double originX = (boardWidth / 2) - (tileWidth / 2);

        final List<Point<int>> renderOrder = <Point<int>>[];
        for (int sum = 0; sum <= rows + cols - 2; sum++) {
          for (int row = 0; row < rows; row++) {
            final int col = sum - row;
            if (col >= 0 && col < cols) {
              renderOrder.add(Point<int>(row, col));
            }
          }
        }

        return Center(
          child: SizedBox(
            width: boardWidth + 6,
            height: boardHeight + 6,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final Point<int> cell in renderOrder)
                  _buildTile(
                    cell: cell,
                    tileWidth: tileWidth,
                    tileHeight: tileHeight,
                    depth: depth,
                    originX: originX,
                  ),
                if (_logic.isGameOver || _logic.isWon)
                  Positioned.fill(child: _buildEndOverlay()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile({
    required Point<int> cell,
    required double tileWidth,
    required double tileHeight,
    required double depth,
    required double originX,
  }) {
    final double left = originX + ((cell.y - cell.x) * tileWidth / 2);
    final double top = ((cell.y + cell.x) * tileHeight / 2);
    final LavaTilePhase phase = _logic.tilePhaseAt(cell);
    final bool isGoal = cell == _logic.goal;
    final bool isPlayer = cell == _logic.player;
    final LavaPowerUpType? powerUp = _logic.powerUps[cell];
    final bool ghostBridge = _logic.hasGhostBridge(cell);
    final double durability = _logic.durabilityAt(cell);

    final Color topColor = _topColorFor(
      phase: phase,
      isGoal: isGoal,
      ghostBridge: ghostBridge,
    );
    final Color sideColor = _darken(topColor, 0.32);

    return Positioned(
      left: left,
      top: top,
      width: tileWidth,
      height: tileHeight + depth + 28,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (phase != LavaTilePhase.gone || ghostBridge)
            Positioned(
              top: depth,
              child: ClipPath(
                clipper: _DiamondClipper(),
                child: Container(
                  width: tileWidth,
                  height: tileHeight,
                  color: sideColor,
                ),
              ),
            ),
          Positioned(
            child: ClipPath(
              clipper: _DiamondClipper(),
              child: Container(
                width: tileWidth,
                height: tileHeight,
                decoration: BoxDecoration(
                  color: phase == LavaTilePhase.gone && !ghostBridge
                      ? Colors.black.withValues(alpha: 0.65)
                      : topColor,
                  border: Border.all(
                    color: isGoal
                        ? Colors.white
                        : Colors.black.withValues(alpha: 0.25),
                    width: isGoal ? 2 : 1,
                  ),
                ),
                child: phase != LavaTilePhase.gone
                    ? Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 2),
                          width: tileWidth * 0.5,
                          height: 3,
                          color: Colors.white.withValues(
                            alpha: 0.18 * durability,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          if (powerUp != null)
            Positioned(
              left: tileWidth * 0.35,
              top: tileHeight * 0.1,
              child: Icon(
                _powerIcon(powerUp),
                size: tileHeight * 0.45,
                color: Colors.white,
              ),
            ),
          if (isGoal)
            Positioned(
              left: tileWidth * 0.30,
              top: tileHeight * 0.18,
              child: Icon(
                Icons.flag_rounded,
                size: tileHeight * 0.42,
                color: Colors.white,
              ),
            ),
          if (isPlayer)
            Positioned(
              left: tileWidth * 0.29,
              top: -tileHeight * 0.45,
              child: Container(
                width: tileHeight * 0.52,
                height: tileHeight * 0.52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.directions_run,
                    size: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
          if (cell == _logic.start)
            Positioned(
              left: tileWidth * 0.04,
              top: tileHeight * 0.10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'START',
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEndOverlay() {
    final bool won = _logic.isWon;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            won ? 'You Escaped' : 'You Fell Into Lava',
            style: TextStyle(
              color: won ? Colors.lightBlueAccent : Colors.redAccent,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Score: ${_logic.score}',
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _restart,
            icon: const Icon(Icons.refresh),
            label: const Text('Play Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () {
            setState(() {
              _showControls = !_showControls;
            });
          },
          icon: Icon(_showControls ? Icons.expand_less : Icons.expand_more),
          label: Text(_showControls ? 'Hide Controls' : 'Show Controls'),
        ),
      ],
    );
  }

  Widget _buildControls() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _controlButton(
              icon: Icons.keyboard_arrow_up,
              onTap: () => _move(LavaDirection.up),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _controlButton(
              icon: Icons.keyboard_arrow_left,
              onTap: () => _move(LavaDirection.left),
            ),
            const SizedBox(width: 24),
            _controlButton(
              icon: Icons.keyboard_arrow_down,
              onTap: () => _move(LavaDirection.down),
            ),
            const SizedBox(width: 24),
            _controlButton(
              icon: Icons.keyboard_arrow_right,
              onTap: () => _move(LavaDirection.right),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Arrow/WASD move | Space pause | R restart',
          style: TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _controlButton({required IconData icon, required VoidCallback onTap}) {
    return SizedBox(
      width: 56,
      height: 56,
      child: IconButton.filledTonal(
        onPressed: (_logic.isGameOver || _logic.isWon || _logic.isPaused)
            ? null
            : onTap,
        icon: Icon(icon, size: 30),
      ),
    );
  }

  IconData _powerIcon(LavaPowerUpType type) {
    switch (type) {
      case LavaPowerUpType.freeze:
        return Icons.ac_unit;
      case LavaPowerUpType.doubleJump:
        return Icons.vertical_align_top;
      case LavaPowerUpType.ghostTrace:
        return Icons.blur_on;
    }
  }

  Color _topColorFor({
    required LavaTilePhase phase,
    required bool isGoal,
    required bool ghostBridge,
  }) {
    if (ghostBridge && phase == LavaTilePhase.gone) {
      return Colors.cyanAccent.shade100;
    }
    if (isGoal) return Colors.lightBlue.shade600;

    switch (phase) {
      case LavaTilePhase.safe:
        return Colors.green.shade500;
      case LavaTilePhase.warning:
        return Colors.amber.shade600;
      case LavaTilePhase.danger:
        return Colors.red.shade600;
      case LavaTilePhase.gone:
        return Colors.grey.shade900;
    }
  }

  Color _darken(Color color, double amount) {
    final HSLColor hsl = HSLColor.fromColor(color);
    final HSLColor darkened = hsl.withLightness(
      (hsl.lightness - amount).clamp(0.0, 1.0),
    );
    return darkened.toColor();
  }
}

class _DiamondClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

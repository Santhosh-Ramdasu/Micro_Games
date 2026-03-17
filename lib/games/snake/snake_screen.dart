import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'snake_logic.dart';

class SnakeScreen extends StatefulWidget {
  const SnakeScreen({super.key});

  @override
  State<SnakeScreen> createState() => _SnakeScreenState();
}

class _SnakeScreenState extends State<SnakeScreen> {
  static const Duration _tickInterval = Duration(milliseconds: 150);

  late final SnakeGameLogic _logic;
  final FocusNode _focusNode = FocusNode();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _logic = SnakeGameLogic(rows: 16, columns: 16);
    _startTicker();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) {
      if (!mounted || _logic.isPaused || _logic.isGameOver) return;
      setState(() {
        _logic.tick();
      });
    });
  }

  void _restartGame() {
    setState(() {
      _logic.restart();
    });
  }

  void _togglePause() {
    setState(() {
      _logic.togglePause();
    });
  }

  void _setDirection(SnakeDirection direction) {
    _logic.setDirection(direction);
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      _setDirection(SnakeDirection.up);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      _setDirection(SnakeDirection.down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _setDirection(SnakeDirection.left);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      _setDirection(SnakeDirection.right);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      _togglePause();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _restartGame();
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
        title: const Text('Snake'),
        actions: [
          IconButton(
            tooltip: _logic.isPaused ? 'Resume' : 'Pause',
            onPressed: _logic.isGameOver ? null : _togglePause,
            icon: Icon(_logic.isPaused ? Icons.play_arrow : Icons.pause),
          ),
          IconButton(
            tooltip: 'Restart',
            onPressed: _restartGame,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Focus(
          autofocus: true,
          focusNode: _focusNode,
          onKeyEvent: (_, KeyEvent event) => _handleKeyEvent(event),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildInfoBar(),
                const SizedBox(height: 16),
                Expanded(
                  child: Center(
                    child: AspectRatio(aspectRatio: 1, child: _buildGrid()),
                  ),
                ),
                const SizedBox(height: 16),
                _buildControls(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBar() {
    String status = 'Running';
    if (_logic.isPaused) status = 'Paused';
    if (_logic.isGameOver) status = 'Game Over';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Score: ${_logic.score}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(status, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }

  Widget _buildGrid() {
    final List<Point<int>> snake = _logic.snake;
    final Set<Point<int>> snakeCells = snake.toSet();
    final Point<int> head = snake.first;
    final Point<int>? food = _logic.food;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          padding: const EdgeInsets.all(8),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _logic.rows * _logic.columns,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _logic.columns,
              crossAxisSpacing: 2,
              mainAxisSpacing: 2,
            ),
            itemBuilder: (BuildContext context, int index) {
              final int row = index ~/ _logic.columns;
              final int col = index % _logic.columns;
              final Point<int> cell = Point<int>(row, col);

              Color color = Colors.grey.shade800;
              if (cell == head) {
                color = Colors.greenAccent.shade400;
              } else if (snakeCells.contains(cell)) {
                color = Colors.green.shade400;
              } else if (cell == food) {
                color = Colors.redAccent.shade200;
              }

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            },
          ),
        ),
        if (_logic.isGameOver)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Text(
                  'Game Over\nPress R or Restart',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildControls() {
    return Column(
      children: [
        _directionButton(Icons.keyboard_arrow_up, SnakeDirection.up),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _directionButton(Icons.keyboard_arrow_left, SnakeDirection.left),
            const SizedBox(width: 28),
            _directionButton(Icons.keyboard_arrow_down, SnakeDirection.down),
            const SizedBox(width: 28),
            _directionButton(Icons.keyboard_arrow_right, SnakeDirection.right),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Keyboard: Arrow keys / WASD, Space to pause, R to restart',
          style: TextStyle(fontSize: 12, color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _directionButton(IconData icon, SnakeDirection direction) {
    return SizedBox(
      width: 56,
      height: 56,
      child: IconButton.filledTonal(
        onPressed: _logic.isGameOver ? null : () => _setDirection(direction),
        icon: Icon(icon, size: 28),
      ),
    );
  }
}

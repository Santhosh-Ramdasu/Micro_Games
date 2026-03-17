import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:micro_game_one/games/snake/snake_logic.dart';

void main() {
  group('SnakeGameLogic', () {
    test('moves one cell in the current direction on each tick', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 8,
        columns: 8,
        random: Random(0),
      );

      final Point<int> startHead = logic.snake.first;
      logic.tick();

      expect(logic.snake.first, Point<int>(startHead.x, startHead.y + 1));
      expect(logic.snake.length, 3);
    });

    test('grows and increments score after eating food', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 8,
        columns: 8,
        random: Random(1),
      );

      logic.restart(
        snake: <Point<int>>[
          const Point<int>(2, 2),
          const Point<int>(2, 1),
          const Point<int>(2, 0),
        ],
        direction: SnakeDirection.right,
        food: const Point<int>(2, 3),
      );

      final TickResult result = logic.tick();

      expect(result.ateFood, isTrue);
      expect(logic.score, 1);
      expect(logic.snake.length, 4);
      expect(logic.snake.first, const Point<int>(2, 3));
      expect(logic.food, isNotNull);
      expect(logic.snake.contains(logic.food), isFalse);
    });

    test('ends the game when the snake hits the wall', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 6,
        columns: 6,
        random: Random(2),
      );

      logic.restart(
        snake: <Point<int>>[
          const Point<int>(0, 3),
          const Point<int>(1, 3),
          const Point<int>(2, 3),
        ],
        direction: SnakeDirection.up,
        food: const Point<int>(5, 5),
      );

      final TickResult result = logic.tick();
      expect(result.gameOver, isTrue);
      expect(logic.isGameOver, isTrue);
    });

    test('ends the game when the snake collides with its body', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 6,
        columns: 6,
        random: Random(3),
      );

      logic.restart(
        snake: <Point<int>>[
          const Point<int>(2, 2),
          const Point<int>(2, 1),
          const Point<int>(1, 1),
          const Point<int>(1, 2),
        ],
        direction: SnakeDirection.left,
        food: const Point<int>(5, 5),
      );

      final TickResult result = logic.tick();
      expect(result.gameOver, isTrue);
      expect(logic.isGameOver, isTrue);
    });

    test('rejects instant reverse direction', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 8,
        columns: 8,
        random: Random(4),
      );

      logic.restart(
        snake: <Point<int>>[
          const Point<int>(3, 3),
          const Point<int>(3, 2),
          const Point<int>(3, 1),
        ],
        direction: SnakeDirection.right,
        food: const Point<int>(0, 0),
      );

      final bool changed = logic.setDirection(SnakeDirection.left);
      logic.tick();

      expect(changed, isFalse);
      expect(logic.snake.first, const Point<int>(3, 4));
    });

    test('spawns food only on empty cells', () {
      final SnakeGameLogic logic = SnakeGameLogic(
        rows: 4,
        columns: 4,
        random: Random(5),
      );

      logic.restart(
        snake: <Point<int>>[
          const Point<int>(3, 3),
          const Point<int>(3, 2),
          const Point<int>(3, 1),
          const Point<int>(3, 0),
          const Point<int>(2, 3),
          const Point<int>(2, 2),
          const Point<int>(2, 1),
          const Point<int>(2, 0),
          const Point<int>(1, 3),
          const Point<int>(1, 2),
          const Point<int>(1, 1),
          const Point<int>(1, 0),
          const Point<int>(0, 3),
          const Point<int>(0, 2),
          const Point<int>(0, 1),
        ],
        direction: SnakeDirection.left,
      );

      expect(logic.food, const Point<int>(0, 0));
      expect(logic.snake.contains(logic.food), isFalse);
    });
  });
}

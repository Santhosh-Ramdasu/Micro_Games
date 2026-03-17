import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:micro_game_one/games/lava/lava_game_logic.dart';

void main() {
  group('LavaGameLogic', () {
    test('visited tiles decay to gone in about two seconds', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(1),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(0, 3),
        powerUps: <Point<int>, LavaPowerUpType>{},
      );

      logic.move(LavaDirection.right);
      logic.tick(2.05);

      expect(logic.durabilityAt(const Point<int>(3, 0)), 0);
    });

    test('weight mechanic makes standing still lethal quickly', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(2),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(0, 3),
        powerUps: <Point<int>, LavaPowerUpType>{},
      );

      logic.tick(1.2);

      expect(logic.isGameOver, isTrue);
    });

    test('freeze power-up pauses decay timer', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(3),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(0, 3),
        powerUps: <Point<int>, LavaPowerUpType>{
          const Point<int>(3, 1): LavaPowerUpType.freeze,
        },
      );

      logic.move(LavaDirection.right);
      logic.tick(1.0);

      expect(logic.freezeSecondsLeft, greaterThan(3.9));
      expect(logic.durabilityAt(const Point<int>(3, 0)), 1);
    });

    test('double jump allows crossing a missing tile', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(4),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(3, 3),
        powerUps: <Point<int>, LavaPowerUpType>{
          const Point<int>(3, 1): LavaPowerUpType.doubleJump,
        },
        collapsedTiles: <Point<int>>{const Point<int>(3, 2)},
      );

      logic.move(LavaDirection.right);
      final LavaMoveResult result = logic.move(LavaDirection.right);

      expect(result.moved, isTrue);
      expect(result.usedDoubleJump, isTrue);
      expect(logic.player, const Point<int>(3, 3));
      expect(logic.isWon, isTrue);
    });

    test('ghost trace leaves temporary support behind', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(5),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(0, 3),
        powerUps: <Point<int>, LavaPowerUpType>{
          const Point<int>(3, 1): LavaPowerUpType.ghostTrace,
        },
      );

      logic.move(LavaDirection.right);
      logic.move(LavaDirection.right);

      expect(logic.hasGhostBridge(const Point<int>(3, 1)), isTrue);

      logic.tick(2.1);
      expect(logic.hasGhostBridge(const Point<int>(3, 1)), isFalse);
    });

    test('movement is blocked by a gap when no jump charge is available', () {
      final LavaGameLogic logic = LavaGameLogic(
        rows: 4,
        columns: 4,
        random: Random(6),
      );

      logic.restart(
        start: const Point<int>(3, 0),
        goal: const Point<int>(0, 3),
        powerUps: <Point<int>, LavaPowerUpType>{},
        collapsedTiles: <Point<int>>{const Point<int>(3, 1)},
      );

      final LavaMoveResult result = logic.move(LavaDirection.right);

      expect(result.moved, isFalse);
      expect(logic.player, const Point<int>(3, 0));
    });
  });
}

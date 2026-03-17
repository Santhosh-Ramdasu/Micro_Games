import 'package:flutter_test/flutter_test.dart';
import 'package:micro_game_one/games/chain_reaction/chain_reaction_logic.dart';

void main() {
  group('ChainReactionLogic', () {
    test(
      'touching a different color swaps spark color and restores energy',
      () {
        final ChainReactionLogic logic = ChainReactionLogic(level: 1);

        logic.restart(
          sparkColor: ChainColor.blue,
          sparkX: 0.40,
          sparkY: 0.40,
          initialEnergy: 50,
          initialTime: 30,
          shapes: <ChainShape>[
            ChainShape(
              id: 1,
              type: ChainShapeType.circle,
              color: ChainColor.red,
              x: 0.43,
              y: 0.40,
              radius: 0.05,
            ),
          ],
          voidZones: <ChainVoidZone>[],
          blackHoles: <ChainBlackHole>[],
        );

        logic.applyDirectionalInput(ChainDirection.right);
        logic.tick(0.1);

        expect(logic.sparkColor, ChainColor.red);
        expect(logic.safeHits, 1);
        expect(logic.energy, greaterThan(60));
      },
    );

    test('touching same color triggers hazard and reduces energy', () {
      final ChainReactionLogic logic = ChainReactionLogic(level: 1);

      logic.restart(
        sparkColor: ChainColor.red,
        sparkX: 0.40,
        sparkY: 0.40,
        initialEnergy: 60,
        initialTime: 30,
        shapes: <ChainShape>[
          ChainShape(
            id: 1,
            type: ChainShapeType.circle,
            color: ChainColor.red,
            x: 0.43,
            y: 0.40,
            radius: 0.05,
          ),
        ],
        voidZones: <ChainVoidZone>[],
        blackHoles: <ChainBlackHole>[],
      );

      logic.applyDirectionalInput(ChainDirection.right);
      logic.tick(0.1);

      expect(logic.hazardHits, 1);
      expect(logic.energy, lessThan(40));
      expect(logic.isGameOver, isFalse);
    });

    test('energy drains over time', () {
      final ChainReactionLogic logic = ChainReactionLogic(level: 1);

      logic.restart(
        sparkColor: ChainColor.blue,
        sparkX: 0.2,
        sparkY: 0.2,
        initialEnergy: 70,
        initialTime: 40,
        shapes: <ChainShape>[],
        voidZones: <ChainVoidZone>[],
        blackHoles: <ChainBlackHole>[],
      );

      logic.tick(2.0);

      expect(logic.energy, lessThan(58));
      expect(logic.energy, greaterThan(0));
    });

    test('spark wins after entering exit zone', () {
      final ChainReactionLogic logic = ChainReactionLogic(level: 1);

      logic.restart(
        sparkColor: ChainColor.blue,
        sparkX: 0.80,
        sparkY: 0.20,
        exitX: 0.82,
        exitY: 0.20,
        initialEnergy: 70,
        initialTime: 20,
        shapes: <ChainShape>[],
        voidZones: <ChainVoidZone>[],
        blackHoles: <ChainBlackHole>[],
      );

      logic.tick(0.02);

      expect(logic.isWon, isTrue);
      expect(logic.isGameOver, isFalse);
    });

    test('spark loses on entering a void zone', () {
      final ChainReactionLogic logic = ChainReactionLogic(level: 1);

      logic.restart(
        sparkColor: ChainColor.blue,
        sparkX: 0.50,
        sparkY: 0.50,
        initialEnergy: 70,
        initialTime: 20,
        shapes: <ChainShape>[],
        voidZones: <ChainVoidZone>[
          ChainVoidZone(x: 0.50, y: 0.50, radius: 0.08),
        ],
        blackHoles: <ChainBlackHole>[],
      );

      logic.tick(0.02);

      expect(logic.isGameOver, isTrue);
    });
  });
}

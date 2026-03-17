import 'dart:math';
import 'package:flutter/foundation.dart';
import 'game_engine.dart';
import 'levels.dart';

class LevelSolver {
  static const int searchDepth = 3;

  static const List<String> directions = ['up', 'down', 'left', 'right'];

  // MAIN TEST
  static Future<double> testLevel(Level level, {int iterations = 80}) async {
    int wins = 0;

    debugPrint("🤖 FINAL AI simulation for Level ${level.id}...");

    for (int i = 0; i < iterations; i++) {
      if (await _playSingleGame(level)) {
        wins++;
      }
    }

    double winRate = (wins / iterations) * 100;
    debugPrint("🏁 Final AI Result: $wins/$iterations ($winRate%)");
    return winRate;
  }

  static Future<bool> _playSingleGame(Level level) async {
    GameEngine engine = GameEngine();
    engine.startLevel(level);

    int moves = 0;
    int maxMoves = 1500; // reduced to avoid long loops

    while (!engine.isGameOver() && !engine.checkWin() && moves < maxMoves) {
      String? bestMove = _bestMove(engine);

      if (bestMove == null) break;

      if (!engine.move(bestMove)) break;

      engine.addRandomTile();
      moves++;
    }

    return engine.checkWin();
  }

  // EXPECTIMAX ROOT
  static String? _bestMove(GameEngine engine) {
    double bestScore = double.negativeInfinity;
    String? bestDir;

    for (String dir in directions) {
      GameEngine clone = engine.clone();
      if (!clone.move(dir)) continue;

      double score = _expectimax(clone, searchDepth - 1, false);

      if (score > bestScore) {
        bestScore = score;
        bestDir = dir;
      }
    }

    return bestDir;
  }

  // EXPECTIMAX CORE
  static double _expectimax(GameEngine engine, int depth, bool isPlayer) {
    if (depth == 0 || engine.isGameOver()) {
      return _evaluate(engine);
    }

    if (isPlayer) {
      double best = double.negativeInfinity;
      bool moved = false;

      for (String dir in directions) {
        GameEngine clone = engine.clone();
        if (!clone.move(dir)) continue;

        moved = true;
        double score = _expectimax(clone, depth - 1, false);
        best = max(best, score);
      }

      if (!moved) {
        return _evaluate(engine);
      }

      return best;
    } else {
      // Chance node: simulate random tile spawns
      List<Point<int>> empty = [];

      for (int r = 0; r < engine.rows; r++) {
        for (int c = 0; c < engine.cols; c++) {
          if (engine.grid[r][c] == 0) {
            empty.add(Point(r, c));
          }
        }
      }

      if (empty.isEmpty) return _evaluate(engine);

      double total = 0;

      // Limit number of sampled cells to avoid explosion
      int sampleSize = min(4, empty.length);
      empty.shuffle();

      for (int i = 0; i < sampleSize; i++) {
        var spot = empty[i];

        // simulate 2
        GameEngine clone2 = engine.clone();
        clone2.grid[spot.x][spot.y] = 2;
        total +=
            0.9 * (1.0 / sampleSize) * _expectimax(clone2, depth - 1, true);

        // simulate 4
        GameEngine clone4 = engine.clone();
        clone4.grid[spot.x][spot.y] = 4;
        total +=
            0.1 * (1.0 / sampleSize) * _expectimax(clone4, depth - 1, true);
      }

      return total;
    }
  }

  // HEURISTIC EVALUATION (Collector-aware)
  static double _evaluate(GameEngine engine) {
    List<List<int>> grid = engine.grid;

    int rows = grid.length;
    int cols = grid[0].length;

    int empty = 0;
    int maxTile = 0;
    double smoothness = 0;
    double monotonicity = 0;
    double starScore = 0;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        int val = grid[r][c];
        if (val == 0) empty++;
        maxTile = max(maxTile, val);

        if (c < cols - 1 && val > 0 && grid[r][c + 1] > 0) {
          smoothness -= (val - grid[r][c + 1]).abs();
        }
        if (r < rows - 1 && val > 0 && grid[r + 1][c] > 0) {
          smoothness -= (val - grid[r + 1][c]).abs();
        }
      }
    }

    // monotonicity
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols - 1; c++) {
        if (grid[r][c] > grid[r][c + 1]) {
          monotonicity += grid[r][c];
        }
      }
    }

    // --- COLLECTOR MODE BONUS ---
    if (engine.currentLevel?.winType == WinType.collector &&
        engine.currentLevel?.starLocation != null) {
      int sr = engine.currentLevel!.starLocation!.x;
      int sc = engine.currentLevel!.starLocation!.y;

      if (sr < rows && sc < cols) {
        int starValue = grid[sr][sc];
        starScore = starValue * 500;
      }
    }

    return empty * 3000 +
        smoothness * 2 +
        monotonicity * 1 +
        maxTile * 10 +
        starScore;
  }
}

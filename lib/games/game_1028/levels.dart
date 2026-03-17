import 'dart:math';

// Enum to define how to win
enum WinType { target, collector, cleaner }

class Level {
  final int id;
  final int rows;
  final int cols;
  final WinType winType;
  final int targetValue;
  final Point<int>? starLocation;
  final int? rockSpawnRate;
  final List<List<int>> layout;

  Level({
    required this.id,
    required this.rows,
    required this.cols,
    required this.winType,
    required this.targetValue,
    this.starLocation,
    this.rockSpawnRate,
    required String shapeId,
    List<Point<int>>? crackedRocks,
    List<Point<int>>? extraRocks,
  }) : layout = ShapeLibrary.generate(
         rows,
         cols,
         shapeId,
         crackedRocks,
         extraRocks,
       );

  String get objectiveText {
    switch (winType) {
      case WinType.target:
        return "Reach $targetValue";
      case WinType.collector:
        return "Merge $targetValue on Star";
      case WinType.cleaner:
        return "Clear Cracked Rocks";
    }
  }
}

class ShapeLibrary {
  static List<List<int>> generate(
    int rows,
    int cols,
    String shapeId,
    List<Point<int>>? cracked,
    List<Point<int>>? rocks,
  ) {
    List<List<int>> grid = List.generate(rows, (_) => List.filled(cols, 0));
    void block(int r, int c) {
      if (r < rows && c < cols) grid[r][c] = -1;
    }

    switch (shapeId) {
      case 'S3-Open':
        break;
      case 'S4-Open':
        break;
      case 'S4-VWall':
        for (int r = 0; r < 4; r++) grid[r][2] = -1;
        break;
      case 'S4-VWall-Gap':
        block(0, 2);
        block(1, 2); /* GAP */
        block(3, 2);
        break;
      case 'S4-Corners':
        block(0, 0);
        block(0, 3);
        block(3, 0);
        block(3, 3);
        break;
      case 'S5-Open':
        break;
    }

    if (rocks != null) {
      for (var p in rocks) if (p.x < rows && p.y < cols) grid[p.x][p.y] = -1;
    }
    if (cracked != null) {
      for (var p in cracked) if (p.x < rows && p.y < cols) grid[p.x][p.y] = -2;
    }

    return grid;
  }
}

// --- CAMPAIGN PROGRESS: LEVEL 3 (Collector Mode) ---
final List<Level> campaignLevels = [
  // ✅ Level 1: Tutorial (3x3, Target 64) - APPROVED
  Level(
    id: 1,
    rows: 3,
    cols: 3,
    winType: WinType.target,
    targetValue: 64,
    shapeId: 'S3-Open',
  ),

  // ✅ Level 2: The Obstacles (4x4, Target 128, 2 Rocks) - APPROVED
  Level(
    id: 2,
    rows: 4,
    cols: 4,
    winType: WinType.target,
    targetValue: 128,
    shapeId: 'S4-Open',
    extraRocks: [const Point(1, 1), const Point(2, 2)],
  ),

  // 🆕 Level 3: The Star (Collector Mode Intro)
  Level(
    id: 3,
    rows: 4,
    cols: 4,
    winType: WinType.collector,
    targetValue: 128, // Low target for first try
    starLocation: const Point(1, 2), // Win by merging here!
    shapeId: 'S4-Open',
  ),
];

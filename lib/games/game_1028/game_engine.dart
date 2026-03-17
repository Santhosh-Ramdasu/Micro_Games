import 'dart:math';
import 'levels.dart'; // Ensure this matches your folder structure

// Helper class to return both tiles and merge status
class ChunkResult {
  final List<int> tiles;
  final bool didMerge;
  ChunkResult(this.tiles, this.didMerge);
}

class GameEngine {
  List<List<int>> grid = [];
  int score = 0;
  final Random _random = Random();
  Level? currentLevel;
  int movesMade = 0;

  // --- INITIALIZATION ---
  void startLevel(Level level) {
    currentLevel = level;
    // Deep copy the layout from the Shape Library
    grid = level.layout.map((row) => List<int>.from(row)).toList();
    score = 0;
    movesMade = 0;

    // Add two starting tiles (avoiding rocks)
    addRandomTile();
    addRandomTile();
  }

  // --- GETTERS ---
  int get rows => grid.length;
  int get cols => grid.isNotEmpty ? grid[0].length : 0;

  // --- WIN CONDITION CHECKER ---
  bool checkWin() {
    if (currentLevel == null) return false;
    Level lvl = currentLevel!;

    // 1. Target Mode (Reach X)
    if (lvl.winType == WinType.target) {
      for (var row in grid) {
        if (row.contains(lvl.targetValue)) return true;
      }
    }

    // 2. Collector Mode (Merge X on Star)
    if (lvl.winType == WinType.collector && lvl.starLocation != null) {
      int r = lvl.starLocation!.x;
      int c = lvl.starLocation!.y;
      // Check bounds to prevent crashes
      if (r < rows && c < cols && grid[r][c] >= lvl.targetValue) return true;
    }

    // 3. Cleaner Mode (Destroy all -2 Rocks)
    if (lvl.winType == WinType.cleaner) {
      bool hasCrackedRocks = false;
      for (var row in grid) {
        if (row.contains(-2)) hasCrackedRocks = true;
      }
      // If no cracked rocks are left, you win!
      if (!hasCrackedRocks) return true;
    }

    return false;
  }

  // --- SPAWNING LOGIC ---
  void addRandomTile() {
    List<Point<int>> emptySpots = [];
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        // Only spawn on 0 (Empty), never on -1 (Rock) or -2 (Cracked)
        if (grid[i][j] == 0) emptySpots.add(Point(i, j));
      }
    }
    if (emptySpots.isNotEmpty) {
      final spot = emptySpots[_random.nextInt(emptySpots.length)];
      grid[spot.x][spot.y] = _random.nextBool() ? 2 : 4;
    }
  }

  void _spawnDynamicRock() {
    List<Point<int>> emptySpots = [];
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        if (grid[i][j] == 0) emptySpots.add(Point(i, j));
      }
    }
    if (emptySpots.isNotEmpty) {
      final spot = emptySpots[_random.nextInt(emptySpots.length)];
      grid[spot.x][spot.y] = -1; // Spawn a standard rock
    }
  }

  // --- MOVEMENT CONTROLLER ---
  bool move(String direction) {
    bool moved = false;
    // The architecture handles all directions by rotating the board,
    // applying 'moveLeft', and rotating back.
    // This ensures the "Shockwave" logic works for Up/Down/Right automatically!
    if (direction == 'left') moved = moveLeft();
    if (direction == 'right') moved = moveRight();
    if (direction == 'up') moved = moveUp();
    if (direction == 'down') moved = moveDown();

    if (moved) {
      movesMade++;
      // Handle Dynamic Rocks (if level has them)
      if (currentLevel?.rockSpawnRate != null) {
        if (movesMade % currentLevel!.rockSpawnRate! == 0) {
          _spawnDynamicRock();
        }
      }
    }
    return moved;
  }

  // --- CORE PHYSICS (With Shockwave Logic) ---
  bool moveLeft() {
    bool moved = false;

    for (int i = 0; i < rows; i++) {
      List<int> oldRow = List.from(grid[i]);
      List<int> newRow = [];
      List<int> chunk = [];
      bool rowHasMerge = false; // Flag to track shockwave

      for (int val in grid[i]) {
        if (val == -1 || val == -2) {
          // Hit a Wall/Rock: Process the numbers we collected so far
          ChunkResult result = _processChunk(chunk);
          newRow.addAll(result.tiles);
          if (result.didMerge) rowHasMerge = true;

          newRow.add(val); // Add the rock to the new row
          chunk = []; // Reset chunk
        } else {
          chunk.add(val);
        }
      }

      // Process the final numbers in the row
      ChunkResult result = _processChunk(chunk);
      newRow.addAll(result.tiles);
      if (result.didMerge) rowHasMerge = true;

      // Fill remaining space with 0s
      while (newRow.length < cols) newRow.add(0);

      // --- SHOCKWAVE LOGIC ---
      // If a merge happened in this row, destroy any Cracked Rocks (-2)
      if (rowHasMerge) {
        for (int k = 0; k < newRow.length; k++) {
          if (newRow[k] == -2) {
            newRow[k] = 0; // Destroy the rock!
          }
        }
      }

      if (oldRow.toString() != newRow.toString()) moved = true;
      grid[i] = newRow;
    }
    return moved;
  }

  // --- HELPER: Process a list of numbers (e.g., [2, 2, 4]) ---
  ChunkResult _processChunk(List<int> chunk) {
    List<int> nonZero = chunk.where((e) => e != 0).toList();
    List<int> result = [];
    bool merged = false;

    for (int i = 0; i < nonZero.length; i++) {
      if (i + 1 < nonZero.length && nonZero[i] == nonZero[i + 1]) {
        // Merge happen!
        result.add(nonZero[i] * 2);
        score += nonZero[i] * 2;
        merged = true;
        i++; // Skip the next tile because it was merged
      } else {
        result.add(nonZero[i]);
      }
    }

    // We do NOT pad with zeros here, because we might be in the middle of a row (before a rock).
    // Padding happens in moveLeft.
    return ChunkResult(result, merged);
  }

  // --- DIRECTION HELPERS ---
  bool moveRight() {
    _reverseRows();
    bool m = moveLeft();
    _reverseRows();
    return m;
  }

  bool moveUp() {
    _transpose();
    bool m = moveLeft();
    _transpose();
    return m;
  }

  bool moveDown() {
    _transpose();
    bool m = moveRight();
    _transpose();
    return m;
  }

  void _reverseRows() {
    for (int i = 0; i < rows; i++) grid[i] = grid[i].reversed.toList();
  }

  void _transpose() {
    int r = rows;
    int c = cols;
    // Create new grid with swapped dimensions
    List<List<int>> newGrid = List.generate(c, (i) => List.filled(r, 0));
    for (int i = 0; i < r; i++) {
      for (int j = 0; j < c; j++) {
        newGrid[j][i] = grid[i][j];
      }
    }
    grid = newGrid;
  }

  // --- GAME OVER CHECK ---
  bool isGameOver() {
    // 1. Is there empty space?
    for (var row in grid) if (row.contains(0)) return false;

    // 2. Can we merge anything?
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        // Check Horizontal Match
        if (j < cols - 1 &&
            grid[i][j] != -1 &&
            grid[i][j] != -2 &&
            grid[i][j] == grid[i][j + 1])
          return false;
        // Check Vertical Match
        if (i < rows - 1 &&
            grid[i][j] != -1 &&
            grid[i][j] != -2 &&
            grid[i][j] == grid[i + 1][j])
          return false;
      }
    }
    return true;
  }

  // --- CLONE ENGINE (For AI Simulation) ---
  GameEngine clone() {
    GameEngine copy = GameEngine();

    copy.grid = grid.map((row) => List<int>.from(row)).toList();
    copy.score = score;
    copy.movesMade = movesMade;
    copy.currentLevel = currentLevel;

    return copy;
  }
}

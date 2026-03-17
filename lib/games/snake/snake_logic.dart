import 'dart:math';

enum SnakeDirection { up, right, down, left }

class TickResult {
  final bool ateFood;
  final bool gameOver;

  const TickResult({this.ateFood = false, this.gameOver = false});
}

class SnakeGameLogic {
  SnakeGameLogic({this.rows = 16, this.columns = 16, Random? random})
    : assert(rows >= 4),
      assert(columns >= 4),
      _random = random ?? Random() {
    restart();
  }

  final int rows;
  final int columns;
  final Random _random;

  List<Point<int>> _snake = <Point<int>>[];
  SnakeDirection _direction = SnakeDirection.right;
  SnakeDirection? _pendingDirection;
  Point<int>? _food;
  int _score = 0;
  bool _isGameOver = false;
  bool _isPaused = false;

  List<Point<int>> get snake => List<Point<int>>.unmodifiable(_snake);
  SnakeDirection get direction => _direction;
  Point<int>? get food => _food;
  int get score => _score;
  bool get isGameOver => _isGameOver;
  bool get isPaused => _isPaused;

  bool setDirection(SnakeDirection newDirection) {
    if (_isGameOver) return false;

    final SnakeDirection currentDirection = _pendingDirection ?? _direction;
    if (currentDirection == newDirection ||
        _areOpposite(currentDirection, newDirection)) {
      return false;
    }

    _pendingDirection = newDirection;
    return true;
  }

  void togglePause() {
    if (_isGameOver) return;
    _isPaused = !_isPaused;
  }

  void restart({
    List<Point<int>>? snake,
    SnakeDirection direction = SnakeDirection.right,
    Point<int>? food,
  }) {
    final List<Point<int>> nextSnake = snake ?? _defaultSnake();
    assert(nextSnake.isNotEmpty);
    assert(nextSnake.every(_isInBounds));
    assert(nextSnake.toSet().length == nextSnake.length);
    assert(food == null || (_isInBounds(food) && !nextSnake.contains(food)));

    _snake = List<Point<int>>.from(nextSnake);
    _direction = direction;
    _pendingDirection = null;
    _score = 0;
    _isGameOver = false;
    _isPaused = false;
    _food = food ?? _spawnFood();
  }

  TickResult tick() {
    if (_isGameOver || _isPaused) return const TickResult();

    if (_pendingDirection != null) {
      _direction = _pendingDirection!;
      _pendingDirection = null;
    }

    final Point<int> nextHead = _nextHead(_snake.first, _direction);
    final bool ateFood = _food != null && nextHead == _food;
    final List<Point<int>> collisionBody = ateFood
        ? _snake
        : _snake.sublist(0, _snake.length - 1);

    if (!_isInBounds(nextHead) || collisionBody.contains(nextHead)) {
      _isGameOver = true;
      return const TickResult(gameOver: true);
    }

    _snake.insert(0, nextHead);

    if (ateFood) {
      _score += 1;
      _food = _spawnFood();

      if (_food == null) {
        _isGameOver = true;
        return const TickResult(ateFood: true, gameOver: true);
      }

      return const TickResult(ateFood: true);
    }

    _snake.removeLast();
    return const TickResult();
  }

  List<Point<int>> _defaultSnake() {
    final int row = rows ~/ 2;
    final int col = columns ~/ 2;

    return <Point<int>>[
      Point<int>(row, col),
      Point<int>(row, col - 1),
      Point<int>(row, col - 2),
    ];
  }

  Point<int>? _spawnFood() {
    final Set<Point<int>> occupied = _snake.toSet();
    final List<Point<int>> freeCells = <Point<int>>[];

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < columns; col++) {
        final Point<int> cell = Point<int>(row, col);
        if (!occupied.contains(cell)) {
          freeCells.add(cell);
        }
      }
    }

    if (freeCells.isEmpty) return null;
    return freeCells[_random.nextInt(freeCells.length)];
  }

  bool _isInBounds(Point<int> point) =>
      point.x >= 0 && point.x < rows && point.y >= 0 && point.y < columns;

  Point<int> _nextHead(Point<int> head, SnakeDirection direction) {
    switch (direction) {
      case SnakeDirection.up:
        return Point<int>(head.x - 1, head.y);
      case SnakeDirection.right:
        return Point<int>(head.x, head.y + 1);
      case SnakeDirection.down:
        return Point<int>(head.x + 1, head.y);
      case SnakeDirection.left:
        return Point<int>(head.x, head.y - 1);
    }
  }

  bool _areOpposite(SnakeDirection a, SnakeDirection b) {
    return (a == SnakeDirection.up && b == SnakeDirection.down) ||
        (a == SnakeDirection.down && b == SnakeDirection.up) ||
        (a == SnakeDirection.left && b == SnakeDirection.right) ||
        (a == SnakeDirection.right && b == SnakeDirection.left);
  }
}

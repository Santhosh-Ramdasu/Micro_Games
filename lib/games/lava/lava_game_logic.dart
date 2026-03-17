import 'dart:math';

enum LavaDirection { up, right, down, left }

enum LavaPowerUpType { freeze, doubleJump, ghostTrace }

enum LavaTilePhase { safe, warning, danger, gone }

class LavaMoveResult {
  final bool moved;
  final bool usedDoubleJump;
  final LavaPowerUpType? collectedPowerUp;
  final bool won;
  final bool lost;

  const LavaMoveResult({
    required this.moved,
    this.usedDoubleJump = false,
    this.collectedPowerUp,
    this.won = false,
    this.lost = false,
  });

  const LavaMoveResult.blocked() : this(moved: false);
}

class LavaGameLogic {
  LavaGameLogic({this.rows = 8, this.columns = 8, Random? random})
    : assert(rows >= 4),
      assert(columns >= 4),
      _random = random ?? Random() {
    restart();
  }

  static const double _baseDecayPerSecond = 0.5; // Tile gone in 2 seconds.
  static const double _ghostBridgeSeconds = 2.0;
  static const double _powerUpDurationSeconds = 5.0;
  static const double _maxWeightMultiplier = 4.0;

  final int rows;
  final int columns;
  final Random _random;

  late List<List<double>> _durability;
  late List<List<bool>> _isDecaying;

  final Map<Point<int>, LavaPowerUpType> _powerUps =
      <Point<int>, LavaPowerUpType>{};
  final Map<Point<int>, double> _ghostBridges = <Point<int>, double>{};

  late Point<int> _start;
  late Point<int> _goal;
  late Point<int> _player;
  int _score = 0;
  int _doubleJumpCharges = 0;
  double _freezeSecondsLeft = 0;
  double _ghostTraceSecondsLeft = 0;
  double _stillSeconds = 0;
  bool _isGameOver = false;
  bool _isWon = false;
  bool _isPaused = false;
  LavaDirection _facing = LavaDirection.right;

  Point<int> get start => _start;
  Point<int> get goal => _goal;
  Point<int> get player => _player;
  int get score => _score;
  int get doubleJumpCharges => _doubleJumpCharges;
  double get freezeSecondsLeft => _freezeSecondsLeft;
  double get ghostTraceSecondsLeft => _ghostTraceSecondsLeft;
  bool get isGameOver => _isGameOver;
  bool get isWon => _isWon;
  bool get isPaused => _isPaused;
  LavaDirection get facing => _facing;
  Map<Point<int>, LavaPowerUpType> get powerUps =>
      Map<Point<int>, LavaPowerUpType>.unmodifiable(_powerUps);

  void restart({
    Point<int>? start,
    Point<int>? goal,
    Map<Point<int>, LavaPowerUpType>? powerUps,
    Set<Point<int>> collapsedTiles = const <Point<int>>{},
  }) {
    _durability = List<List<double>>.generate(
      rows,
      (_) => List<double>.filled(columns, 1.0),
    );
    _isDecaying = List<List<bool>>.generate(
      rows,
      (_) => List<bool>.filled(columns, false),
    );
    _powerUps.clear();
    _ghostBridges.clear();

    _start = start ?? Point<int>(rows - 1, 0);
    _goal = goal ?? Point<int>(0, columns - 1);
    assert(_isInBounds(_start));
    assert(_isInBounds(_goal));
    assert(_start != _goal);

    _player = _start;
    _score = 0;
    _doubleJumpCharges = 0;
    _freezeSecondsLeft = 0;
    _ghostTraceSecondsLeft = 0;
    _stillSeconds = 0;
    _isGameOver = false;
    _isWon = false;
    _isPaused = false;
    _facing = LavaDirection.right;

    _activateTile(_player);

    for (final Point<int> point in collapsedTiles) {
      if (_isInBounds(point) && point != _start && point != _goal) {
        _durability[point.x][point.y] = 0;
        _isDecaying[point.x][point.y] = false;
      }
    }

    if (powerUps != null) {
      for (final entry in powerUps.entries) {
        if (_isInBounds(entry.key) &&
            entry.key != _start &&
            entry.key != _goal) {
          _powerUps[entry.key] = entry.value;
        }
      }
    } else {
      _placePowerUps();
    }
  }

  void togglePause() {
    if (_isGameOver || _isWon) return;
    _isPaused = !_isPaused;
  }

  LavaMoveResult move(LavaDirection direction) {
    if (_isGameOver || _isWon || _isPaused) {
      return const LavaMoveResult.blocked();
    }

    final Point<int> step = _stepFor(direction);
    final Point<int> target = _player + step;

    if (_canStand(target)) {
      return _completeMove(target, direction: direction);
    }

    if (_doubleJumpCharges > 0) {
      final Point<int> landing = _player + Point<int>(step.x * 2, step.y * 2);
      if (_isInBounds(landing) && !_canStand(target) && _canStand(landing)) {
        _doubleJumpCharges -= 1;
        return _completeMove(
          landing,
          direction: direction,
          usedDoubleJump: true,
        );
      }
    }

    return const LavaMoveResult.blocked();
  }

  void tick(double deltaSeconds) {
    if (deltaSeconds <= 0 || _isGameOver || _isWon || _isPaused) return;

    _freezeSecondsLeft = max(0, _freezeSecondsLeft - deltaSeconds);
    _ghostTraceSecondsLeft = max(0, _ghostTraceSecondsLeft - deltaSeconds);
    _stillSeconds += deltaSeconds;
    _tickGhostBridges(deltaSeconds);

    if (_freezeSecondsLeft <= 0) {
      _tickDecay(deltaSeconds);
    }

    if (!_canStand(_player)) {
      _isGameOver = true;
    }
  }

  LavaTilePhase tilePhaseAt(Point<int> point) {
    final double value = durabilityAt(point);
    if (value <= 0 && !hasGhostBridge(point)) return LavaTilePhase.gone;
    if (value > 0.66) return LavaTilePhase.safe;
    if (value > 0.33) return LavaTilePhase.warning;
    return LavaTilePhase.danger;
  }

  double durabilityAt(Point<int> point) {
    if (!_isInBounds(point)) return 0;
    return _durability[point.x][point.y];
  }

  bool hasGhostBridge(Point<int> point) => _ghostBridges.containsKey(point);

  bool _isInBounds(Point<int> point) =>
      point.x >= 0 && point.x < rows && point.y >= 0 && point.y < columns;

  bool _canStand(Point<int> point) {
    if (!_isInBounds(point)) return false;
    return durabilityAt(point) > 0 || hasGhostBridge(point);
  }

  void _activateTile(Point<int> point) {
    _isDecaying[point.x][point.y] = true;
  }

  void _placePowerUps() {
    final List<LavaPowerUpType> types = <LavaPowerUpType>[
      LavaPowerUpType.freeze,
      LavaPowerUpType.doubleJump,
      LavaPowerUpType.ghostTrace,
    ];
    for (final LavaPowerUpType type in types) {
      final Point<int>? spot = _randomEmptyPoint(excluded: _powerUps.keys);
      if (spot != null) _powerUps[spot] = type;
    }
  }

  Point<int>? _randomEmptyPoint({Iterable<Point<int>> excluded = const []}) {
    final Set<Point<int>> blocked = <Point<int>>{_start, _goal, ...excluded};
    final List<Point<int>> candidates = <Point<int>>[];

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < columns; col++) {
        final Point<int> point = Point<int>(row, col);
        if (!blocked.contains(point)) {
          candidates.add(point);
        }
      }
    }

    if (candidates.isEmpty) return null;
    return candidates[_random.nextInt(candidates.length)];
  }

  LavaMoveResult _completeMove(
    Point<int> next, {
    required LavaDirection direction,
    bool usedDoubleJump = false,
  }) {
    final Point<int> previous = _player;
    _player = next;
    _facing = direction;
    _stillSeconds = 0;
    _score += 1;
    _activateTile(_player);

    if (_ghostTraceSecondsLeft > 0) {
      _ghostBridges[previous] = _ghostBridgeSeconds;
    }

    LavaPowerUpType? collected;
    if (_powerUps.containsKey(_player)) {
      collected = _powerUps.remove(_player);
      _applyPowerUp(collected!);
    }

    if (_player == _goal) {
      _isWon = true;
      return LavaMoveResult(
        moved: true,
        usedDoubleJump: usedDoubleJump,
        collectedPowerUp: collected,
        won: true,
      );
    }

    return LavaMoveResult(
      moved: true,
      usedDoubleJump: usedDoubleJump,
      collectedPowerUp: collected,
    );
  }

  void _applyPowerUp(LavaPowerUpType type) {
    switch (type) {
      case LavaPowerUpType.freeze:
        _freezeSecondsLeft = max(_freezeSecondsLeft, _powerUpDurationSeconds);
        break;
      case LavaPowerUpType.doubleJump:
        _doubleJumpCharges += 1;
        break;
      case LavaPowerUpType.ghostTrace:
        _ghostTraceSecondsLeft = max(
          _ghostTraceSecondsLeft,
          _powerUpDurationSeconds,
        );
        break;
    }
  }

  void _tickGhostBridges(double deltaSeconds) {
    final List<Point<int>> toRemove = <Point<int>>[];
    for (final entry in _ghostBridges.entries) {
      final double remaining = entry.value - deltaSeconds;
      if (remaining <= 0) {
        toRemove.add(entry.key);
      } else {
        _ghostBridges[entry.key] = remaining;
      }
    }
    for (final Point<int> point in toRemove) {
      _ghostBridges.remove(point);
    }
  }

  void _tickDecay(double deltaSeconds) {
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < columns; col++) {
        if (!_isDecaying[row][col]) continue;

        final Point<int> point = Point<int>(row, col);
        double rate = _baseDecayPerSecond;

        if (point == _player) {
          final double multiplier = min(
            _maxWeightMultiplier,
            1 + (_stillSeconds * 1.4),
          );
          rate *= multiplier;
        }

        final double nextValue = max(
          0,
          _durability[row][col] - (rate * deltaSeconds),
        );
        _durability[row][col] = nextValue;
      }
    }
  }

  Point<int> _stepFor(LavaDirection direction) {
    switch (direction) {
      case LavaDirection.up:
        return const Point<int>(-1, 0);
      case LavaDirection.right:
        return const Point<int>(0, 1);
      case LavaDirection.down:
        return const Point<int>(1, 0);
      case LavaDirection.left:
        return const Point<int>(0, -1);
    }
  }
}

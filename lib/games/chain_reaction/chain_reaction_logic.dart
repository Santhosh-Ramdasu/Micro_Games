import 'dart:math';

enum ChainDirection { up, right, down, left }

enum ChainColor { red, amber, green, blue, magenta, cyan }

enum ChainShapeType { circle, square, diamond }

class ChainShape {
  ChainShape({
    required this.id,
    required this.type,
    required this.color,
    required this.x,
    required this.y,
    required this.radius,
    this.vx = 0,
    this.vy = 0,
    this.rotation = 0,
  });

  final int id;
  final ChainShapeType type;
  final ChainColor color;
  double x;
  double y;
  double radius;
  double vx;
  double vy;
  double rotation;

  ChainShape copy() {
    return ChainShape(
      id: id,
      type: type,
      color: color,
      x: x,
      y: y,
      radius: radius,
      vx: vx,
      vy: vy,
      rotation: rotation,
    );
  }
}

class ChainVoidZone {
  ChainVoidZone({required this.x, required this.y, required this.radius});

  final double x;
  final double y;
  final double radius;

  ChainVoidZone copy() => ChainVoidZone(x: x, y: y, radius: radius);
}

class ChainBlackHole {
  ChainBlackHole({
    required this.x,
    required this.y,
    required this.radius,
    required this.strength,
    required this.color,
  });

  final double x;
  final double y;
  final double radius;
  final double strength;
  final ChainColor color;

  ChainBlackHole copy() {
    return ChainBlackHole(
      x: x,
      y: y,
      radius: radius,
      strength: strength,
      color: color,
    );
  }
}

class ChainTrailPoint {
  ChainTrailPoint({required this.x, required this.y, required this.life});

  final double x;
  final double y;
  final double life;
}

class ChainCollisionEvent {
  ChainCollisionEvent({required this.hazard, required this.color});

  final bool hazard;
  final ChainColor color;
}

class ChainReactionLogic {
  ChainReactionLogic({this.level = 14, Random? random})
    : _random = random ?? Random() {
    restart();
  }

  static const double sparkRadius = 0.024;
  static const double exitRadius = 0.05;
  static const double _dragPerSecond = 1.8;
  static const double _baseEnergyDrainPerSecond = 6.2;

  final int level;
  final Random _random;

  final List<ChainShape> _shapes = <ChainShape>[];
  final List<ChainVoidZone> _voidZones = <ChainVoidZone>[];
  final List<ChainBlackHole> _blackHoles = <ChainBlackHole>[];
  final List<ChainTrailPoint> _trail = <ChainTrailPoint>[];

  double _sparkX = 0.52;
  double _sparkY = 0.56;
  double _sparkVx = 0;
  double _sparkVy = 0;
  double _exitX = 0.82;
  double _exitY = 0.24;
  double _energy = 72;
  double _timeRemaining = 45;
  int _score = 0;
  int _safeHits = 0;
  int _hazardHits = 0;
  bool _isPaused = false;
  bool _isWon = false;
  bool _isGameOver = false;
  double _collisionLockSeconds = 0;
  double _flashSeconds = 0;
  ChainCollisionEvent? _lastCollisionEvent;
  ChainColor _sparkColor = ChainColor.blue;

  double get sparkX => _sparkX;
  double get sparkY => _sparkY;
  double get sparkVx => _sparkVx;
  double get sparkVy => _sparkVy;
  ChainColor get sparkColor => _sparkColor;
  double get exitX => _exitX;
  double get exitY => _exitY;
  double get energy => _energy;
  double get timeRemaining => _timeRemaining;
  int get score => _score;
  int get safeHits => _safeHits;
  int get hazardHits => _hazardHits;
  bool get isPaused => _isPaused;
  bool get isWon => _isWon;
  bool get isGameOver => _isGameOver;
  double get flashSeconds => _flashSeconds;
  ChainCollisionEvent? get lastCollisionEvent => _lastCollisionEvent;
  List<ChainShape> get shapes =>
      List<ChainShape>.unmodifiable(_shapes.map((shape) => shape.copy()));
  List<ChainVoidZone> get voidZones =>
      List<ChainVoidZone>.unmodifiable(_voidZones.map((zone) => zone.copy()));
  List<ChainBlackHole> get blackHoles => List<ChainBlackHole>.unmodifiable(
    _blackHoles.map((blackHole) => blackHole.copy()),
  );
  List<ChainTrailPoint> get trail => List<ChainTrailPoint>.unmodifiable(_trail);

  void restart({
    List<ChainShape>? shapes,
    List<ChainVoidZone>? voidZones,
    List<ChainBlackHole>? blackHoles,
    ChainColor sparkColor = ChainColor.blue,
    double sparkX = 0.52,
    double sparkY = 0.56,
    double exitX = 0.82,
    double exitY = 0.24,
    double initialEnergy = 72,
    double initialTime = 45,
  }) {
    _sparkX = sparkX;
    _sparkY = sparkY;
    _sparkVx = 0;
    _sparkVy = 0;
    _sparkColor = sparkColor;
    _exitX = exitX;
    _exitY = exitY;
    _energy = initialEnergy;
    _timeRemaining = initialTime;
    _score = 0;
    _safeHits = 0;
    _hazardHits = 0;
    _isPaused = false;
    _isWon = false;
    _isGameOver = false;
    _collisionLockSeconds = 0;
    _flashSeconds = 0;
    _lastCollisionEvent = null;
    _trail.clear();
    _shapes
      ..clear()
      ..addAll(shapes ?? _defaultShapes());
    _voidZones
      ..clear()
      ..addAll(voidZones ?? _defaultVoidZones());
    _blackHoles
      ..clear()
      ..addAll(blackHoles ?? _defaultBlackHoles());
  }

  void togglePause() {
    if (_isWon || _isGameOver) return;
    _isPaused = !_isPaused;
  }

  void applyDirectionalInput(ChainDirection direction) {
    switch (direction) {
      case ChainDirection.up:
        _sparkVy -= 0.24;
      case ChainDirection.right:
        _sparkVx += 0.24;
      case ChainDirection.down:
        _sparkVy += 0.24;
      case ChainDirection.left:
        _sparkVx -= 0.24;
    }
  }

  void applyImpulse(double dx, double dy) {
    _sparkVx += dx;
    _sparkVy += dy;
  }

  void activateBoost() {
    if (_isPaused || _isGameOver || _isWon) return;
    if (_energy < 8) return;

    final double length = sqrt(_sparkVx * _sparkVx + _sparkVy * _sparkVy);
    if (length < 0.05) {
      _sparkVx += 0.2;
      _sparkVy -= 0.12;
    } else {
      _sparkVx += (_sparkVx / length) * 0.5;
      _sparkVy += (_sparkVy / length) * 0.5;
    }
    _energy = max(0, _energy - 8);
  }

  void tick(double dt) {
    if (dt <= 0 || _isPaused || _isGameOver || _isWon) return;

    double remaining = dt;
    while (remaining > 0 && !_isPaused && !_isGameOver && !_isWon) {
      final double step = min(0.05, remaining);
      _tickStep(step);
      remaining -= step;
    }
  }

  void _tickStep(double dt) {
    _trail.add(ChainTrailPoint(x: _sparkX, y: _sparkY, life: 1));
    _advanceTrail(dt);
    _advanceMovingShapes(dt);
    _applyBlackHolePull(dt);

    _sparkX += _sparkVx * dt;
    _sparkY += _sparkVy * dt;

    final double dragFactor = max(0, 1 - (_dragPerSecond * dt));
    _sparkVx *= dragFactor;
    _sparkVy *= dragFactor;

    _boundSparkToArena();

    _timeRemaining = max(0, _timeRemaining - dt);
    _energy = max(0, _energy - (_baseEnergyDrainPerSecond * dt));

    if (_collisionLockSeconds > 0) {
      _collisionLockSeconds = max(0, _collisionLockSeconds - dt);
    }

    if (_flashSeconds > 0) {
      _flashSeconds = max(0, _flashSeconds - dt);
      if (_flashSeconds == 0) _lastCollisionEvent = null;
    }

    _resolveShapeCollisions();
    _resolveVoidZones();
    _resolveWinCondition();

    if (_timeRemaining <= 0 || _energy <= 0) {
      _isGameOver = true;
    }
  }

  List<ChainShape> _defaultShapes() {
    return <ChainShape>[
      ChainShape(
        id: 1,
        type: ChainShapeType.square,
        color: ChainColor.red,
        x: 0.30,
        y: 0.30,
        radius: 0.095,
        rotation: 0.35,
      ),
      ChainShape(
        id: 2,
        type: ChainShapeType.circle,
        color: ChainColor.amber,
        x: 0.16,
        y: 0.58,
        radius: 0.075,
      ),
      ChainShape(
        id: 3,
        type: ChainShapeType.square,
        color: ChainColor.green,
        x: 0.60,
        y: 0.73,
        radius: 0.095,
        rotation: -0.10,
      ),
      ChainShape(
        id: 4,
        type: ChainShapeType.circle,
        color: ChainColor.red,
        x: 0.55,
        y: 0.14,
        radius: 0.03,
        vx: 0.09,
        vy: 0.05,
      ),
    ];
  }

  List<ChainVoidZone> _defaultVoidZones() {
    return <ChainVoidZone>[ChainVoidZone(x: 0.86, y: 0.93, radius: 0.12)];
  }

  List<ChainBlackHole> _defaultBlackHoles() {
    return <ChainBlackHole>[
      ChainBlackHole(
        x: 0.82,
        y: 0.24,
        radius: 0.11,
        strength: 0.20,
        color: ChainColor.magenta,
      ),
    ];
  }

  void _advanceTrail(double dt) {
    if (_trail.isEmpty) return;
    final List<ChainTrailPoint> next = <ChainTrailPoint>[];
    for (final ChainTrailPoint point in _trail) {
      final double life = point.life - (dt * 1.8);
      if (life > 0) {
        next.add(ChainTrailPoint(x: point.x, y: point.y, life: life));
      }
    }
    _trail
      ..clear()
      ..addAll(next);
  }

  void _advanceMovingShapes(double dt) {
    for (final ChainShape shape in _shapes) {
      if (shape.vx == 0 && shape.vy == 0) continue;

      shape.x += shape.vx * dt;
      shape.y += shape.vy * dt;
      shape.rotation += dt * 1.2;

      if (shape.x < shape.radius) {
        shape.x = shape.radius;
        shape.vx = shape.vx.abs();
      } else if (shape.x > 1 - shape.radius) {
        shape.x = 1 - shape.radius;
        shape.vx = -shape.vx.abs();
      }

      if (shape.y < shape.radius) {
        shape.y = shape.radius;
        shape.vy = shape.vy.abs();
      } else if (shape.y > 1 - shape.radius) {
        shape.y = 1 - shape.radius;
        shape.vy = -shape.vy.abs();
      }
    }
  }

  void _applyBlackHolePull(double dt) {
    for (final ChainBlackHole blackHole in _blackHoles) {
      final double dx = blackHole.x - _sparkX;
      final double dy = blackHole.y - _sparkY;
      final double dist = sqrt((dx * dx) + (dy * dy));
      if (dist <= 0.0001) continue;

      final double maxInfluence = blackHole.radius * 2.7;
      if (dist > maxInfluence) continue;

      double pullStrength = blackHole.strength / ((dist * dist) + 0.02);
      if (_sparkColor == blackHole.color) {
        pullStrength *= 1.5;
      }

      _sparkVx += (dx / dist) * pullStrength * dt;
      _sparkVy += (dy / dist) * pullStrength * dt;
    }
  }

  void _boundSparkToArena() {
    if (_sparkX < sparkRadius) {
      _sparkX = sparkRadius;
      _sparkVx = _sparkVx.abs() * 0.72;
    } else if (_sparkX > 1 - sparkRadius) {
      _sparkX = 1 - sparkRadius;
      _sparkVx = -_sparkVx.abs() * 0.72;
    }

    if (_sparkY < sparkRadius) {
      _sparkY = sparkRadius;
      _sparkVy = _sparkVy.abs() * 0.72;
    } else if (_sparkY > 1 - sparkRadius) {
      _sparkY = 1 - sparkRadius;
      _sparkVy = -_sparkVy.abs() * 0.72;
    }
  }

  void _resolveShapeCollisions() {
    if (_collisionLockSeconds > 0) return;

    for (final ChainShape shape in _shapes) {
      final double dx = _sparkX - shape.x;
      final double dy = _sparkY - shape.y;
      final double dist = sqrt((dx * dx) + (dy * dy));
      final double minDist = sparkRadius + shape.radius;
      if (dist > minDist) continue;

      double nx = dx;
      double ny = dy;
      double nLength = dist;
      if (nLength < 0.001) {
        final double angle = _random.nextDouble() * pi * 2;
        nx = cos(angle);
        ny = sin(angle);
        nLength = 1;
      }
      nx /= nLength;
      ny /= nLength;

      final bool hazard = _sparkColor == shape.color;
      if (hazard) {
        _hazardHits += 1;
        _score = max(0, _score - 8);
        _energy = max(0, _energy - 22);
        _sparkVx = (-_sparkVx * 0.55) + (nx * 0.55);
        _sparkVy = (-_sparkVy * 0.55) + (ny * 0.55);
      } else {
        _safeHits += 1;
        _score += 15;
        _energy = min(100, _energy + 18);
        _sparkColor = shape.color;
        _sparkVx += nx * 0.18;
        _sparkVy += ny * 0.18;
      }

      _collisionLockSeconds = 0.12;
      _flashSeconds = 0.25;
      _lastCollisionEvent = ChainCollisionEvent(
        hazard: hazard,
        color: shape.color,
      );

      final double overlap = minDist - dist;
      if (overlap > 0) {
        _sparkX += nx * overlap;
        _sparkY += ny * overlap;
      }
      return;
    }
  }

  void _resolveVoidZones() {
    for (final ChainVoidZone zone in _voidZones) {
      final double dx = _sparkX - zone.x;
      final double dy = _sparkY - zone.y;
      final double dist = sqrt((dx * dx) + (dy * dy));
      if (dist <= zone.radius + sparkRadius) {
        _isGameOver = true;
        _lastCollisionEvent = ChainCollisionEvent(
          hazard: true,
          color: ChainColor.magenta,
        );
        _flashSeconds = 0.25;
        return;
      }
    }
  }

  void _resolveWinCondition() {
    final double dx = _sparkX - _exitX;
    final double dy = _sparkY - _exitY;
    final double dist = sqrt((dx * dx) + (dy * dy));
    if (dist <= exitRadius) {
      _isWon = true;
      _score += (_energy * 2).round();
      _score += (_timeRemaining * 3).round();
    }
  }
}

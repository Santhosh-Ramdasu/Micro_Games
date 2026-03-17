import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'game_engine.dart';
import 'levels.dart';
import '../../core/ad_manager.dart';
import '../../core/audio_manager.dart';
import '../../core/storage_manager.dart';

class GameScreen extends StatefulWidget {
  final int initialLevelIndex;

  const GameScreen({super.key, this.initialLevelIndex = 0});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final GameEngine _engine = GameEngine();
  final StorageManager _storage = StorageManager();
  final AudioManager _audio = AudioManager();
  late final AdManager _adManager;

  int _highScore = 0;
  bool _isDialogShowing = false;
  late int _currentLevelIndex;

  @override
  void initState() {
    super.initState();
    _currentLevelIndex = widget.initialLevelIndex;
    _adManager = AdManager(onAdLoadedCallback: () => setState(() {}));
    _adManager.loadBannerAd();
    _loadInitialData();

    // Start the level
    _engine.startLevel(campaignLevels[_currentLevelIndex]);
  }

  void _loadInitialData() async {
    _highScore = await _storage.loadHighScore();
    if (mounted) setState(() {});
  }

  // --- VICTORY DIALOG ---
  void _showVictoryDialog() {
    if (_isDialogShowing) return;
    _isDialogShowing = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "🎉 Level Complete!",
          style: TextStyle(color: Colors.greenAccent),
        ),
        content: Text(
          "Goal Met: ${campaignLevels[_currentLevelIndex].objectiveText}",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _isDialogShowing = false;
              Navigator.of(ctx).pop();

              // Save Progress
              int nextLevelIndex = _currentLevelIndex + 1;
              _storage.saveLevelProgress(nextLevelIndex);

              setState(() {
                if (_currentLevelIndex < campaignLevels.length - 1) {
                  _currentLevelIndex++;
                  _engine.startLevel(campaignLevels[_currentLevelIndex]);
                } else {
                  Navigator.pop(context); // Campaign Done
                }
              });
            },
            child: const Text(
              "Next Level ⏩",
              style: TextStyle(color: Colors.blueAccent, fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  // --- GAME OVER DIALOG ---
  void _showGameOverDialog() {
    if (_isDialogShowing) return;
    _isDialogShowing = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Game Over", style: TextStyle(color: Colors.white)),
        content: Text(
          "Score: ${_engine.score}",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _isDialogShowing = false;
              Navigator.of(ctx).pop();
              setState(() {
                _engine.startLevel(campaignLevels[_currentLevelIndex]);
              });
            },
            child: const Text(
              "Try Again",
              style: TextStyle(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleMove(String direction) {
    bool moved = _engine.move(direction); // New move logic

    if (moved) {
      _engine.addRandomTile();

      HapticFeedback.lightImpact();
      _audio.playMergeSound();

      if (_engine.score > _highScore) {
        _highScore = _engine.score;
        _storage.saveHighScore(_highScore);
      }

      setState(() {});

      // --- 1. CHECK VICTORY ---
      if (_engine.checkWin()) {
        // Fixed: No arguments needed
        _showVictoryDialog();
        return;
      }

      // --- 2. THEN CHECK GAME OVER ---
      if (_engine.isGameOver()) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _showGameOverDialog();
        });
      }
    } else {
      if (_engine.isGameOver()) {
        _showGameOverDialog();
      }
    }
  }

  @override
  void dispose() {
    _audio.dispose();
    _adManager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Level currentLevel = campaignLevels[_currentLevelIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: Column(
          children: [
            // Fixed: Use 'objectiveText' instead of 'name'
            Text(
              "Level ${currentLevel.id}: ${currentLevel.objectiveText}",
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            Text(
              "Score: ${_engine.score}",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _engine.startLevel(campaignLevels[_currentLevelIndex]);
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                if (d.primaryVelocity! < 0) _handleMove('left');
                if (d.primaryVelocity! > 0) _handleMove('right');
              },
              onVerticalDragEnd: (d) {
                if (d.primaryVelocity! < 0) _handleMove('up');
                if (d.primaryVelocity! > 0) _handleMove('down');
              },
              child: Container(
                color: Colors.transparent,
                alignment: Alignment.center,
                child: _buildGrid(),
              ),
            ),
          ),
          if (_adManager.isAdLoaded)
            SizedBox(
              height: _adManager.bannerAd!.size.height.toDouble(),
              width: _adManager.bannerAd!.size.width.toDouble(),
              child: AdWidget(ad: _adManager.bannerAd!),
            ),
        ],
      ),
    );
  }

  // --- DYNAMIC GRID BUILDER ---
  Widget _buildGrid() {
    int rows = _engine.rows;
    int cols = _engine.cols;

    double gridSize = 340;
    double spacing = 8.0;
    double tileSize = (gridSize - (spacing * (cols - 1))) / cols;
    double fontSize = cols > 4 ? 16 : 24;

    return Container(
      padding: const EdgeInsets.all(8.0),
      width: gridSize + 16,
      height: (tileSize * rows) + (spacing * (rows - 1)) + 16,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: 1.0,
        ),
        itemCount: rows * cols,
        itemBuilder: (context, index) {
          int r = index ~/ cols;
          int c = index % cols;
          int val = _engine.grid[r][c];

          bool isStar = false;
          if (_engine.currentLevel?.winType == WinType.collector) {
            var star = _engine.currentLevel!.starLocation;
            // Fixed: Null check for star
            if (star != null && star.x == r && star.y == c) isStar = true;
          }

          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: getTileColor(val),
              borderRadius: BorderRadius.circular(8),
              border: isStar ? Border.all(color: Colors.amber, width: 3) : null,
            ),
            child: Center(
              child: val == -1
                  ? const Text("🪨", style: TextStyle(fontSize: 24))
                  : val == -2
                  ? const Icon(Icons.broken_image, color: Colors.brown)
                  : isStar && val == 0
                  ? const Icon(Icons.star_border, color: Colors.white24)
                  : Text(
                      val == 0 ? "" : "$val",
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.bold,
                        color: val < 8 ? Colors.white : Colors.black,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Color getTileColor(int value) {
    if (value == -1) return const Color(0xFF2D2D2D);
    if (value == -2) return const Color(0xFF4E342E);
    switch (value) {
      case 0:
        return Colors.grey[800]!;
      case 2:
        return Colors.blueGrey;
      case 4:
        return Colors.blue;
      case 8:
        return Colors.indigo;
      case 16:
        return Colors.cyanAccent;
      case 32:
        return Colors.greenAccent;
      case 64:
        return Colors.green;
      case 128:
        return Colors.amber;
      case 256:
        return Colors.orange;
      case 512:
        return Colors.deepOrange;
      case 1024:
        return Colors.red;
      case 2048:
        return Colors.purpleAccent;
      default:
        return Colors.purple;
    }
  }
}

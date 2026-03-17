import 'package:flutter/material.dart';
import '../../core/storage_manager.dart';
import 'game_screen.dart';
import 'levels.dart';
import 'level_solver.dart'; // <--- FIXED: Added missing import

class LevelSelectionScreen extends StatefulWidget {
  const LevelSelectionScreen({super.key});

  @override
  State<LevelSelectionScreen> createState() => _LevelSelectionScreenState();
}

class _LevelSelectionScreenState extends State<LevelSelectionScreen> {
  final StorageManager _storage = StorageManager();
  int _unlockedLevelIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  void _loadProgress() async {
    int savedLevel = await _storage.loadLevelProgress();
    setState(() {
      _unlockedLevelIndex = savedLevel;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text(
          "CAMPAIGN MAP",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _loadProgress,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                ),
                itemCount: campaignLevels.length,
                itemBuilder: (context, index) {
                  final level = campaignLevels[index];
                  bool isLocked = index > _unlockedLevelIndex;
                  return _buildLevelButton(context, level, index, isLocked);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelButton(
    BuildContext context,
    Level level,
    int index,
    bool isLocked,
  ) {
    return GestureDetector(
      // --- BOT ANALYSIS (Long Press) ---
      onLongPress: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("🤖 Bot is testing this level...")),
        );
        LevelSolver.testLevel(level).then((winRate) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text("Level ${level.id} Analysis"),
                content: Text("Bot Win Rate: ${winRate.toStringAsFixed(1)}%"),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("OK"),
                  ),
                ],
              ),
            );
          }
        });
      },

      // --------------------------------
      onTap: () {
        if (isLocked) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GameScreen(initialLevelIndex: index),
          ),
        ).then((_) => _loadProgress());
      },
      child: Container(
        decoration: BoxDecoration(
          color: isLocked ? Colors.grey[800] : Colors.blueAccent,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 5,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            isLocked
                ? const Icon(Icons.lock, color: Colors.white38, size: 30)
                : Text(
                    "${level.id}",
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
            const SizedBox(height: 5),
            Text(
              "Level ${level.id}", // FIXED: No longer uses .name
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: isLocked ? Colors.white38 : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

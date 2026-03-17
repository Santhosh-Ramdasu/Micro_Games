import 'package:flutter/material.dart';

import 'games/chain_reaction/chain_reaction_screen.dart';
import 'games/game_1028/level_selection_screen.dart';
import 'games/lava/lava_game_screen.dart';
import 'games/snake/snake_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text(
          'Micro Games',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const SizedBox(height: 8),
            _GameOptionCard(
              title: 'Snake Game',
              subtitle: 'Classic snake: eat food and avoid collisions.',
              icon: Icons.grid_on,
              color: Colors.green,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SnakeScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _GameOptionCard(
              title: '2048 Campaign',
              subtitle: 'Existing game with level-based objectives.',
              icon: Icons.apps,
              color: Colors.blueAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LevelSelectionScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _GameOptionCard(
              title: 'The Floor Is Lava',
              subtitle: 'Isometric survival race with decaying tiles.',
              icon: Icons.local_fire_department,
              color: Colors.orange,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LavaGameScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _GameOptionCard(
              title: 'Chain Reaction',
              subtitle: 'Neon color-collision puzzle with energy and hazards.',
              icon: Icons.bubble_chart,
              color: const Color(0xFFE748FF),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChainReactionScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GameOptionCard extends StatelessWidget {
  const _GameOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.grey[900],
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}

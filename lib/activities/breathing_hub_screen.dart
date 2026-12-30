import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import '../quickaction.dart';
import '../exercise_screen.dart';
import '../core/models/exercise_config.dart';
import '../core/utils/premium_header.dart';
import '../core/theme/animated_gradient_bg.dart';

class BreathingHubScreen extends StatelessWidget {
  const BreathingHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: Stack(
          children: [
            // Massive decorative vector watermark
            Positioned(
              bottom: -40,
              right: -40,
              child: Icon(
                Ionicons.leaf,
                size: 300,
                color: const Color(0xFF3B82F6).withValues(alpha: 0.07),
              ),
            ),
            Column(
              children: [
                const PremiumHeader(title: "Breathing Exercises"),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    children: [
                      QuickActionTile(
                        icon: Ionicons.leaf_outline,
                        title: "Box Breathing",
                        subtitle: "4-4-4-4 technique for instant calm",
                        primaryColor: const Color(0xFF3B82F6),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExerciseScreen(
                                  config: ExerciseConfig.boxBreathing),
                            ),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                      QuickActionTile(
                        icon: Ionicons.water_outline,
                        title: "4-7-8 Breathing",
                        subtitle: "Deep relaxation for better sleep",
                        primaryColor: const Color(0xFF8B5CF6),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExerciseScreen(
                                  config: ExerciseConfig.breathing478),
                            ),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

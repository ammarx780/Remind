import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/screen_header.dart';
import '../quickaction.dart';
import 'games_hub_screen.dart';
import 'breathing_hub_screen.dart';
import 'dass21_screen.dart';
import 'grounding_exercise_screen.dart';
import '../resilience_screen.dart';
import '../core/theme/animated_gradient_bg.dart';

class ActivitiesHubScreen extends StatelessWidget {
  const ActivitiesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // COMPACT PREMIUM HEADER
              const _HubHeader(),

              Expanded(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  children: [
                    const SizedBox(height: 24),
                    _SectionHeader(title: "Activity Categories"),
                    const SizedBox(height: 12),

                    QuickActionTile(
                      title: "Mindful Games",
                      subtitle:
                          "Interactive sessions to enhance focus through play",
                      icon: Ionicons.game_controller_outline,
                      primaryColor: const Color(0xFF8B5CF6),
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GamesHubScreen(),
                            ),
                          ),
                      trailingIcon: Ionicons.chevron_forward_outline,
                    ),
                    QuickActionTile(
                      title: "Breathing Exercises",
                      subtitle: "Guided techniques for immediate stress relief",
                      icon: Ionicons.leaf_outline,
                      primaryColor: const Color(0xFF10B981),
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BreathingHubScreen(),
                            ),
                          ),
                      trailingIcon: Ionicons.chevron_forward_outline,
                    ),
                    QuickActionTile(
                      title: "DASS-21 Assessment",
                      subtitle:
                          "Clinically-validated stress and anxiety screening",
                      icon: Ionicons.fitness_outline,
                      primaryColor: const Color(0xFF6366F1),
                      trailingIcon: Ionicons.play_outline,
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DASS21Screen(),
                            ),
                          ),
                    ),
                    QuickActionTile(
                      title: "Resilience Training",
                      subtitle: "Cognitive reframing to build mental strength",
                      icon: Ionicons.shield_checkmark_outline,
                      primaryColor: const Color(0xFFF59E0B),
                      trailingIcon: Ionicons.play_outline,
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ResilienceScreen(),
                            ),
                          ),
                    ),
                    QuickActionTile(
                      title: "Grounding Exercise",
                      subtitle: "Reconnect with your senses to reduce anxiety",
                      icon: Ionicons.earth_outline,
                      primaryColor: const Color(0xFF0EA5E9),
                      trailingIcon: Ionicons.play_outline,
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GroundingExerciseScreen(),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1C24),
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

class _HubHeader extends StatelessWidget {
  const _HubHeader();

  @override
  Widget build(BuildContext context) {
    return ScreenHeader(
      imagePath: 'assets/images/headers/activities_header.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Activities",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
                letterSpacing: 1.1,
              ),
            ),
            const Text(
              "Wellness Activities",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            // Subtle indicator pill to match Home Screen's time pill height
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 5),
                  Text(
                    "Discover wellness",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

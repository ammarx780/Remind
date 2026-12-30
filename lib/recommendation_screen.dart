import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'quickaction.dart';
import 'resilience_screen.dart';
import 'exercise_screen.dart';
import 'core/models/exercise_config.dart';
import 'activities/dass21_screen.dart';
import 'activities/grounding_exercise_screen.dart';
import 'core/utils/premium_header.dart';

enum StressLevel { low, moderate, high }

class RecommendationScreen extends StatefulWidget {
  final StressLevel initialLevel;
  final void Function(int, String?)? onNavigateToTab;

  const RecommendationScreen({
    super.key,
    this.initialLevel = StressLevel.moderate,
    this.onNavigateToTab,
  });

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  late StressLevel currentLevel;

  final Color primaryBrandColor = const Color(0xFF5B8FD8);
  final Color textPrimary = const Color(0xFF2D3142);

  late Color statusColor;
  late Color darkAccent;
  late Color cardBgStart;
  late Color cardBgEnd;

  late List<Widget> activityWidgets;

  @override
  void initState() {
    super.initState();

    currentLevel = widget.initialLevel;
    statusColor = _getLevelColor();

    final hsl = HSLColor.fromColor(statusColor);

    darkAccent =
        currentLevel == StressLevel.moderate
            ? const Color(0xFFFFD93D)
            : hsl
                .withLightness((hsl.lightness - 0.3).clamp(0.0, 1.0))
                .toColor();

    cardBgStart = hsl.withLightness(0.98).withSaturation(0.1).toColor();
    cardBgEnd = hsl.withLightness(0.95).withSaturation(0.2).toColor();

    activityWidgets = _buildActivityList();
  }

  Color _getLevelColor() {
    switch (currentLevel) {
      case StressLevel.low:
        return const Color(0xFFA8D5BA);
      case StressLevel.high:
        return const Color(0xFFFF6B6B);
      case StressLevel.moderate:
        return const Color(0xFFF2C94C);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final horizontalPadding = media.size.width * 0.06;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          const PremiumHeader(title: 'Personalized Tips'),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                40,
              ),
              children: [
                RepaintBoundary(child: _buildStatusHeader()),
                const SizedBox(height: 36),

                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 24,
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Recommended for You',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                ...activityWidgets,

                const SizedBox(height: 12),

                if (currentLevel != StressLevel.low) _buildWarningBox(),

                const SizedBox(height: 48),

                _buildActionButtons(),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatusHeader() {
    final config =
        {
          StressLevel.low: {
            'label': 'Optimal Calm',
            'icon': Ionicons.sunny,
            'desc':
                "You're in a great headspace. This is the perfect time to build resilience for the days ahead.",
          },
          StressLevel.moderate: {
            'label': 'Mild Tension',
            'icon': Ionicons.partly_sunny,
            'desc':
                "You're feeling some pressure. Small, mindful actions can help you find your balance again.",
          },
          StressLevel.high: {
            'label': 'High Stress',
            'icon': Ionicons.thunderstorm,
            'desc':
                "Your stress levels are elevated. Be kind to yourself—it's okay to slow down and breathe.",
          },
        }[currentLevel]!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cardBgStart, cardBgEnd],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              config['icon'] as IconData,
              size: 44,
              color: darkAccent,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            config['label'] as String,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            config['desc'] as String,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: textPrimary.withValues(alpha: 0.7),
              height: 1.6,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActivityList() {
    final activities =
        {
          StressLevel.low: [
            {
              'title': 'Gratitude Practice',
              'sub': 'Reflect on 3 good things',
              'icon': Ionicons.heart_outline,
              'color': const Color(0xFF10B981),
              'bg': const Color(0xFFECFDF5),
              'action': 'gratitude',
            },
            {
              'title': 'Resilience Training',
              'sub': 'Build your mental resilience',
              'icon': Ionicons.shield_checkmark_outline,
              'color': const Color(0xFF3B82F6),
              'bg': const Color(0xFFEFF6FF),
              'action': 'resilience',
            },
          ],
          StressLevel.moderate: [
            {
              'title': '4-7-8 Breathing',
              'sub': 'Deep relaxation for better sleep',
              'icon': Ionicons.water_outline,
              'color': const Color(0xFF8B5CF6),
              'bg': const Color(0xFFF5F3FF),
              'action': 'breathing_478',
            },
            {
              'title': 'Mindful Journal',
              'sub': 'Clear your mental clutter',
              'icon': Ionicons.book_outline,
              'color': const Color(0xFF5B8FD8),
              'bg': const Color(0xFFEEF4FF),
              'action': 'journal',
            },
          ],
          StressLevel.high: [
            {
              'title': 'Box Breathing',
              'sub': '4-4-4-4 technique for instant calm',
              'icon': Ionicons.leaf_outline,
              'color': const Color(0xFF3B82F6),
              'bg': const Color(0xFFEEF4FF),
              'action': 'box_breathing',
            },
            {
              'title': '5-4-3-2-1 Grounding',
              'sub': 'Reconnect with your surroundings',
              'icon': Ionicons.earth_outline,
              'color': const Color(0xFFF59E0B),
              'bg': const Color(0xFFFFF7ED),
              'action': 'grounding',
            },
            {
              'title': 'AI Companion Chat',
              'sub': 'Immediate support & listening',
              'icon': Ionicons.chatbubble_ellipses_outline,
              'color': const Color(0xFF5B8FD8),
              'bg': const Color(0xFFEEF4FF),
              'action': 'chat',
            },
          ],
        }[currentLevel]!;

    return activities
        .map(
          (act) => QuickActionTile(
            title: act['title'] as String,
            subtitle: act['sub'] as String,
            icon: act['icon'] as IconData,
            primaryColor: act['color'] as Color,
            onTap: () {
              HapticFeedback.lightImpact();
              final action = act['action'] as String;
              if (action == 'journal' || action == 'gratitude') {
                Navigator.pop(context);
                widget.onNavigateToTab?.call(2, action);
              } else if (action == 'resilience') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ResilienceScreen()),
                );
              } else if (action == 'breathing_478') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => const ExerciseScreen(
                          config: ExerciseConfig.breathing478,
                        ),
                  ),
                );
              } else if (action == 'box_breathing') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => const ExerciseScreen(
                          config: ExerciseConfig.boxBreathing,
                        ),
                  ),
                );
              } else if (action == 'grounding') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => const GroundingExerciseScreen(),
                  ),
                );
              } else if (action == 'chat') {
                Navigator.pop(context);
                widget.onNavigateToTab?.call(3, null);
              }
            },
          ),
        )
        .toList();
  }

  Widget _buildWarningBox() {
    final warningBg =
        HSLColor.fromColor(statusColor).withLightness(0.92).toColor();
    final darkWarningText =
        HSLColor.fromColor(statusColor).withLightness(0.2).toColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: warningBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(Ionicons.alert_circle, size: 28, color: statusColor),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              currentLevel == StressLevel.high
                  ? "You're not alone. If things feel too heavy, consider reaching out to a professional."
                  : "Listen to your body. Take a 5-minute break if you feel tension rising.",
              style: TextStyle(
                fontSize: 14,
                color: darkWarningText.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DASS21Screen()),
              );
            },
            icon: const Icon(
              Ionicons.clipboard_outline,
              color: Colors.white,
              size: 20,
            ),
            label: const Text(
              'Take Full DASS-21 Assessment',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBrandColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ),
        if (currentLevel != StressLevel.high) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onNavigateToTab?.call(3, null);
              },
              icon: Icon(
                Ionicons.chatbubble_ellipses_outline,
                color: primaryBrandColor,
                size: 20,
              ),
              label: Text(
                'Talk to AI Support',
                style: TextStyle(
                  color: primaryBrandColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: primaryBrandColor.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: primaryBrandColor.withValues(alpha: 0.05),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

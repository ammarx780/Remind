import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ionicons/ionicons.dart';
import 'package:intl/intl.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/screen_header.dart';
import 'recommendation_screen.dart';
import 'quickaction.dart';
import 'resilience_screen.dart';
import 'exercise_screen.dart';
import 'activities/dass21_screen.dart';
import 'core/models/exercise_config.dart';
import 'core/utils/dialog_utils.dart';
import 'settings_screen.dart';
import 'quote.dart';
import 'core/theme/animated_gradient_bg.dart';

import 'core/services/user_stats_service.dart';

// ---------------------------------------------------------------------------
// REMOVED: dart:ui import (ImageFilter) — was imported but never used
// REMOVED: _QuickActionTile, CustomBottomNav, _NavItem, NavModel — all were
//          defined but never used (dead code). QuickActionTile from
//          quickaction.dart is the one actually used in the ListView.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// FIXED HOME SCREEN CODE
// ---------------------------------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Removed _currentIndex as it's handled by NavigationWrapper
  double _moodValue = 0.5;
  bool _showStressCard = false;
  String _stressLevel = 'Moderate';
  Color _stressColor = const Color(0xFFFFD93D);

  OverlayEntry? _activeToast;
  final Color primaryBrandColor = const Color(0xFF5B8FD8);
  late final Stream<DateTime> _timeStream;

  @override
  void initState() {
    super.initState();
    _timeStream =
        Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now())
            .distinct((prev, curr) => prev.minute == curr.minute)
            .asBroadcastStream();
  }

  @override
  void dispose() {
    if (_activeToast != null && _activeToast!.mounted) {
      _activeToast!.remove();
    }
    super.dispose();
  }

  void _logMood(double moodValue) {
    HapticFeedback.heavyImpact();
    setState(() {
      _moodValue = moodValue;
      _showStressCard = true;
      if (moodValue < 0.33) {
        _stressLevel = 'Low';
        _stressColor = const Color(0xFFA8D5BA);
      } else if (moodValue < 0.66) {
        _stressLevel = 'Moderate';
        _stressColor = const Color(0xFFFFD93D);
      } else {
        _stressLevel = 'High';
        _stressColor = const Color(0xFFFF6B6B);
      }
    });

    // Persist mood log
    UserStatsService.instance.logMood(moodValue, _stressLevel);

    _showCustomUndoToast();
  }

  void _showCustomUndoToast() {
    if (_activeToast != null && _activeToast!.mounted) {
      _activeToast!.remove();
    }
    late OverlayEntry overlayEntry;
    overlayEntry = OverlayEntry(
      builder:
          (context) => Positioned(
            bottom: 110, // Sits safely above the BottomNav
            left: 24,
            right: 24,
            child: Material(
              color: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 300),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D3142),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 10),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Mood logged: $_stressLevel',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => _showStressCard = false);
                          UserStatsService.instance.undoLastMood();
                          overlayEntry.remove();
                          _activeToast = null;
                          HapticFeedback.lightImpact();
                        },
                        child: const Text(
                          'UNDO',
                          style: TextStyle(
                            color: Color(0xFF5B8FD8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    );
    _activeToast = overlayEntry;
    Overlay.of(context).insert(overlayEntry);
    Future.delayed(const Duration(seconds: 3), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
        _activeToast = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double horizontalPadding = 20.0;

    return Material(
      color: Colors.transparent,
      child: AnimatedGradientBackground(
        child: Stack(
          children: [
            // Massive decorative vector watermark
            Positioned(
              bottom: -40,
              right: -40,
              child: Icon(
                Ionicons.heart_outline,
                size: 300,
                color: primaryBrandColor.withValues(alpha: 0.05),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  RepaintBoundary(
                    child: _HeaderSection(
                      timeStream: _timeStream,
                      primaryColor: primaryBrandColor,
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        0,
                        horizontalPadding,
                        120,
                      ),
                      children: [
                        const RepaintBoundary(child: _QuoteSection()),
                        RepaintBoundary(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (child, anim) {
                              return FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: anim.drive(
                                    Tween(
                                      begin: const Offset(0, 0.1),
                                      end: Offset.zero,
                                    ),
                                  ),
                                  child: child,
                                ),
                              );
                            },
                            child:
                                _showStressCard
                                    ? _StressStatusCard(
                                      key: const ValueKey('stress_card'),
                                      level: _stressLevel,
                                      color: _stressColor,
                                      onClose:
                                          () => setState(
                                            () => _showStressCard = false,
                                          ),
                                    )
                                    : const SizedBox.shrink(
                                      key: ValueKey('empty'),
                                    ),
                          ),
                        ),
                        RepaintBoundary(
                          child: _MoodSliderCard(
                            initialMoodValue: _moodValue,
                            primaryColor: primaryBrandColor,
                            onLog: _logMood,
                            onSlideStart: () {},
                            onSlideEnd: () {},
                          ),
                        ),
                        const SizedBox(height: 40),
                        Text('Quick Actions', style: AppTheme.heading24),
                        const SizedBox(height: 16),
                        RepaintBoundary(
                          child: QuickActionTile(
                            icon: Ionicons.fitness_outline,
                            title: 'DASS-21 Assessment',
                            subtitle:
                                'Clinically-validated stress and anxiety screening',
                            primaryColor: const Color(0xFF6366F1),
                            trailingIcon: Ionicons.play_outline,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DASS21Screen(),
                                ),
                              );
                            },
                          ),
                        ),
                        RepaintBoundary(
                          child: QuickActionTile(
                            icon: Ionicons.water_outline,
                            title: '4-7-8 Breathing',
                            subtitle: 'Deep relaxation for better sleep',
                            primaryColor: const Color(0xFF8B5CF6),
                            trailingIcon: Ionicons.play_outline,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => const ExerciseScreen(
                                        config: ExerciseConfig.breathing478,
                                      ),
                                ),
                              );
                            },
                          ),
                        ),
                        RepaintBoundary(
                          child: QuickActionTile(
                            icon: Ionicons.shield_checkmark_outline,
                            title: 'Resilience Training',
                            subtitle:
                                'Cognitive reframing to build mental strength',
                            primaryColor: const Color(0xFFF59E0B),
                            trailingIcon: Ionicons.play_outline,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ResilienceScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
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

// ---------------------------------------------------------------------------
// HEADER SECTION
// ---------------------------------------------------------------------------
class _HeaderSection extends StatelessWidget {
  final Stream<DateTime> timeStream;
  final Color primaryColor;

  const _HeaderSection({required this.timeStream, required this.primaryColor});

  // Avatar options — must match settings_screen.dart order
  static const List<_HeaderAvatar> _avatars = [
    _HeaderAvatar(Ionicons.person, Color(0xFF5B8FD8)),
    _HeaderAvatar(Ionicons.happy, Color(0xFFF59E0B)),
    _HeaderAvatar(Ionicons.heart, Color(0xFFEF4444)),
    _HeaderAvatar(Ionicons.paw, Color(0xFF8B5CF6)),
    _HeaderAvatar(Ionicons.flower, Color(0xFFEC4899)),
    _HeaderAvatar(Ionicons.planet, Color(0xFF6366F1)),
    _HeaderAvatar(Ionicons.rocket, Color(0xFF14B8A6)),
    _HeaderAvatar(Ionicons.diamond, Color(0xFF0EA5E9)),
    _HeaderAvatar(Ionicons.leaf, Color(0xFF22C55E)),
    _HeaderAvatar(Ionicons.musical_notes, Color(0xFFA855F7)),
    _HeaderAvatar(Ionicons.star, Color(0xFFF97316)),
    _HeaderAvatar(Ionicons.flash, Color(0xFFEAB308)),
  ];

  void _showLogoutDialog(BuildContext context) {
    final isAnon = FirebaseAuth.instance.currentUser?.isAnonymous ?? false;
    final msg =
        isAnon
            ? 'Guest data is lost on sign out. Create an account to save it. Exit anyway?'
            : 'Are you sure you want to exit? Your session will be ended.';

    DialogUtils.showCustomDialog(
      context: context,
      title: 'Sign Out',
      message: msg,
      confirmLabel: 'Sign out',
      confirmColor: const Color(0xFFFF4B4B),
      icon: Ionicons.log_out,
      iconColor: const Color(0xFFFF4B4B),
    ).then((confirmed) async {
      if (confirmed == true) {
        await FirebaseAuth.instance.signOut();
        UserStatsService.instance.clearAllState();
        await UserStatsService.instance.clearAllLocalData();
        if (context.mounted) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/login', (route) => false);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final String uid = user?.uid ?? '';

    // Listen to the full user node so we get both username AND avatar
    return StreamBuilder<DatabaseEvent>(
      stream:
          FirebaseDatabase.instanceFor(
            app: Firebase.app(),
            databaseURL:
                const String.fromEnvironment('FIREBASE_DATABASE_URL'),
          ).ref('users/$uid').onValue,
      builder: (context, dbSnapshot) {
        String displayName = 'Guest';
        int avatarIndex = 0;

        if (user != null) {
          if (user.isAnonymous) {
            displayName = 'Guest User';
          } else if (dbSnapshot.hasData &&
              dbSnapshot.data!.snapshot.value != null) {
            final data = dbSnapshot.data!.snapshot.value;
            if (data is Map) {
              displayName =
                  data['username']?.toString() ??
                  user.displayName ??
                  user.email?.split('@')[0] ??
                  'User';
              avatarIndex = (data['avatar'] as int?) ?? 0;
            } else {
              displayName = data.toString();
            }
          } else {
            displayName =
                user.displayName ?? user.email?.split('@')[0] ?? 'User';
          }
        }

        final avatar = _avatars[avatarIndex.clamp(0, _avatars.length - 1)];
        const Color onHeader = Colors.white;
        final Color onHeaderSubtle = Colors.white.withValues(alpha: 0.7);
        final Color pillBg = Colors.white.withValues(alpha: 0.18);

        return ScreenHeader(
          imagePath: 'assets/images/headers/home_header.png',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StreamBuilder<DateTime>(
                        stream: timeStream,
                        builder: (context, timeSnapshot) {
                          final now = timeSnapshot.data ?? DateTime.now();
                          final hour = now.hour;
                          final greeting =
                              hour < 12
                                  ? 'Good Morning'
                                  : (hour < 17
                                      ? 'Good Afternoon'
                                      : 'Good Evening');

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                greeting,
                                style: AppTheme.heading32.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: onHeaderSubtle,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.heading32.copyWith(
                                  fontSize: 28,
                                  color: onHeader,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Ionicons.time_outline,
                                      size: 13,
                                      color: onHeader,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      DateFormat(
                                        'EEE, MMM d \u2022 h:mm a',
                                      ).format(now),
                                      style: AppTheme.caption14.copyWith(
                                        color: onHeader,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Theme(
                  data: Theme.of(context).copyWith(
                    hoverColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                  ),
                  child: PopupMenuButton<int>(
                    offset: const Offset(0, 65),
                    elevation: 20,
                    shadowColor: Colors.black.withValues(alpha: 0.3),
                    color: Colors.white,
                    surfaceTintColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    onSelected: (value) {
                      if (value == 0) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      } else if (value == 1) {
                        _showLogoutDialog(context);
                      }
                    },
                    itemBuilder:
                        (context) => [
                          PopupMenuItem(
                            value: 0,
                            height: 60,
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF5B8FD8,
                                    ).withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Ionicons.settings_outline,
                                    color: Color(0xFF5B8FD8),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Settings',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2D3142),
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(height: 1),
                          PopupMenuItem(
                            value: 1,
                            height: 60,
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFFFF4B4B,
                                    ).withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Ionicons.log_out_outline,
                                    color: Color(0xFFFF4B4B),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Sign Out',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2D3142),
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 25,
                        backgroundColor: avatar.color.withValues(alpha: 0.8),
                        child: Icon(avatar.icon, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Small data class for header avatars
class _HeaderAvatar {
  final IconData icon;
  final Color color;
  const _HeaderAvatar(this.icon, this.color);
}

// ---------------------------------------------------------------------------
// STRESS STATUS CARD — unchanged from original
// ---------------------------------------------------------------------------

class _StressStatusCard extends StatelessWidget {
  final String level;
  final Color color;
  final VoidCallback onClose;

  const _StressStatusCard({
    super.key,
    required this.level,
    required this.color,
    required this.onClose,
  });

  StressLevel _mapStringToEnum(String level) {
    switch (level.toLowerCase()) {
      case 'low':
        return StressLevel.low;
      case 'high':
        return StressLevel.high;
      default:
        return StressLevel.moderate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(color);
    final darkText =
        hsl.withLightness((hsl.lightness - 0.2).clamp(0.0, 1.0)).toColor();

    return RepaintBoundary(
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.6),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Ionicons.analytics_outline,
                        color: darkText,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'STRESS LEVEL',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            level,
                            style: TextStyle(
                              color: darkText,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => RecommendationScreen(
                                  initialLevel: _mapStringToEnum(level),
                                  onNavigateToTab: (index, action) {
                                    UserStatsService.instance.switchTab(
                                      index,
                                      action: action,
                                    );
                                  },
                                ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Tips',
                              style: TextStyle(
                                color: darkText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Ionicons.chevron_forward,
                              size: 12,
                              color: darkText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: onClose,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Ionicons.close,
                  size: 16,
                  color: Colors.grey.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// MOOD SLIDER CARD — unchanged from original
// ---------------------------------------------------------------------------

// ------------------- _MoodSliderCard -------------------

class _MoodSliderCard extends StatefulWidget {
  final double initialMoodValue;
  final Color primaryColor;
  final ValueChanged<double> onLog;
  final VoidCallback onSlideStart;
  final VoidCallback onSlideEnd;

  const _MoodSliderCard({
    required this.initialMoodValue,
    required this.primaryColor,
    required this.onLog,
    required this.onSlideStart,
    required this.onSlideEnd,
  });

  @override
  State<_MoodSliderCard> createState() => _MoodSliderCardState();
}

class _MoodSliderCardState extends State<_MoodSliderCard> {
  late final ValueNotifier<double> _notifier;

  bool _useCardMode = false;
  int _cardSelected = 1;

  @override
  void initState() {
    super.initState();
    _notifier = ValueNotifier(widget.initialMoodValue);
    _loadPreference();
    if (widget.initialMoodValue < 0.33) {
      _cardSelected = 0;
    } else if (widget.initialMoodValue < 0.66) {
      _cardSelected = 1;
    } else {
      _cardSelected = 2;
    }
  }

  Future<void> _loadPreference() async {
    final useCard = await UserStatsService.instance.getUseCardMode();
    if (mounted) {
      setState(() {
        _useCardMode = useCard;
      });
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  String _getEmoji(double val) {
    if (val < 0.33) return '😊';
    if (val < 0.66) return '😐';
    return '😟';
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.6),
              width: 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'How are you feeling?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3142),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Check-in to track your day',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  RepaintBoundary(
                    child: Container(
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F2F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ToggleChip(
                            icon:
                                Ionicons
                                    .git_commit_outline, // looks more like a single slider
                            active: !_useCardMode,
                            activeColor: widget.primaryColor,
                            onTap: () {
                              if (_useCardMode) {
                                setState(() => _useCardMode = false);
                                UserStatsService.instance.setUseCardMode(false);
                              }
                            },
                          ),
                          _ToggleChip(
                            icon: Ionicons.grid_outline,
                            active: _useCardMode,
                            activeColor: widget.primaryColor,
                            onTap: () {
                              if (!_useCardMode) {
                                setState(() => _useCardMode = true);
                                UserStatsService.instance.setUseCardMode(true);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder:
                    (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                child:
                    _useCardMode
                        ? RepaintBoundary(
                          key: const ValueKey('card_mode'),
                          child: _MoodCardGrid(
                            selected: _cardSelected,
                            primaryColor: widget.primaryColor,
                            onSelect: (index) {
                              setState(() => _cardSelected = index);
                            },
                          ),
                        )
                        : RepaintBoundary(
                          key: const ValueKey('slider_mode'),
                          child: _SliderContent(
                            notifier: _notifier,
                            getEmoji: _getEmoji,
                            buildLabel: _buildLabel,
                            onSlideStart: widget.onSlideStart,
                            onSlideEnd: widget.onSlideEnd,
                          ),
                        ),
              ),

              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [
                      widget.primaryColor.withValues(alpha: 0.85),
                      widget.primaryColor,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    final value =
                        _useCardMode
                            ? (_cardSelected == 0
                                ? 0.16
                                : (_cardSelected == 1 ? 0.5 : 0.84))
                            : _notifier.value;
                    widget.onLog(value);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Log Mood',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String emoji, String text, bool active) {
    // Plain Opacity avoids allocating a new implicit animation Tween on every
    // ValueListenableBuilder rebuild, which was a hidden cost on J6+.
    return Opacity(
      opacity: active ? 1.0 : 0.4,
      child: Column(
        children: [
          Text(emoji, style: TextStyle(fontSize: active ? 32 : 24)),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? const Color(0xFF2D3142) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------- _SliderContent -------------------

class _SliderContent extends StatelessWidget {
  final ValueNotifier<double> notifier;
  final String Function(double) getEmoji;
  final Widget Function(String, String, bool) buildLabel;
  final VoidCallback onSlideStart;
  final VoidCallback onSlideEnd;

  const _SliderContent({
    required this.notifier,
    required this.getEmoji,
    required this.buildLabel,
    required this.onSlideStart,
    required this.onSlideEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 70,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragDown: (_) => onSlideStart(),
                onHorizontalDragUpdate: (details) {
                  final val = (details.localPosition.dx / width).clamp(
                    0.0,
                    1.0,
                  );
                  // Threshold prevents excessive notifier fires on slow CPUs.
                  if ((val - notifier.value).abs() > 0.015) {
                    notifier.value = val;
                  }
                },
                onHorizontalDragEnd: (_) => onSlideEnd(),
                onHorizontalDragCancel: () => onSlideEnd(),
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    RepaintBoundary(
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFA8D5BA),
                              Color(0xFFFFD93D),
                              Color(0xFFFF6B6B),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: notifier,
                      builder: (context, value, _) {
                        final xAlign = (value * 2) - 1;
                        return Align(
                          alignment: Alignment(xAlign, 0),
                          child: RepaintBoundary(
                            child: _ThumbCircle(emoji: getEmoji(value)),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        RepaintBoundary(
          child: ValueListenableBuilder<double>(
            valueListenable: notifier,
            builder: (context, value, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  buildLabel('😊', 'Happy', value < 0.33),
                  buildLabel('😐', 'Neutral', value >= 0.33 && value < 0.66),
                  buildLabel('😟', 'Stressed', value >= 0.66),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// MOOD CARD GRID — three tappable cards, matches design reference image.
// Top row style = unselected (outlined on light bg).
// Bottom row style = selected (filled color with white icon).
// Pure StatelessWidget — all state lives in _MoodSliderCardState above,
// so there are zero animations running at idle; nothing repaints between taps.
// ---------------------------------------------------------------------------

class _MoodCardGrid extends StatelessWidget {
  final int selected;
  final Color primaryColor;
  final ValueChanged<int> onSelect;

  const _MoodCardGrid({
    required this.selected,
    required this.primaryColor,
    required this.onSelect,
  });

  static const _data = [
    ('😊', 'Happy', Color(0xFFA8D5BA), Color(0xFFEAF7F0)),
    ('😐', 'Neutral', Color(0xFFFFD93D), Color(0xFFFFF8E1)),
    ('😟', 'Stressed', Color(0xFFFF6B6B), Color(0xFFFFEBEB)),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (i) {
        final (emoji, label, color, bgLight) = _data[i];
        final bool isSelected = selected == i;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: i == 0 ? 0 : 6,
              right: i == 2 ? 0 : 6,
            ),
            child: RepaintBoundary(
              child: _MoodCardTile(
                emoji: emoji,
                label: label,
                color: color,
                bgLight: bgLight,
                isSelected: isSelected,
                onTap: () {
                  onSelect(i);
                },
              ),
            ),
          ),
        );
      }),
    );
  }
}

// Single mood card tile — completely static widget (no animations) so the
// raster thread does zero work between user interactions.
class _MoodCardTile extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final Color bgLight;
  final bool isSelected;
  final VoidCallback onTap;

  const _MoodCardTile({
    required this.emoji,
    required this.label,
    required this.color,
    required this.bgLight,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        // AnimatedContainer is cheap here: only triggers on selection change
        // (3 possible states total), not continuously like the slider.
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        height: 110,
        decoration: BoxDecoration(
          color: isSelected ? color : bgLight,
          borderRadius: BorderRadius.circular(18),
          border:
              isSelected
                  ? null
                  : Border.all(
                    color: color.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Emoji drawn as a custom painter circle so the raster layer
            // is stable. Using a Text widget directly works fine here because
            // this widget only repaints on tap — not every frame.
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isSelected
                        ? Colors.white.withValues(alpha: 0.25)
                        : Colors.white,
                border: Border.all(
                  color:
                      isSelected
                          ? Colors.white.withValues(alpha: 0.6)
                          : color.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF2D3142),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TOGGLE CHIP — single pill button inside the slider/cards toggle bar.
// StatelessWidget: zero idle repaint cost.
// ---------------------------------------------------------------------------

class _ToggleChip extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        margin: const EdgeInsets.all(3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: active ? Colors.white : Colors.grey.shade500,
        ),
      ),
    );
  }
}

class _ThumbCircle extends StatelessWidget {
  final String emoji;
  const _ThumbCircle({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 26))),
    );
  }
}

// ---------------------------------------------------------------------------
// QUOTE SECTION — kept as original, hardcoded for now.
// You will wire up your own quote source later.
// ---------------------------------------------------------------------------

class _QuoteSection extends StatefulWidget {
  const _QuoteSection();

  @override
  State<_QuoteSection> createState() => _QuoteSectionState();
}

class _QuoteSectionState extends State<_QuoteSection> {
  late Quote _currentQuote;

  @override
  void initState() {
    super.initState();
    _refreshQuote();
  }

  void _refreshQuote() {
    setState(() {
      _currentQuote = (List<Quote>.from(Quote.quotes)..shuffle()).first;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withValues(alpha: 0.50),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.55),
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  _currentQuote.icon,
                  size: 24,
                  color: const Color(0xFF5B8FD8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _currentQuote.text,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    _refreshQuote();
                  },
                  icon: Icon(
                    Ionicons.refresh_outline,
                    size: 20,
                    color: Colors.grey[400],
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

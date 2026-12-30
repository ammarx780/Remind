  import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';
import 'journalngratitude.dart';
import 'core/theme/app_theme.dart';
import 'activities/activities_hub_screen.dart';
import 'progress_screen.dart';
import 'chatbot.dart';
import 'core/services/user_stats_service.dart';
import 'core/services/breathing_stats_service.dart';
import 'services/analytics_service.dart';

class NavigationWrapper extends StatefulWidget {
  const NavigationWrapper({super.key});

  @override
  State<NavigationWrapper> createState() => _NavigationWrapperState();
}

class _NavigationWrapperState extends State<NavigationWrapper> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Build each page exactly once and cache it forever.
  // Pages are only created when first visited.
  final Map<int, Widget> _pageCache = {};

  // Tracks which tabs have been built so we can lazily initialise them.
  late final Set<int> _visitedTabs = {
    0,
    UserStatsService.instance.currentTab,
  };

  Widget _buildPageForIndex(int index) {
    switch (index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const ActivitiesHubScreen();
      case 2:
        return const JournalScreen();
      case 3:
        return const ChatScreen();
      case 4:
        return const ProgressScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _getPage(int index) =>
      _pageCache.putIfAbsent(index, () => _buildPageForIndex(index));

  @override
  void initState() {
    super.initState();
    _runMigration();
  }

  /// Migrate any locally-stored (anonymous) data to Firebase once the user
  /// is logged in.  Safe to call on every launch.
  Future<void> _runMigration() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    await Future.wait([
      UserStatsService.instance.migrateLocalDataToFirebase(),
      AnalyticsService.migrateLocalDataToFirebase(),
      BreathingStatsService.migrateLocalDataToFirebase(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder scopes rebuilds to ONLY this widget whenever
    // UserStatsService notifies. The pages inside the IndexedStack are
    // pre-built and cached — they are NOT rebuilt here.
    return ListenableBuilder(
      listenable: UserStatsService.instance,
      builder: (context, _) {
        final service = UserStatsService.instance;
        final currentIndex = service.currentTab;
        final bool isChatTab = currentIndex == 3;
        final bool isPrivateMode = service.isChatPrivateMode;

        // Ensure newly-selected tab is in the visited set.
        _visitedTabs.add(currentIndex);

        final Color bottomNavBg =
            (isChatTab && isPrivateMode)
                ? const Color(0xFF242731)
                : Colors.white;

        return Scaffold(
          key: _scaffoldKey,
          extendBody: true,
          drawer: isChatTab ? const ChatHistoryDrawer() : null,
          body: IndexedStack(
            index: currentIndex,
            // Unvisited tabs stay as lightweight SizedBox until first tapped.
            children: List.generate(5, (i) {
              if (!_visitedTabs.contains(i)) return const SizedBox.shrink();
              return _getPage(i);
            }),
          ),
          bottomNavigationBar: _BottomNav(
            currentIndex: currentIndex,
            primaryColor: AppTheme.primaryBlue,
            backgroundColor: bottomNavBg,
            onTap: (index) {
              _visitedTabs.add(index);
              service.switchTab(index);
              if (index != 3) {
                service.setChatPrivateMode(false);
              }
            },
          ),
        );
      },
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final Color primaryColor;
  final ValueChanged<int> onTap;
  final Color? backgroundColor;

  const _BottomNav({
    required this.currentIndex,
    required this.primaryColor,
    required this.onTap,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    const iconData = [
      [Ionicons.home_outline, Ionicons.home],
      [Ionicons.heart_outline, Ionicons.heart],
      [Ionicons.book_outline, Ionicons.book],
      [Ionicons.chatbubbles_outline, Ionicons.chatbubbles],
      [Ionicons.stats_chart_outline, Ionicons.stats_chart],
    ];
    const labels = ['Home', 'Activities', 'Journal', 'Chat', 'Progress'];
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isDark = (backgroundColor ?? Colors.white).computeLuminance() < 0.5;
    
    final bgColor = isDark 
        ? const Color(0xFF242731).withValues(alpha: 0.85)
        : Colors.white.withValues(alpha: 0.85);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              top: BorderSide(
                color: isDark ? Colors.white12 : Colors.white.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
          ),
          padding: EdgeInsets.fromLTRB(8, 0, 8, 8 + bottomInset),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(5, (i) {
              final selected = currentIndex == i;
              final itemColor = selected
                  ? primaryColor
                  : (isDark ? Colors.white60 : const Color(0xFF94A3B8));

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTap(i);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 3,
                        width: selected ? 28 : 0,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Icon(
                        selected ? iconData[i][1] : iconData[i][0],
                        color: itemColor,
                        size: selected ? 24 : 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        labels[i],
                        style: TextStyle(
                          color: itemColor,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 11,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

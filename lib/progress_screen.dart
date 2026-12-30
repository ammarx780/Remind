import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/screen_header.dart';
import 'core/services/user_stats_service.dart';
import 'services/analytics_service.dart';
import 'activities/dass21_screen.dart';
import 'login_signup_screen.dart';
import 'core/theme/animated_gradient_bg.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PROGRESS SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _isLoading = true;
  bool _isAnonymous = false;

  List<Map<String, dynamic>> _moodLogs = [];
  List<Map<String, dynamic>> _dassResults = [];
  List<ActivitySession> _sessions = [];
  int _journalCount = 0;
  String _topReliever = "";

  @override
  void initState() {
    super.initState();
    _loadAll();
    UserStatsService.instance.addListener(_loadAll);
  }

  @override
  void dispose() {
    UserStatsService.instance.removeListener(_loadAll);
    super.dispose();
  }

  Future<void> _loadAll() async {
    final user = FirebaseAuth.instance.currentUser;
    final anon = user == null || user.isAnonymous;

    final moodLogs = await UserStatsService.instance.getMoodLogs();
    final dassResults = await UserStatsService.instance.getDassResults();
    final journals = await UserStatsService.instance.getJournalCount();
    final sessions = await AnalyticsService.getSessions();
    final topReliever = await AnalyticsService.getTopReliever();

    if (mounted) {
      setState(() {
        _isAnonymous = anon;
        _moodLogs = moodLogs;
        _dassResults = dassResults;
        _sessions = sessions;
        _journalCount = journals;
        _topReliever = topReliever;
        _isLoading = false;
      });
    }
  }

  bool get _hasAnyData =>
      _moodLogs.isNotEmpty ||
      _dassResults.isNotEmpty ||
      _sessions.isNotEmpty ||
      _journalCount > 0;

  // --- Assessment Getters ---

  int _mapToAssessmentValue(double rawValue) {
    if (rawValue < 0.33) return 1;
    if (rawValue < 0.66) return 0;
    return -1;
  }

  String _getMoodLabel(double avg) {
    if (avg >= 0.25) return "Happy";
    if (avg > -0.25) return "Neutral";
    return "Sad";
  }

  String? get _todayAverageDisplay {
    final now = DateTime.now();
    final logsToday =
        _moodLogs.where((log) {
          final dt = DateTime.parse(log['timestamp'] as String);
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        }).toList();

    if (logsToday.length < 2) return null;

    double sum = 0;
    for (var log in logsToday) {
      sum += _mapToAssessmentValue((log['value'] as num).toDouble());
    }
    return _getMoodLabel(sum / logsToday.length);
  }

  bool get _hasWeekOfData {
    if (_moodLogs.isEmpty) return false;
    final firstLog = DateTime.parse(_moodLogs.first['timestamp'] as String);
    final now = DateTime.now();
    final firstLogDate = DateTime(firstLog.year, firstLog.month, firstLog.day);
    final todayDate = DateTime(now.year, now.month, now.day);
    return todayDate.difference(firstLogDate).inDays >= 7;
  }

  int get _daysLoggedCount {
    final Set<String> days = {};
    final now = DateTime.now();
    for (var log in _moodLogs) {
      final dt = DateTime.parse(log['timestamp'] as String);
      if (now.difference(dt).inDays < 7) {
        days.add("${dt.year}-${dt.month}-${dt.day}");
      }
    }
    return days.length;
  }

  int get _logsCountLast7Days {
    int count = 0;
    final now = DateTime.now();
    for (var log in _moodLogs) {
      final dt = DateTime.parse(log['timestamp'] as String);
      if (now.difference(dt).inDays < 7) count++;
    }
    return count;
  }

  double get _weeklyMoodIndex {
    final Map<String, List<int>> groupedLogs = {};
    final now = DateTime.now();

    for (var log in _moodLogs) {
      final dt = DateTime.parse(log['timestamp'] as String);
      if (now.difference(dt).inDays < 7) {
        final dateKey = "${dt.year}-${dt.month}-${dt.day}";
        final val = _mapToAssessmentValue((log['value'] as num).toDouble());
        groupedLogs.putIfAbsent(dateKey, () => []).add(val);
      }
    }

    if (groupedLogs.isEmpty) return 0;

    double sumOfDailyAverages = 0;
    groupedLogs.forEach((date, values) {
      final sum = values.reduce((a, b) => a + b);
      sumOfDailyAverages += sum / values.length;
    });

    return sumOfDailyAverages / groupedLogs.length; // Average of active days
  }

  // Real streak from actual mood logs + sessions
  int get _currentStreak {
    final timestamps = [
      ..._moodLogs.map((e) => e['timestamp'] as String),
      ..._sessions.map((s) => s.timestamp.toIso8601String()),
    ];
    if (timestamps.isEmpty) return 0;

    final days =
        timestamps
            .map((t) {
              final d = DateTime.parse(t);
              return DateTime(d.year, d.month, d.day);
            })
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));

    int streak = 0;
    DateTime check = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    // If no activity today, allow streak to continue from yesterday
    if (days.isNotEmpty && days.first != check) {
      final yesterday = check.subtract(const Duration(days: 1));
      if (days.first == yesterday) {
        check = yesterday;
      }
    }

    for (final d in days) {
      if (d == check) {
        streak++;
        check = check.subtract(const Duration(days: 1));
      } else if (d.isAfter(check)) {
        continue; // Multiple activities in one day
      } else {
        break;
      }
    }
    return streak;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryBlue),
        ),
      );
    }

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
                Ionicons.stats_chart_outline,
                size: 300,
                color: AppTheme.primaryBlue.withValues(alpha: 0.05),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _ProgressHeader(
                    streak: _currentStreak,
                    isAnonymous: _isAnonymous,
                    todayAverageDisplay: _todayAverageDisplay,
                  ),
                  Expanded(
                    child: _hasAnyData ? _buildContent() : _buildEmptyState(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // EMPTY STATE
  // ─────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Ionicons.stats_chart_outline,
                size: 56,
                color: AppTheme.primaryBlue.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Nothing tracked yet",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Log your mood on the Home tab, take a DASS-21 from Activities, or write a journal entry to start seeing your progress.",
              textAlign: TextAlign.center,
              style: AppTheme.body16.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // MAIN SCROLLABLE CONTENT
  // ─────────────────────────────────────────────────────────────
  Widget _buildContent() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
      children: [
        _buildStatsSummary(),
        const SizedBox(height: 20),

        if (_topReliever.isNotEmpty && _sessions.isNotEmpty) ...[
          _buildInsightCard(),
          const SizedBox(height: 20),
        ],

        if (_moodLogs.isNotEmpty) ...[
          _buildWeeklyAssessmentCard(),
          const SizedBox(height: 20),
          _buildMoodTrendsCard(),
          const SizedBox(height: 20),
        ],

        _buildDassSection(),
        const SizedBox(height: 20),

        if (_sessions.isNotEmpty) _buildActivityCard(),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // STATS ROW — real counts only
  // ─────────────────────────────────────────────────────────────
  Widget _buildStatsSummary() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              icon: Ionicons.happy_outline,
              value: "${_moodLogs.length}",
              label: "Mood\nLogs",
              iconColor: const Color(0xFFF59E0B),
              bgColor: const Color(0xFFFEF3C7),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: Ionicons.clipboard_outline,
              value: "${_dassResults.length}",
              label: "Assessments",
              iconColor: AppTheme.primaryBlue,
              bgColor: const Color(0xFFDBEAFE),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: Ionicons.book_outline,
              value: "$_journalCount",
              label: "Journal\nEntries",
              iconColor: const Color(0xFFA855F7),
              bgColor: const Color(0xFFF3E8FF),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // INSIGHT CARD — top reliever from real session data
  // ─────────────────────────────────────────────────────────────
  Widget _buildInsightCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Ionicons.bulb_outline,
              color: AppTheme.primaryBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Your Top Stress Reliever",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _topReliever,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF1E3A8A),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // WEEKLY STRESS ASSESSMENT CARD
  // ─────────────────────────────────────────────────────────────
  Widget _buildWeeklyAssessmentCard() {
    if (!_hasWeekOfData) {
      return _SectionCard(
        title: "Weekly Stress Index",
        subtitle: "Awaits 7 days of app usage",
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Ionicons.lock_closed_outline,
                    color: AppTheme.textSecondary,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "You will see your weekly average after logging your mood for a week.",
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    String level;
    String description;
    Color color;
    Color bg;
    List<Map<String, dynamic>> suggestions = [];
    final double index = _weeklyMoodIndex;

    if (index >= 0.25) {
      level = "Low Stress";
      description =
          "You've been maintaining a balanced and positive mood lately. Great job!";
      color = const Color(0xFF059669);
      bg = const Color(0xFFD1FAE5);
    } else if (index > -0.25) {
      level = "Moderate Stress";
      description =
          "You're experiencing occasional stress. Some mindfulness might help.";
      color = const Color(0xFFD97706);
      bg = const Color(0xFFFEF3C7);
      suggestions = [
        {
          'title': 'Breathing Exercise',
          'icon': Ionicons.water_outline,
          'tab': 1,
        },
        {'title': 'Mindfulness', 'icon': Ionicons.leaf_outline, 'tab': 1},
      ];
    } else {
      level = "High Stress";
      description =
          "You've been under frequent distress. We recommend focusing on relaxation and self-care.";
      color = const Color(0xFFDC2626);
      bg = const Color(0xFFFEE2E2);
      suggestions = [
        {'title': 'Journaling', 'icon': Ionicons.book_outline, 'tab': 2},
        {'title': 'Gratitude', 'icon': Ionicons.heart_outline, 'tab': 2},
        {'title': 'Relaxation', 'icon': Ionicons.sunny_outline, 'tab': 1},
      ];
    }

    return _SectionCard(
      title: "Weekly Stress Index",
      subtitle:
          "Based on $_logsCountLast7Days logs across $_daysLoggedCount days",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      _getMoodLabel(index),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "AVERAGE",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.black45,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              "Recommended for you:",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final s = suggestions[index];
                  return GestureDetector(
                    onTap: () {
                      UserStatsService.instance.switchTab(s['tab'] as int);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.borderGrey.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            s['icon'] as IconData,
                            size: 16,
                            color: AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s['title'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // MOOD TRENDS CHART
  // ─────────────────────────────────────────────────────────────
  Widget _buildMoodTrendsCard() {
    return _SectionCard(
      title: "Mood Trends",
      subtitle: "Your emotional patterns - last 7 days",
      child: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(height: 200, child: _MoodBarChart(moodLogs: _moodLogs)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(const Color(0xFFA8D5BA), "Happy"),
              const SizedBox(width: 20),
              _legendDot(const Color(0xFFFFD93D), "Neutral"),
              const SizedBox(width: 20),
              _legendDot(const Color(0xFFFF6B6B), "Sad"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // DASS-21 SECTION — the core auth-gating logic
  //
  // Everyone sees: their latest single score (they took the test,
  //                they deserve to see their result)
  //
  // Anonymous: comparison card is blurred with sign-in CTA
  //            using progressive disclosure — shows what they'd
  //            get if they sign in
  //
  // Logged in, 1 result: "come back in 7 days" card
  // Logged in, 2+ results: full trend chart + diff note
  // ─────────────────────────────────────────────────────────────
  Widget _buildDassSection() {
    if (_dassResults.isEmpty) {
      return _buildDassEmptyPrompt();
    }

    final latest = _dassResults.last;

    return Column(
      children: [
        _buildLatestDassCard(latest),
        const SizedBox(height: 14),
        if (_isAnonymous)
          _buildDassComparisonLocked()
        else
          _buildDassComparisonUnlocked(),
      ],
    );
  }

  Widget _buildDassEmptyPrompt() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBlue.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Ionicons.clipboard_outline,
                  color: AppTheme.primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "No Assessment Yet",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Take the DASS-21 from Activities to establish your mental health baseline.",
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        height: 1.4,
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

  Widget _buildLatestDassCard(Map<String, dynamic> latest) {
    final score = latest['totalScore']?.toString() ?? "--";
    final severity = latest['totalSeverity']?.toString() ?? "N/A";

    Color severityColor;
    Color severityBg;
    switch (severity) {
      case 'Low':
        severityColor = const Color(0xFF059669);
        severityBg = const Color(0xFFD1FAE5);
        break;
      case 'Moderate':
        severityColor = const Color(0xFFD97706);
        severityBg = const Color(0xFFFEF3C7);
        break;
      case 'High':
        severityColor = const Color(0xFFDC2626);
        severityBg = const Color(0xFFFEE2E2);
        break;
      case 'Extremely High':
        severityColor = const Color(0xFF991B1B);
        severityBg = const Color(0xFFFECACA);
        break;
      default:
        severityColor = AppTheme.primaryBlue;
        severityBg = const Color(0xFFDBEAFE);
    }

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        if (_dassResults.isNotEmpty) {
          final result = DASSResult(
            depressionScore: (latest['depressionScore'] as int) ~/ 2,
            anxietyScore: (latest['anxietyScore'] as int) ~/ 2,
            stressScore: (latest['stressScore'] as int) ~/ 2,
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ResultsOverviewScreen(result: result),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF4FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Ionicons.fitness_outline,
                color: AppTheme.primaryBlue,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Latest DASS-21 Result",
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$score / 126",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: severityBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    severity,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: severityColor,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      "View Details",
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.primaryBlue.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Ionicons.chevron_forward,
                      size: 12,
                      color: AppTheme.primaryBlue.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }

  // ── ANONYMOUS: blurred comparison with value preview ──
  // Pattern: show them WHAT they'd get (the ghost card),
  // then blur it so they feel the value before signing in.
  Widget _buildDassComparisonLocked() {
    return Stack(
      children: [
        // Ghost card — the real UI behind the blur
        _buildGhostComparisonCard(),

        // Frosted glass overlay
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Interactive CTA on top
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginSignupScreen(),
                    ),
                  ).then((_) => _loadAll());
                },
                borderRadius: BorderRadius.circular(16),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Ionicons.lock_closed,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          "Sign in to track your progress",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Compare DASS-21 scores week over week\nand see if you're actually improving.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary.withValues(
                              alpha: 0.9,
                            ),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Text(
                            "Sign In Free",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // The ghost/preview that lives behind the blur
  Widget _buildGhostComparisonCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Assessment Trend",
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "DASS-21 total score across sessions",
            style: AppTheme.caption14.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 18),
          SizedBox(height: 140, child: _buildFakeLinePreview()),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Ionicons.trending_down,
                  color: Color(0xFF059669),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Score dropped by 14 points. Real progress.",
                    style: AppTheme.tiny12.copyWith(
                      color: const Color(0xFF065F46),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 100), // Space for CTA overlay
        ],
      ),
    );
  }

  Widget _buildFakeLinePreview() {
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 4,
        minY: 0,
        maxY: 100,
        lineBarsData: [
          LineChartBarData(
            spots: const [
              FlSpot(0, 72),
              FlSpot(1, 60),
              FlSpot(2, 58),
              FlSpot(3, 48),
              FlSpot(4, 38),
            ],
            isCurved: true,
            color: AppTheme.primaryBlue.withValues(alpha: 0.4),
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.primaryBlue.withValues(alpha: 0.05),
            ),
          ),
        ],
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
      ),
    );
  }

  // ── LOGGED IN: real comparison ──
  Widget _buildDassComparisonUnlocked() {
    if (_dassResults.length < 2) {
      return _buildDassOneResultCard();
    }

    return _SectionCard(
      title: "Assessment Trend",
      subtitle: "DASS-21 total score across sessions",
      child: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: _DassLineChart(dassResults: _dassResults),
          ),
          const SizedBox(height: 16),
          _buildDassProgressNote(),
        ],
      ),
    );
  }

  Widget _buildDassOneResultCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Ionicons.time_outline,
              color: AppTheme.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Trend unlocks after 2 assessments",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  "Come back in 7 days and take the DASS-21 again. You'll see a week-over-week comparison of your mental health scores.",
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDassProgressNote() {
    if (_dassResults.length < 2) return const SizedBox.shrink();

    final latest = _dassResults.last;
    final previous = _dassResults[_dassResults.length - 2];
    final diff =
        (latest['totalScore'] as int) - (previous['totalScore'] as int);
    final isImproved = diff < 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isImproved ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isImproved ? Ionicons.trending_down : Ionicons.trending_up,
            color:
                isImproved ? const Color(0xFF059669) : const Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isImproved
                  ? "Score dropped by ${diff.abs()} points since last assessment. Keep it up!"
                  : "Score increased by ${diff.abs()} points. Try the breathing exercises this week.",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color:
                    isImproved
                        ? const Color(0xFF065F46)
                        : const Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ACTIVITY SUMMARY — real session breakdown by type
  // Note: "Trap Catch Rate" removed — no per-round data is stored,
  //       so any number here would be fabricated.
  // ─────────────────────────────────────────────────────────────
  Widget _buildActivityCard() {
    final breathing = _sessions.where((s) => s.type == 'breathing').length;
    final grounding = _sessions.where((s) => s.type == 'grounding').length;
    final resilience = _sessions.where((s) => s.type == 'resilience').length;
    final dass = _sessions.where((s) => s.type == 'dass21').length;

    return _SectionCard(
      title: "Activity Breakdown",
      subtitle: "Sessions completed across all activities",
      child: Column(
        children: [
          const SizedBox(height: 18),
          Row(
            children: [
              _ActivityStat(
                icon: Ionicons.flame_outline,
                value: "$_currentStreak",
                label: "Day\nStreak",
                color: const Color(0xFFF59E0B),
              ),
              _divider(),
              _ActivityStat(
                icon: Ionicons.leaf_outline,
                value: "$breathing",
                label: "Breathing\nSessions",
                color: const Color(0xFF10B981),
              ),
              _divider(),
              _ActivityStat(
                icon: Ionicons.earth_outline,
                value: "$grounding",
                label: "Grounding\nSessions",
                color: AppTheme.primaryBlue,
              ),
              _divider(),
              _ActivityStat(
                icon: Ionicons.shield_outline,
                value: "$resilience",
                label: "Resilience\nSessions",
                color: const Color(0xFF8B5CF6),
              ),
            ],
          ),
          if (dass > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF4FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Ionicons.clipboard_outline,
                    color: AppTheme.primaryBlue,
                    size: 16,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "DASS-21 assessments completed: $dass",
                    style: AppTheme.tiny12.copyWith(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 52,
      color: AppTheme.borderGrey.withValues(alpha: 0.5),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HEADER
// ─────────────────────────────────────────────────────────────────────────────

class _ProgressHeader extends StatelessWidget {
  final int streak;
  final bool isAnonymous;
  final String? todayAverageDisplay;

  const _ProgressHeader({
    required this.streak,
    required this.isAnonymous,
    this.todayAverageDisplay,
  });

  @override
  Widget build(BuildContext context) {
    return ScreenHeader(
      imagePath: 'assets/images/headers/progress_header.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Progress",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
                letterSpacing: 1.1,
              ),
            ),
            const Text(
              "Your Wellness Journey",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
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
                      const Icon(
                        Ionicons.flame,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        streak > 0
                            ? "$streak day streak"
                            : "Start your streak today",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (todayAverageDisplay != null) ...[
                  const SizedBox(width: 8),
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
                        const Icon(
                          Ionicons.trending_up_outline,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "Today: $todayAverageDisplay",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (isAnonymous) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Ionicons.person_outline,
                          size: 11,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          "Anonymous",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// REUSABLE WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(subtitle, style: AppTheme.caption14.copyWith(fontSize: 12)),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;
  final Color bgColor;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.iconColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                  height: 1.2,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _ActivityStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MOOD BAR CHART
// ─────────────────────────────────────────────────────────────────────────────

class _MoodBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> moodLogs;

  const _MoodBarChart({required this.moodLogs});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final Map<int, Map<String, int>> dayCounts = {};

    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i));
      dayCounts[date.day] = {"happy": 0, "neutral": 0, "sad": 0};
    }

    for (var log in moodLogs) {
      final dt = DateTime.parse(log['timestamp']);
      final diff = now.difference(dt).inDays;
      if (diff < 7 && dayCounts.containsKey(dt.day)) {
        final v = (log['value'] as num).toDouble();
        final type = v < 0.33 ? "happy" : (v < 0.66 ? "neutral" : "sad");
        dayCounts[dt.day]![type] = dayCounts[dt.day]![type]! + 1;
      }
    }

    final List<Map<String, int>> chartData = [];
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      chartData.add({...dayCounts[date.day]!, "day": date.day});
    }

    int maxCount = 4;
    final List<BarChartGroupData> groups = [];
    for (int i = 0; i < chartData.length; i++) {
      final d = chartData[i];
      final h = d['happy']!.toDouble();
      final n = d['neutral']!.toDouble();
      final s = d['sad']!.toDouble();
      final total = h + n + s;
      if (total > maxCount) maxCount = total.toInt();

      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: total,
              width: 14,
              borderRadius: BorderRadius.circular(4),
              color: Colors.transparent,
              rodStackItems:
                  total == 0
                      ? []
                      : [
                        BarChartRodStackItem(0, h, const Color(0xFFA8D5BA)),
                        BarChartRodStackItem(h, h + n, const Color(0xFFFFD93D)),
                        BarChartRodStackItem(
                          h + n,
                          total,
                          const Color(0xFFFF6B6B),
                        ),
                      ],
            ),
          ],
        ),
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: (maxCount + 2).toDouble(),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              if (rod.rodStackItems.isEmpty) return null;
              final h = rod.rodStackItems[0].toY - rod.rodStackItems[0].fromY;
              final n = rod.rodStackItems[1].toY - rod.rodStackItems[1].fromY;
              final s = rod.rodStackItems[2].toY - rod.rodStackItems[2].fromY;

              List<TextSpan> spans = [];
              if (h > 0) {
                spans.add(
                  TextSpan(
                    text: 'Happy: ${h.toInt()}\n',
                    style: const TextStyle(
                      color: Color(0xFFA8D5BA),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }
              if (n > 0) {
                spans.add(
                  TextSpan(
                    text: 'Neutral: ${n.toInt()}\n',
                    style: const TextStyle(
                      color: Color(0xFFFFD93D),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }
              if (s > 0) {
                spans.add(
                  TextSpan(
                    text: 'Sad: ${s.toInt()}',
                    style: const TextStyle(
                      color: Color(0xFFFF6B6B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              if (spans.isEmpty) return null;

              final lastSpan = spans.last;
              spans[spans.length - 1] = TextSpan(
                text: lastSpan.text!.trimRight(),
                style: lastSpan.style,
              );

              return BarTooltipItem('', const TextStyle(), children: spans);
            },
          ),
        ),
        barGroups: groups,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 2,
          getDrawingHorizontalLine:
              (v) => FlLine(
                color: AppTheme.borderGrey.withValues(alpha: 0.1),
                strokeWidth: 1,
              ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, _) {
                if (value % 2 == 0) {
                  return Text(
                    value.toInt().toString(),
                    style: AppTheme.tiny12.copyWith(color: Colors.grey),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final idx = value.toInt();
                if (idx >= 0 && idx < chartData.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      chartData[idx]['day'].toString(),
                      style: AppTheme.tiny12.copyWith(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DASS LINE CHART
// ─────────────────────────────────────────────────────────────────────────────

class _DassLineChart extends StatelessWidget {
  final List<Map<String, dynamic>> dassResults;

  const _DassLineChart({required this.dassResults});

  @override
  Widget build(BuildContext context) {
    final results =
        dassResults.length > 5
            ? dassResults.sublist(dassResults.length - 5)
            : dassResults;

    final spots = <FlSpot>[];
    for (int i = 0; i < results.length; i++) {
      spots.add(
        FlSpot(i.toDouble(), (results[i]['totalScore'] as num).toDouble()),
      );
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (results.length - 1).toDouble(),
        minY: 0,
        maxY: 126,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.primaryBlue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter:
                  (spot, percent, barData, index) => FlDotCirclePainter(
                    radius: 4,
                    color: AppTheme.primaryBlue,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.primaryBlue.withValues(alpha: 0.06),
            ),
          ),
        ],
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 42,
          getDrawingHorizontalLine:
              (v) => FlLine(
                color: AppTheme.borderGrey.withValues(alpha: 0.5),
                strokeWidth: 1,
                dashArray: [5, 5],
              ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, _) {
                if ([0, 42, 84, 126].contains(value.toInt())) {
                  return Text(
                    value.toInt().toString(),
                    style: AppTheme.tiny12.copyWith(color: Colors.grey),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                if (value == value.toInt()) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      "T${value.toInt() + 1}",
                      style: AppTheme.tiny12.copyWith(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }
}

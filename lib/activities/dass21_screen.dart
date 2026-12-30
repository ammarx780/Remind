import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/dialog_utils.dart';
import '../core/services/user_stats_service.dart';
import '../services/analytics_service.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/premium_header.dart';
import '../core/theme/animated_gradient_bg.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────────────────────────────

class DASSQuestion {
  final int id;
  final String text;
  final String category; // 'd' for Depression, 'a' for Anxiety, 's' for Stress
  DASSQuestion({required this.id, required this.text, required this.category});
}

final List<DASSQuestion> dassQuestions = [
  DASSQuestion(id: 1, text: "I found it hard to wind down", category: 's'),
  DASSQuestion(
    id: 2,
    text: "I was aware of dryness of my mouth",
    category: 'a',
  ),
  DASSQuestion(
    id: 3,
    text: "I couldn't seem to experience any positive feeling at all",
    category: 'd',
  ),
  DASSQuestion(
    id: 4,
    text:
        "I experienced breathing difficulty (e.g. excessively rapid breathing, breathlessness in the absence of physical exertion)",
    category: 'a',
  ),
  DASSQuestion(
    id: 5,
    text: "I found it difficult to work up the initiative to do things",
    category: 'd',
  ),
  DASSQuestion(
    id: 6,
    text: "I tended to over-react to situations",
    category: 's',
  ),
  DASSQuestion(
    id: 7,
    text: "I experienced trembling (e.g. in the hands)",
    category: 'a',
  ),
  DASSQuestion(
    id: 8,
    text: "I felt that I was using a lot of nervous energy",
    category: 's',
  ),
  DASSQuestion(
    id: 9,
    text:
        "I was worried about situations in which I might panic and make a fool of myself",
    category: 'a',
  ),
  DASSQuestion(
    id: 10,
    text: "I felt that I had nothing to look forward to",
    category: 'd',
  ),
  DASSQuestion(id: 11, text: "I found myself getting agitated", category: 's'),
  DASSQuestion(id: 12, text: "I found it difficult to relax", category: 's'),
  DASSQuestion(id: 13, text: "I felt down-hearted and blue", category: 'd'),
  DASSQuestion(
    id: 14,
    text:
        "I was intolerant of anything that kept me from getting on with what I was doing",
    category: 's',
  ),
  DASSQuestion(id: 15, text: "I felt I was close to panic", category: 'a'),
  DASSQuestion(
    id: 16,
    text: "I was unable to become enthusiastic about anything",
    category: 'd',
  ),
  DASSQuestion(
    id: 17,
    text: "I felt I wasn't worth much as a person",
    category: 'd',
  ),
  DASSQuestion(id: 18, text: "I felt that I was rather touchy", category: 's'),
  DASSQuestion(
    id: 19,
    text:
        "I was aware of the action of my heart in the absence of physical exertion",
    category: 'a',
  ),
  DASSQuestion(
    id: 20,
    text: "I felt scared without any good reason",
    category: 'a',
  ),
  DASSQuestion(id: 21, text: "I felt that life was meaningless", category: 'd'),
];

class DASSResult {
  final int depressionScore;
  final int anxietyScore;
  final int stressScore;

  DASSResult({
    required this.depressionScore,
    required this.anxietyScore,
    required this.stressScore,
  });

  // DASS-21 scores are multiplied by 2 to match DASS-42 norms
  int get depressionFinal => depressionScore * 2;
  int get anxietyFinal => anxietyScore * 2;
  int get stressFinal => stressScore * 2;

  String getSeverity(String type) {
    int score = 0;
    if (type == 'depression') {
      score = depressionFinal;
    } else if (type == 'anxiety') {
      score = anxietyFinal;
    } else {
      score = stressFinal;
    }

    if (type == 'depression') {
      if (score >= 28) {
        return 'Extremely Severe';
      }
      if (score >= 21) {
        return 'Severe';
      }
      if (score >= 14) {
        return 'Moderate';
      }
      if (score >= 10) {
        return 'Mild';
      }
      return 'Normal';
    } else if (type == 'anxiety') {
      if (score >= 20) {
        return 'Extremely Severe';
      }
      if (score >= 15) {
        return 'Severe';
      }
      if (score >= 10) {
        return 'Moderate';
      }
      if (score >= 8) {
        return 'Mild';
      }
      return 'Normal';
    } else {
      if (score >= 34) {
        return 'Extremely Severe';
      }
      if (score >= 26) {
        return 'Severe';
      }
      if (score >= 19) {
        return 'Moderate';
      }
      if (score >= 15) {
        return 'Mild';
      }
      return 'Normal';
    }
  }

  Color getColor(String severity) {
    switch (severity) {
      case 'Normal':
        return const Color(0xFF10B981);
      case 'Mild':
        return const Color(0xFFFACC15);
      case 'Moderate':
        return const Color(0xFFF59E0B);
      case 'Severe':
        return const Color(0xFFEF4444);
      case 'Extremely Severe':
        return const Color(0xFF991B1B);
      default:
        return AppTheme.primaryBlue;
    }
  }

  IconData getIcon(String type) {
    switch (type.toLowerCase()) {
      case 'depression':
        return Ionicons.cloudy_night;
      case 'anxiety':
        return Ionicons.pulse;
      case 'stress':
        return Ionicons.flame;
      default:
        return Ionicons.help_circle_outline;
    }
  }

  String getTotalSeverity() {
    final total = depressionFinal + anxietyFinal + stressFinal;
    if (total >= 90) return 'Extremely High';
    if (total >= 60) return 'High';
    if (total >= 30) return 'Moderate';
    return 'Low';
  }

  Color getTotalColor() {
    final severity = getTotalSeverity();
    switch (severity) {
      case 'Low':
        return const Color(0xFF10B981);
      case 'Moderate':
        return const Color(0xFFF59E0B);
      case 'High':
        return const Color(0xFFEF4444);
      case 'Extremely High':
        return const Color(0xFF991B1B);
      default:
        return AppTheme.primaryBlue;
    }
  }

  IconData getTotalIcon() {
    final severity = getTotalSeverity();
    switch (severity) {
      case 'Low':
        return Ionicons.shield_checkmark;
      case 'Moderate':
        return Ionicons.shield;
      case 'High':
        return Ionicons.shield_outline;
      case 'Extremely High':
        return Ionicons.alert_circle;
      default:
        return Ionicons.heart_outline;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ENTRY SCREEN (INSTRUCTIONS)
// ─────────────────────────────────────────────────────────────────────────────

class DASS21Screen extends StatelessWidget {
  const DASS21Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: Column(
          children: [
            const PremiumHeader(title: "DASS-21 Assessment"),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 32),

                    Text(
                      "How it works",
                      style: AppTheme.heading24.copyWith(
                        fontSize: 20,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildInstructionItem(
                      Ionicons.time_outline,
                      "7-Day Window",
                      "Please read each statement and select an option which indicates how much the statement applied to you over the past week.",
                    ),
                    const SizedBox(height: 16),

                    _buildInstructionItem(
                      Ionicons.flash_outline,
                      "No Right Answers",
                      "There are no right or wrong answers. Do not spend too much time on any one statement.",
                    ),
                    const SizedBox(height: 32),

                    Text(
                      "The Rating Scale",
                      style: AppTheme.heading24.copyWith(
                        fontSize: 20,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildScaleGuide(),
                    const SizedBox(height: 40),

                    _buildStartButton(context),
                    const SizedBox(height: 12),

                    _buildCancelButton(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Text(
        "The DASS-21 is a set of three self-report scales designed to measure the emotional states of depression, anxiety and stress.",
        style: TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 14,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildInstructionItem(IconData icon, String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryBlue, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScaleGuide() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _scaleRow("0", "Never", "Did not apply to me at all"),
          const Divider(height: 24, color: Colors.black12),
          _scaleRow("1", "Sometimes", "Applied to some degree/some time"),
          const Divider(height: 24, color: Colors.black12),
          _scaleRow("2", "Often", "Applied to a considerable degree"),
          const Divider(height: 24, color: Colors.black12),
          _scaleRow("3", "Almost Always", "Applied very much/most time"),
        ],
      ),
    );
  }

  Widget _scaleRow(String val, String label, String desc) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              val,
              style: const TextStyle(
                color: AppTheme.primaryBlue,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              Text(
                desc,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => _handleStartAssessment(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: const Text(
          "Start Assessment",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }

  Future<void> _handleStartAssessment(BuildContext context) async {
    final lastDateStr = await AnalyticsService.getDassCooldownDate();

    if (lastDateStr != null) {
      final lastDate = DateTime.parse(lastDateStr);
      final daysSince = DateTime.now().difference(lastDate).inDays;

      if (daysSince < 7) {
        final daysToWait = 7 - daysSince;

        if (!context.mounted) return;

        final shouldContinue = await DialogUtils.showCustomDialog(
          context: context,
          title: "Self-Assessment Frequency",
          message:
              "This is a self-assessment tool designed to reflect on the past week.\n\n"
              "You took the test $daysSince day(s) ago. For the most accurate tracking, "
              "we recommend waiting $daysToWait more day(s) before taking it again.",
          confirmLabel: "Continue Anyway",
          cancelLabel: "Cancel",
          confirmColor: AppTheme.primaryBlue,
          icon: Ionicons.time_outline,
          iconColor: AppTheme.primaryBlue,
        );

        if (shouldContinue != true) return;
      }
    }

    if (!context.mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const QuestionScreen()),
    );
  }

  Widget _buildCancelButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(
          "Maybe Later",
          style: TextStyle(
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// QUESTION SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key});

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int currentIndex = 0;
  final Map<int, int> answers = {};

  void _onAnswer(int value) {
    HapticFeedback.lightImpact();
    setState(() => answers[dassQuestions[currentIndex].id] = value);

    // Auto-advance only if not the last question
    if (currentIndex < dassQuestions.length - 1) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (currentIndex < dassQuestions.length - 1) {
          setState(() => currentIndex++);
        }
      });
    }
  }

  void _onFinish() async {
    int d = 0, a = 0, s = 0;
    for (var entry in answers.entries) {
      final q = dassQuestions.firstWhere((q) => q.id == entry.key);
      if (q.category == 'd') {
        d += entry.value;
      } else if (q.category == 'a') {
        a += entry.value;
      } else if (q.category == 's') {
        s += entry.value;
      }
    }

    await AnalyticsService.saveDassCooldown(DateTime.now());

    final result = DASSResult(
      depressionScore: d,
      anxietyScore: a,
      stressScore: s,
    );

    // Save the result for the progress screen
    await UserStatsService.instance.saveDassResult({
      'depressionScore': result.depressionFinal,
      'anxietyScore': result.anxietyFinal,
      'stressScore': result.stressFinal,
      'totalScore':
          result.depressionFinal + result.anxietyFinal + result.stressFinal,
      'totalSeverity': result.getTotalSeverity(),
    });

    await AnalyticsService.logSession(
      ActivitySession(
        id: const Uuid().v4(),
        type: 'dass21',
        timestamp: DateTime.now(),
        duration: const Duration(minutes: 5), // rough estimate for now
      ),
    );

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ProcessingScreen(result: result)),
    );
  }

  Future<bool> _onWillPop() async {
    final shouldDiscard = await DialogUtils.showCustomDialog(
      context: context,
      title: "Discard Progress?",
      message:
          "If you leave now, your current answers will be lost and you will have to start over.",
      confirmLabel: "Discard",
      confirmColor: Colors.red,
      icon: Ionicons.trash_outline,
      iconColor: Colors.red,
    );

    return shouldDiscard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final question = dassQuestions[currentIndex];
    final progress = (currentIndex + 1) / dassQuestions.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(
          child: Stack(
            children: [
              _buildBackgroundVectors(),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, progress),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              "Question ${currentIndex + 1} of 21",
                              style: const TextStyle(
                                color: AppTheme.primaryBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            question.text,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              height: 1.3,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 48),
                          _buildOption(
                            0,
                            "Never",
                            "Did not apply to me at all",
                          ),
                          const SizedBox(height: 12),
                          _buildOption(
                            1,
                            "Sometimes",
                            "Applied to some degree/time",
                          ),
                          const SizedBox(height: 12),
                          _buildOption(
                            2,
                            "Often",
                            "Applied considerably/good part of time",
                          ),
                          const SizedBox(height: 12),
                          _buildOption(
                            3,
                            "Almost Always",
                            "Applied very much/most time",
                          ),
    
                          // ✅ Submission Button for the Last Question
                          if (currentIndex == dassQuestions.length - 1 &&
                              answers.containsKey(
                                dassQuestions[currentIndex].id,
                              )) ...[
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _onFinish,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  "Submit & See Results",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ],
    
                          if (currentIndex > 0) ...[
                            const SizedBox(height: 16),
                            Center(
                              child: TextButton.icon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  setState(() => currentIndex--);
                                },
                                icon: const Icon(
                                  Ionicons.arrow_back,
                                  size: 18,
                                  color: Color(0xFF94A3B8),
                                ),
                                label: const Text(
                                  "Previous Question",
                                  style: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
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

  Widget _buildBackgroundVectors() {
    return Positioned.fill(
      child: CustomPaint(
        painter: _DASSBackgroundPainter(
          color: AppTheme.primaryBlue.withValues(alpha: 0.03),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, double progress) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Ionicons.close, color: Color(0xFF94A3B8)),
                onPressed: () async {
                  final shouldPop = await _onWillPop();
                  if (shouldPop && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    "In Progress",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryBlue,
                ),
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(int val, String label, String desc) {
    final isSelected = answers[dassQuestions[currentIndex].id] == val;
    return GestureDetector(
      onTap: () => _onAnswer(val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                  : [],
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? Colors.white.withValues(alpha: 0.2)
                        : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  "$val",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : AppTheme.primaryBlue,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color:
                          isSelected ? Colors.white : const Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          isSelected
                              ? Colors.white.withValues(alpha: 0.7)
                              : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Ionicons.checkmark_circle, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PROCESSING SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ProcessingScreen extends StatefulWidget {
  final DASSResult result;
  const ProcessingScreen({super.key, required this.result});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ResultsOverviewScreen(result: widget.result),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                color: AppTheme.primaryBlue,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
              ),
            ),
            const SizedBox(height: 48),
            Text(
              "Analyzing your\nresponses...",
              textAlign: TextAlign.center,
              style: AppTheme.heading24.copyWith(
                fontSize: 22,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Calculating clinical scores",
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RESULTS OVERVIEW
// ─────────────────────────────────────────────────────────────────────────────

class ResultsOverviewScreen extends StatelessWidget {
  final DASSResult result;
  const ResultsOverviewScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          _buildBackgroundVectors(),
          Column(
            children: [
              _buildHeader(context, "Results Overview"),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTotalScoreCard(),
                      const SizedBox(height: 32),
                      Text(
                        "Breakdown",
                        style: AppTheme.heading24.copyWith(
                          fontSize: 20,
                          color: const Color(0xFF2D3142),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSeverityCard(
                        context,
                        "Depression",
                        result.depressionFinal,
                        result.getSeverity("depression"),
                      ),
                      const SizedBox(height: 12),
                      _buildSeverityCard(
                        context,
                        "Anxiety",
                        result.anxietyFinal,
                        result.getSeverity("anxiety"),
                      ),
                      const SizedBox(height: 12),
                      _buildSeverityCard(
                        context,
                        "Stress",
                        result.stressFinal,
                        result.getSeverity("stress"),
                      ),
                      const SizedBox(height: 40),
                      _buildAdviceBox(),
                      const SizedBox(height: 40),
                      _buildActionButtons(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundVectors() {
    return Positioned.fill(
      child: CustomPaint(
        painter: _DASSBackgroundPainter(
          color: AppTheme.primaryBlue.withValues(alpha: 0.05),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String title) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: IconButton(
                    icon: const Icon(
                      Ionicons.close,
                      color: Color(0xFF2D3142),
                      size: 24,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
              Center(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3142),
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalScoreCard() {
    final total =
        result.depressionFinal + result.anxietyFinal + result.stressFinal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(result.getTotalIcon(), color: result.getTotalColor(), size: 48),
          const SizedBox(height: 16),
          const Text(
            "Overall Indicator",
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "$total",
            style: AppTheme.heading56.copyWith(
              color: result.getTotalColor(),
              fontSize: 64,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "/126 Total Score",
            style: TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: result.getTotalColor().withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              "Overall: ${result.getTotalSeverity()}",
              style: TextStyle(
                color: result.getTotalColor(),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityCard(
    BuildContext context,
    String type,
    int score,
    String severity,
  ) {
    final color = result.getColor(severity);
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => SeverityResultScreen(
                  result: result,
                  type: type.toLowerCase(),
                  severity: severity,
                ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(result.getIcon(type), color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    severity,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "$score",
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const Text(
                  "/42",
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),
              ],
            ),
            const SizedBox(width: 12),
            const Icon(
              Ionicons.chevron_forward,
              color: Color(0xFFCBD5E1),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdviceBox() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFEDD5)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Ionicons.information_circle, color: Color(0xFFF97316), size: 22),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              "Important: This is a self-monitoring tool and not a clinical diagnosis. If you're feeling overwhelmed, please reach out to a professional.",
              style: TextStyle(
                color: Color(0xFF9A3412),
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                if (states.contains(WidgetState.hovered)) {
                  return AppTheme.primaryBlue.withValues(
                    alpha: 0.8,
                  ); // hover color
                }
                return AppTheme.primaryBlue; // default color
              }),
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(vertical: 20),
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            child: const Text(
              "Back to Home",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SEVERITY DETAIL
// ─────────────────────────────────────────────────────────────────────────────

class SeverityResultScreen extends StatelessWidget {
  final DASSResult result;
  final String type;
  final String severity;

  const SeverityResultScreen({
    super.key,
    required this.result,
    required this.type,
    required this.severity,
  });

  @override
  Widget build(BuildContext context) {
    final color = result.getColor(severity);
    final score =
        type == 'depression'
            ? result.depressionFinal
            : type == 'anxiety'
            ? result.anxietyFinal
            : result.stressFinal;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DASSBackgroundPainter(
                color: color.withValues(alpha: 0.05),
              ),
            ),
          ),
          Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      _buildSeverityGauge(color, severity),
                      const SizedBox(height: 32),
                      _buildScoreDetailCard(score, color),
                      const SizedBox(height: 24),
                      _buildDescriptionCard(score),
                      const SizedBox(height: 40),
                      _buildActivityPrompt(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(
                  Ionicons.chevron_back,
                  color: Color(0xFF2D3142),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  "${type[0].toUpperCase()}${type.substring(1)} Details",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2D3142),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeverityGauge(Color color, String severity) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(result.getIcon(type), color: color, size: 48),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          severity,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: -1,
          ),
        ),
        Text(
          "Current Level",
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreDetailCard(int score, Color color) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Score Details",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              Text(
                "$score/42",
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildScoreBar(score, color),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _label(
                "Normal",
                type == 'anxiety'
                    ? "0-7"
                    : type == 'depression'
                    ? "0-9"
                    : "0-14",
              ),
              _label(
                "Mild",
                type == 'anxiety'
                    ? "8-9"
                    : type == 'depression'
                    ? "10-13"
                    : "15-18",
              ),
              _label(
                "Mod",
                type == 'anxiety'
                    ? "10-14"
                    : type == 'depression'
                    ? "14-20"
                    : "19-25",
              ),
              _label(
                "Sev",
                type == 'anxiety'
                    ? "15-19"
                    : type == 'depression'
                    ? "21-27"
                    : "26-33",
              ),
              _label(
                "Ext",
                type == 'anxiety'
                    ? "20+"
                    : type == 'depression'
                    ? "28+"
                    : "34+",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _label(String text, String range) {
    return Column(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF94A3B8),
          ),
        ),
        Text(
          range,
          style: const TextStyle(fontSize: 8, color: Color(0xFFCBD5E1)),
        ),
      ],
    );
  }

  double _getMappedProgress(int score, String type) {
    // Standard DASS-21 Thresholds (Lovibond & Lovibond, 1995)
    // Multiplied by 2 for DASS-42 alignment
    // We map 4 intervals to 0.25 each to match the 5 labels (Normal, Mild, Mod, Sev, Ext)

    final List<int> t;
    if (type == 'depression') {
      t = [9, 13, 20, 27, 42];
    } else if (type == 'anxiety') {
      t = [7, 9, 14, 19, 42];
    } else {
      t = [14, 18, 25, 33, 42];
    }

    if (score <= t[0]) return (score / t[0]) * 0.25;
    if (score <= t[1]) return 0.25 + ((score - t[0]) / (t[1] - t[0])) * 0.25;
    if (score <= t[2]) return 0.50 + ((score - t[1]) / (t[2] - t[1])) * 0.25;
    if (score <= t[3]) return 0.75 + ((score - t[2]) / (t[3] - t[2])) * 0.25;
    return 1.0; // Extremely Severe
  }

  Widget _buildScoreBar(int score, Color color) {
    final progress = _getMappedProgress(score, type);
    return Stack(
      children: [
        Container(
          height: 10,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        FractionallySizedBox(
          widthFactor: progress.clamp(0.02, 1.0),
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withValues(alpha: 0.6), color],
              ),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionCard(int score) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "What this means",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _getDescription(score),
            style: const TextStyle(
              color: Color(0xFF64748B),
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  String _getDescription(int score) {
    if (type == 'stress') {
      switch (severity) {
        case 'Normal':
          return 'Your stress levels are within the normal range (0-14). Keep maintaining your wellness routine!';
        case 'Mild':
          return 'You are experiencing a mild level of stress (15-18). This is often manageable with small adjustments to your daily rhythm.';
        case 'Moderate':
          return 'Your stress level is moderate (19-25). It might be helpful to prioritize relaxation and boundary-setting this week.';
        case 'Severe':
          return 'Your stress levels are high (26-33). Please consider talking to someone you trust or a professional.';
        case 'Extremely Severe':
          return 'Your stress levels are extremely high (34+). We strongly recommend seeking professional support.';
      }
    } else if (type == 'anxiety') {
      switch (severity) {
        case 'Normal':
          return 'Your anxiety levels are within the normal clinical range (0-7). Good job staying grounded!';
        case 'Mild':
          return 'You have mild anxiety symptoms (8-9). Grounding exercises could help settle your nervous system.';
        case 'Moderate':
          return 'Your anxiety is at a moderate level (Clinical range: 10-14).';
        case 'Severe':
          return 'Your anxiety levels are high (15-19). It may be beneficial to consult a healthcare provider.';
        case 'Extremely Severe':
          return 'Your anxiety levels are extremely high (20+). Please reach out to a professional for support.';
      }
    } else {
      switch (severity) {
        case 'Normal':
          return 'Your mood levels are normal (0-9). Keep focusing on the things that bring you joy!';
        case 'Mild':
          return 'You are experiencing a mild low mood (10-13). Staying active and connected with others can help.';
        case 'Moderate':
          return 'Your mood levels are moderately low (14-20). It might be helpful to talk about your feelings with a professional.';
        case 'Severe':
          return 'Your symptoms suggest a severe low mood (21-27). Please seek support from a mental health professional.';
        case 'Extremely Severe':
          return 'Your symptoms are extremely severe (28+). Please consult a professional immediately.';
      }
    }
    return '';
  }

  Widget _buildActivityPrompt(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            "Ready to take action?",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try a guided breathing session to help manage your $type level.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Go back to results
              Navigator.pop(context); // Go back to hub
              // Then user can pick breathing
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primaryBlue,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Go to Activities",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _DASSBackgroundPainter extends CustomPainter {
  final Color color;

  _DASSBackgroundPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 100);

    // Soft Blobs
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.2),
      size.width * 0.5,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.7),
      size.width * 0.6,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.4, size.height * 0.9),
      size.width * 0.4,
      paint,
    );

    // Geometric Accents (Vectors)
    final linePaint =
        Paint()
          ..color = color.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;

    for (int i = 0; i < 5; i++) {
      double y = size.height * (0.1 + i * 0.2);
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y + size.width * 0.2),
        linePaint,
      );
    }

    // Abstract shapes
    final rectPaint =
        Paint()
          ..color = color.withValues(alpha: 0.05)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20;

    canvas.drawCircle(Offset(size.width, 0), size.width * 0.3, rectPaint);
    canvas.drawCircle(Offset(0, size.height), size.width * 0.4, rectPaint);
  }

  @override
  bool shouldRepaint(_DASSBackgroundPainter oldDelegate) =>
      oldDelegate.color != color;
}

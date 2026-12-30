import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'core/theme/app_theme.dart';
import 'services/ai_service.dart';
import 'services/analytics_service.dart';
import 'package:uuid/uuid.dart';
import 'core/utils/premium_header.dart';
import 'core/theme/animated_gradient_bg.dart';

class ResilienceScreen extends StatefulWidget {
  const ResilienceScreen({super.key});

  @override
  State<ResilienceScreen> createState() => _ResilienceScreenState();
}

class _ResilienceScreenState extends State<ResilienceScreen> {
  final AIService _aiService = AIService();
  final DateTime _startTime = DateTime.now();
  late final Stream<String> _loadingMessageStream;

  List<CognitiveScenario> _sessionScenarios = [];
  bool _isLoading = true;
  bool _isOffline = false;
  String _loadingMessage = "Analyzing patterns...";
  final List<String> _loadingMessages = [
    "Fetching scenarios...",
    "Preparing your session...",
    "Analyzing thought patterns...",
    "Calibrating mindfulness...",
    "Loading resilience modules...",
    "Connecting to AI core...",
  ];

  late CognitiveScenario _currentScenario;
  int _currentRound = 1;
  final int _totalRounds = 3;

  bool _answered = false;
  bool _showCoachNote = false;

  // Score tracking
  int _correctCount = 0;
  int _wrongCount = 0;

  // Shake keys
  final GlobalKey<ShakeWidgetState> _topButtonKey =
      GlobalKey<ShakeWidgetState>();
  final GlobalKey<ShakeWidgetState> _bottomButtonKey =
      GlobalKey<ShakeWidgetState>();
  int? _tappedIndex;

  @override
  void initState() {
    super.initState();
    _loadingMessageStream = Stream.periodic(
      const Duration(seconds: 2),
      (i) => _loadingMessages[i % _loadingMessages.length],
    );
    _startSession();
  }

  Future<void> _startSession() async {
    setState(() {
      _isLoading = true;
      _isOffline = false;
      _correctCount = 0;
      _wrongCount = 0;
      _loadingMessage = _loadingMessages[Random().nextInt(_loadingMessages.length)];
    });

    try {
      final scenarios = await _aiService.getScenarios(_totalRounds);
      if (!mounted) return;
      setState(() {
        _sessionScenarios = scenarios;
        _isLoading = false;
      });
      _loadNextScenario();
    } on NoInternetException catch (_) {
      if (!mounted) return;
      final fallback = _getFallbackScenarios();
      setState(() {
        _sessionScenarios = fallback;
        _isLoading = false;
        _isOffline = true;
      });
      _loadNextScenario();
    } catch (e) {
      if (!mounted) return;
      final fallback = _getFallbackScenarios();
      setState(() {
        _sessionScenarios = fallback;
        _isLoading = false;
      });
      _loadNextScenario();
    }
  }

  List<CognitiveScenario> _getFallbackScenarios() {
    final pool = [
      CognitiveScenario(
        context:
            "Your professor criticized your presentation in front of class.",
        trap: "I'm not cut out for this. Everyone saw me fail.",
        reframe:
            "Public speaking is a skill. One rough moment doesn't define me.",
        coachNote: "Growth happens outside your comfort zone.",
      ),
      CognitiveScenario(
        context: "You didn't get the internship you applied for.",
        trap: "I'll never get a good opportunity. I'm not good enough.",
        reframe:
            "Rejection is redirection. I'll learn from this and try again.",
        coachNote: "Every successful person has faced rejection along the way.",
      ),
      CognitiveScenario(
        context: "Your friend group made plans without inviting you.",
        trap: "Nobody actually likes me. I'm always the outsider.",
        reframe:
            "One missed invite doesn't erase our friendship. I can reach out.",
        coachNote:
            "Mind-reading others' intentions often leads to unnecessary pain.",
      ),
      CognitiveScenario(
        context: "You made a small typo in a crucial email to your boss.",
        trap: "I'm completely incompetent. I'm definitely going to be fired.",
        reframe: "Everyone makes mistakes. I will send a quick correction.",
        coachNote: "This is catastrophizing—assuming the absolute worst outcome.",
      ),
      CognitiveScenario(
        context: "You scroll through social media and see peers buying houses and traveling.",
        trap: "I'm falling behind in life while everyone else succeeds.",
        reframe: "People only post their highlights. My journey happens at my own pace.",
        coachNote: "Comparison is the thief of joy. Focus on your own progress.",
      ),
      CognitiveScenario(
        context: "A coworker gave you short, one-word replies all morning.",
        trap: "They must be angry with me for something I did.",
        reframe: "They might just be having a bad day or feeling stressed.",
        coachNote: "Personalization makes you take blame for things out of your control.",
      ),
      CognitiveScenario(
        context: "You didn't complete everything on your to-do list today.",
        trap: "Today was completely wasted. I'm so lazy.",
        reframe: "I got some things done. I can prioritize the rest tomorrow.",
        coachNote: "All-or-nothing thinking ignores the grey area of progress.",
      ),
      CognitiveScenario(
        context: "You feel nervous before walking into a networking event.",
        trap: "Because I feel anxious, I'm going to make a fool of myself.",
        reframe: "Feeling anxious is normal. It means I care about doing well.",
        coachNote: "Emotional reasoning assumes feelings are facts, which they aren't.",
      ),
      CognitiveScenario(
        context: "Someone bumped into you on the subway and didn't apologize.",
        trap: "People are incredibly rude and selfish.",
        reframe: "They were probably in a rush or distracted. It's not about me.",
        coachNote: "Overgeneralization takes one instance and applies it to everyone.",
      ),
      CognitiveScenario(
        context: "You get a 'B' on a test after studying for weeks.",
        trap: "I should have gotten an A. I'm clearly not smart enough.",
        reframe: "A 'B' is a good grade. I worked hard and did my best.",
        coachNote: "'Should' statements create unrealistic pressure and guilt.",
      ),
      CognitiveScenario(
        context: "Your partner seems quiet and distant during dinner.",
        trap: "They are losing interest in our relationship.",
        reframe: "They could be tired from work. I can ask how they're feeling.",
        coachNote: "Jumping to conclusions bypasses communication.",
      ),
      CognitiveScenario(
        context: "You're assigned a large, complex project at work.",
        trap: "This is too much. I'm going to fail and let everyone down.",
        reframe: "I can break this down into smaller, manageable steps.",
        coachNote: "Magnification makes challenges seem insurmountable.",
      ),
      CognitiveScenario(
        context: "You start a new hobby but struggle with the basics.",
        trap: "I'm terrible at this. I should just quit.",
        reframe: "Being a beginner is hard. I will get better with practice.",
        coachNote: "Labeling yourself based on one temporary struggle limits growth.",
      ),
    ];
    
    pool.shuffle();
    return pool.take(_totalRounds).toList();
  }

  void _loadNextScenario() {
    if (_sessionScenarios.isEmpty) return;
    setState(() {
      _currentScenario = _sessionScenarios[_currentRound - 1];
      _answered = false;
      _showCoachNote = false;
      _tappedIndex = null;
    });
  }

  void _handleChoice(
    bool isCorrect,
    int index,
    GlobalKey<ShakeWidgetState> key,
  ) {
    // Track score only on first tap per round
    if (!_answered) {
      if (isCorrect) {
        _correctCount++;
      } else {
        _wrongCount++;
      }
    }

    setState(() {
      _answered = true;
      _tappedIndex = index;

      if (!isCorrect) {
        _showCoachNote = true;
        key.currentState?.shake();
        HapticFeedback.mediumImpact();
      } else {
        _showCoachNote = false;
        HapticFeedback.lightImpact();
      }
    });
  }

  void _nextRound() {
    if (_currentRound < _totalRounds) {
      setState(() {
        _currentRound++;
        _loadNextScenario();
      });
    } else {
      setState(() => _currentRound++);
      _logSession();
    }
  }

  void _logSession() async {
    await AnalyticsService.logSession(ActivitySession(
      id: const Uuid().v4(),
      type: 'resilience',
      timestamp: DateTime.now(),
      duration: DateTime.now().difference(_startTime),
    ));
  }

  // ── Dynamic completion data ──
  Map<String, String> _getCompletionData() {
    final ratio = _correctCount / _totalRounds;

    if (ratio >= 1.0) {
      // Perfect score
      final titles = [
        'Resilience Champion',
        'Unshakeable Mindset',
        'Cognitive Mastery',
      ];
      final messages = [
        'You recognized every cognitive trap perfectly. Your awareness muscles are strong.',
        'Perfect clarity under pressure. You see through distortions like a trained psychologist.',
        'Flawless reframing. Your brain is wired to find the balanced perspective first.',
      ];
      final i = Random().nextInt(titles.length);
      return {'title': titles[i], 'message': messages[i], 'icon': 'trophy'};
    } else if (ratio >= 0.66) {
      // Good score
      final titles = ['Sharp Thinker', 'Growing Stronger', 'Solid Foundation'];
      final messages = [
        'You caught most traps. The ones that slipped by? Now you know to watch for them.',
        'Strong instincts with room to sharpen. Every session builds your mental armor.',
        'Your resilience baseline is solid. Keep practicing and those traps won\'t stand a chance.',
      ];
      final i = Random().nextInt(titles.length);
      return {'title': titles[i], 'message': messages[i], 'icon': 'shield'};
    } else if (ratio >= 0.33) {
      // Mixed score
      final titles = [
        'Building Awareness',
        'Learning in Progress',
        'Seeds of Resilience',
      ];
      final messages = [
        'Those traps are tricky for a reason. Recognizing them is the first step to beating them.',
        'Your brain is learning new patterns. Each session rewires your default reactions.',
        'Awareness grows with practice. You\'re already ahead of most people by being here.',
      ];
      final i = Random().nextInt(titles.length);
      return {'title': titles[i], 'message': messages[i], 'icon': 'seedling'};
    } else {
      // Low score
      final titles = [
        'The Journey Begins',
        'First Steps Taken',
        'Courage to Start',
      ];
      final messages = [
        'These traps are designed to be sneaky. Now that you\'ve seen them, they lose their power.',
        'The hardest part is showing up, and you did. Your brain is already processing new patterns.',
        'Every expert was once a beginner. You\'ve planted the seeds for stronger thinking.',
      ];
      final i = Random().nextInt(titles.length);
      return {'title': titles[i], 'message': messages[i], 'icon': 'rocket'};
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isFinished = _currentRound > _totalRounds;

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
                Ionicons.fitness_outline,
                size: 300,
                color: AppTheme.primaryBlue.withValues(alpha: 0.05),
              ),
            ),
            Column(
              children: [
                PremiumHeader(
            title: _isLoading
                ? 'Loading...'
                : (isFinished
                    ? 'Complete'
                    : 'Round $_currentRound of $_totalRounds'),
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 4.0,
                ),
                child: _isLoading
                    ? StreamBuilder<String>(
                        stream: _loadingMessageStream,
                        initialData: _loadingMessage,
                        builder: (context, snapshot) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CircularProgressIndicator(
                                  color: AppTheme.primaryBlue,
                                ),
                                const SizedBox(height: 24),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 500),
                                  child: Text(
                                    snapshot.data ?? _loadingMessage,
                                    key: ValueKey(snapshot.data),
                                    style: AppTheme.body16.copyWith(
                                      color: AppTheme.primaryBlue,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "This may take a few seconds",
                                  style: AppTheme.caption14.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : (isFinished
                        ? _buildCompletionScreen()
                        : _buildScenarioScreen()),
              ),
            ),
          ),
        ],
      ),
            ],
          ),
        ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFBBF24).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Ionicons.cloud_offline_outline,
            size: 18,
            color: Color(0xFF92400E),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No internet. Using practice scenarios.',
              style: AppTheme.caption14.copyWith(
                color: const Color(0xFF92400E),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioScreen() {
    final bool trapIsTop = _currentScenario.context.length % 2 == 0;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          if (_isOffline) _buildOfflineBanner(),

          // Title
          Text(
            'What If...',
            style: AppTheme.heading24_1.copyWith(
              color: AppTheme.primaryBlue,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),

          // Scenario card
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              _currentScenario.context,
              style: AppTheme.body16.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 17,
                height: 1.55,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ),
      ),

      // ── Visual Separator ──
      const SizedBox(height: 24),
      Row(
        children: [
          Container(
            width: 3,
            height: 16,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Choose your response',
            style: AppTheme.caption14.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),

      // Coach Note
      if (_showCoachNote)
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFFDE68A).withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Ionicons.bulb_outline,
                color: Color(0xFFD97706),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _currentScenario.coachNote,
                  style: AppTheme.caption14.copyWith(
                    color: const Color(0xFF92400E),
                    height: 1.45,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

      // Choices
      if (trapIsTop) ...[
        _buildChoiceButton(_currentScenario.trap, false, 0, _topButtonKey),
        const SizedBox(height: 12),
        _buildChoiceButton(
          _currentScenario.reframe,
          true,
          1,
          _bottomButtonKey,
        ),
      ] else ...[
        _buildChoiceButton(
          _currentScenario.reframe,
          true,
          0,
          _topButtonKey,
        ),
        const SizedBox(height: 12),
        _buildChoiceButton(
          _currentScenario.trap,
          false,
          1,
          _bottomButtonKey,
        ),
      ],

      const SizedBox(height: 28),

      // Next / Finish Button
      AnimatedOpacity(
        opacity: _answered ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: IgnorePointer(
          ignoring: !_answered,
          child: ElevatedButton(
            onPressed: _nextRound,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppTheme.primaryBlue,
            ),
            child: Text(
              _currentRound == _totalRounds
                  ? 'See Results'
                  : 'Next Scenario',
            ),
          ),
        ),
      ),
      const SizedBox(height: 24),
    ],
  ),
);
}

  Widget _buildChoiceButton(
    String text,
    bool isCorrectButton,
    int index,
    GlobalKey<ShakeWidgetState> key,
  ) {
    final bool isThisSelected = _answered && _tappedIndex == index;

    Color borderColor =
        isThisSelected
            ? (isCorrectButton
                ? const Color(0xFF34D399)
                : const Color(0xFFF87171))
            : AppTheme.borderGrey.withValues(alpha: 0.5);

    Color iconColor =
        isThisSelected
            ? (isCorrectButton
                ? const Color(0xFF059669)
                : const Color(0xFFDC2626))
            : AppTheme.borderGrey.withValues(alpha: 0.3);

    IconData iconData =
        isThisSelected
            ? (isCorrectButton
                ? Ionicons.checkmark_circle
                : Ionicons.close_circle)
            : Ionicons.ellipse_outline;

    return ShakeWidget(
      key: key,
      child: GestureDetector(
        onTap: () => _handleChoice(isCorrectButton, index, key),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isThisSelected ? borderColor : Colors.white.withValues(alpha: 0.6),
              width: isThisSelected ? 1.8 : 1.2,
            ),
            boxShadow:
                isThisSelected
                    ? [
                      BoxShadow(
                        color: borderColor.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                    : null,
          ),
          child: Row(
            children: [
              Icon(iconData, color: iconColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: AppTheme.caption14.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.normal,
                    height: 1.45,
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
  }

  Widget _buildCompletionScreen() {
    final data = _getCompletionData();
    final ratio = _correctCount / _totalRounds;

    // Pick icon based on performance
    IconData completionIcon;
    Color iconBgColor;
    switch (data['icon']) {
      case 'trophy':
        completionIcon = Ionicons.trophy;
        iconBgColor = const Color(0xFFFEF3C7);
        break;
      case 'seedling':
        completionIcon = Ionicons.leaf;
        iconBgColor = const Color(0xFFECFDF5);
        break;
      case 'rocket':
        completionIcon = Ionicons.rocket;
        iconBgColor = const Color(0xFFEFF6FF);
        break;
      case 'shield':
      default:
        completionIcon = Ionicons.shield_checkmark;
        iconBgColor = const Color(0xFFEEF4FF);
        break;
    }

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                completionIcon,
                size: 72,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 28),

            // Dynamic title
            Text(
              data['title']!,
              style: AppTheme.heading24.copyWith(color: AppTheme.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),

            // Dynamic message
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                data['message']!,
                style: AppTheme.body16.copyWith(fontSize: 15, height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),

            // Score indicator
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildScoreDot(
                    const Color(0xFF34D399),
                    '$_correctCount',
                    'Correct',
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: AppTheme.borderGrey,
                  ),
                  _buildScoreDot(
                    const Color(0xFFF87171),
                    '$_wrongCount',
                    'Missed',
                  ),
                ],
              ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Performance bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: const Color(
                    0xFFF87171,
                  ).withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF34D399),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(context);
                },
                child: const Text('Return Home'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreDot(Color color, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.caption14.copyWith(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHAKE WIDGET — rejection-style horizontal oscillation
// ══════════════════════════════════════════════════════════════════════════════

class ShakeWidget extends StatefulWidget {
  final Widget child;
  const ShakeWidget({super.key, required this.child});

  @override
  ShakeWidgetState createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void shake() {
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double progress = _controller.value;
        final double x = sin(progress * pi * 4) * 6 * (1 - progress);
        return Transform.translate(offset: Offset(x, 0), child: child);
      },
      child: widget.child,
    );
  }
}

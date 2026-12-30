import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'core/models/exercise_config.dart';
import 'core/theme/app_theme.dart';
import 'core/services/breathing_stats_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/analytics_service.dart';
import 'package:uuid/uuid.dart';
import 'core/utils/premium_header.dart';
import 'services/nature_sound_service.dart';

class ExerciseScreen extends StatefulWidget {
  final ExerciseConfig config;
  const ExerciseScreen({super.key, required this.config});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen>
    with TickerProviderStateMixin {
  // Common State
  bool _isActive = false;
  bool _isPaused = true;
  int _currentStepIndex = 0;
  Timer? _phaseTimer;
  Timer? _sessionTimer;

  final Stopwatch _sessionStopwatch = Stopwatch();

  // Sound
  NatureSound _selectedSound = NatureSound.off;
  final NatureSoundService _soundService = NatureSoundService();


  int _selectedDurationMinutes = 1;
  int _remainingSessionSeconds = 60;

  // Background Animation
  late AnimationController _flowController;
  late Animation<double> _flowAnimation;

  // Breathing phase animation — driven by vsync, no setState needed per frame
  late AnimationController _phaseController;

  // Countdown timer (fires once per second only)
  Timer? _countdownTimer;
  int _secondsLeftInPhase = 0;

  // Survey State
  bool _showSurvey = false;
  // ignore: unused_field
  String? _selectedMood;

  // Grounding State
  late PageController _pageController;
  int _tapsInStep = 0;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _flowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    _flowAnimation = CurvedAnimation(
      parent: _flowController,
      curve: Curves.linear,
    );

    // Phase controller drives the breathing circle via vsync.
    // Duration is overridden per-phase in _prepareNextBreathingPhase.
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _remainingSessionSeconds = _selectedDurationMinutes * 60;
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _sessionTimer?.cancel();
    _countdownTimer?.cancel();
    _sessionStopwatch.stop();
    _flowController.dispose();
    _phaseController.dispose();
    _pageController.dispose();
    _soundService.dispose();
    super.dispose();
  }

  void _startExercise() {
    setState(() {
      _isActive = true;
      _isPaused = false;
      _remainingSessionSeconds = _selectedDurationMinutes * 60;
      _currentStepIndex = 0;
      _tapsInStep = 0;
      _isFinished = false;
    });

    if (widget.config.type == ExerciseType.breathing) {
      _prepareNextBreathingPhase();
      _startSessionTimer();
    } else {
      _startGroundingStep();
    }
    _soundService.play(_selectedSound);
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      if (!_isPaused) {
        if (widget.config.type == ExerciseType.breathing) {
          _phaseController.forward().then((_) {
            if (mounted && !_isPaused) _onPhaseComplete();
          });
          _startCountdownTimer(_secondsLeftInPhase);
          _startSessionTimer();
        }
      } else {
        _phaseController.stop();
        _phaseTimer?.cancel();
        _countdownTimer?.cancel();
        _sessionTimer?.cancel();
        _sessionStopwatch.stop();
      }
    });
    if (!_isPaused) {
      _soundService.resume();
    } else {
      _soundService.pause();
    }
    HapticFeedback.mediumImpact();
  }

  // ── BREATHING LOGIC ──

  void _prepareNextBreathingPhase() {
    if (_currentStepIndex >= (widget.config.breathPattern?.length ?? 0)) {
      _currentStepIndex = 0;
    }

    final step = widget.config.breathPattern![_currentStepIndex];
    final phaseDuration = step.duration;

    setState(() {
      _secondsLeftInPhase = phaseDuration.inSeconds;
    });

    // Reset and configure the phase controller duration
    _phaseController.duration = phaseDuration;
    _phaseController.reset();

    if (!_isPaused) {
      _phaseController.forward().then((_) {
        if (mounted && !_isPaused) _onPhaseComplete();
      });
      _startCountdownTimer(phaseDuration.inSeconds);
    }
  }

  void _startCountdownTimer(int totalSeconds) {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isPaused) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeftInPhase = (_secondsLeftInPhase - 1).clamp(0, totalSeconds);
      });
      if (_secondsLeftInPhase <= 0) timer.cancel();
    });
  }


  void _onPhaseComplete() {
    HapticFeedback.selectionClick();
    _countdownTimer?.cancel();
    setState(() {
      _currentStepIndex++;
    });
    _prepareNextBreathingPhase();
  }

  void _startSessionTimer() {
    _sessionStopwatch.start();
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!mounted || _isPaused) {
        timer.cancel();
        return;
      }
      setState(() {
        final totalSeconds = _selectedDurationMinutes * 60;
        final elapsedSeconds = _sessionStopwatch.elapsed.inSeconds;
        _remainingSessionSeconds = (totalSeconds - elapsedSeconds).clamp(
          0,
          totalSeconds,
        );

        if (_remainingSessionSeconds <= 0) {
          timer.cancel();
          _finishExercise();
        }
      });
    });
  }

  // ── GROUNDING LOGIC ──

  void _startGroundingStep() {
    _tapsInStep = 0;
    HapticFeedback.mediumImpact();
  }

  void _handleGroundingTap() {
    final currentStep = widget.config.groundingSteps![_currentStepIndex];
    setState(() {
      _tapsInStep++;
      HapticFeedback.lightImpact();
      if (_tapsInStep >= currentStep.count) {
        if (_currentStepIndex <
            (widget.config.groundingSteps?.length ?? 0) - 1) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (!mounted) return;
            setState(() {
              _currentStepIndex++;
              _pageController.nextPage(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOutCubic,
              );
              _startGroundingStep();
            });
          });
        } else {
          _finishExercise();
        }
      }
    });
  }

  void _finishExercise() {
    setState(() {
      _isActive = false;
      _isPaused = true;
      _showSurvey = true;
    });
    _phaseTimer?.cancel();
    _sessionTimer?.cancel();
    _sessionStopwatch.stop();
    _sessionStopwatch.reset();
    _soundService.stop();
    HapticFeedback.heavyImpact();
  }

  void _resetToStart() {
    _phaseController.stop();
    _phaseController.reset();
    _countdownTimer?.cancel();
    setState(() {
      _isActive = false;
      _isFinished = false;
      _showSurvey = false;
      _isPaused = true;
      _currentStepIndex = 0;
      _phaseTimer?.cancel();
      _sessionTimer?.cancel();
      _sessionStopwatch.stop();
      _sessionStopwatch.reset();
    });
    _soundService.stop();
    HapticFeedback.lightImpact();
  }

  Future<void> _submitMood(String mood) async {
    setState(() {
      _selectedMood = mood;
    });
    await BreathingStatsService.saveSession(
      exerciseId: widget.config.id,
      durationSeconds: _selectedDurationMinutes * 60,
      mood: mood,
    );

    int moodDelta = 0;
    if (mood == "Better") moodDelta = 1;
    if (mood == "Worse") moodDelta = -1;

    await AnalyticsService.logSession(ActivitySession(
      id: const Uuid().v4(),
      type: widget.config.type == ExerciseType.breathing ? 'breathing' : 'resilience',
      timestamp: DateTime.now(),
      duration: Duration(minutes: _selectedDurationMinutes),
      explicitMoodDelta: moodDelta,
    ));
    setState(() {
      _isFinished = true;
      _showSurvey = false;
    });
  }

  void _skipSurvey() async {
    await AnalyticsService.logSession(ActivitySession(
      id: const Uuid().v4(),
      type: widget.config.type == ExerciseType.breathing ? 'breathing' : 'resilience',
      timestamp: DateTime.now(),
      duration: Duration(minutes: _selectedDurationMinutes),
      explicitMoodDelta: null, // No explicit mood
    ));

    setState(() {
      _isFinished = true;
      _showSurvey = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          _buildBackgroundFlow(),
          SafeArea(
            child: Column(
              children: [
                PremiumHeader(
                  title: widget.config.title,
                  subtitle: _isActive ? _formatDuration(_remainingSessionSeconds) : null,
                  onBack: () => Navigator.pop(context),
                  showBottomBorder: false,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: _buildBody(),
                  ),
                ),
                if (!_isActive && !_isFinished && !_showSurvey)
                  _buildDurationSelector(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundFlow() {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _flowAnimation,
        builder: (context, child) {
          return Stack(
            children: [
              CustomPaint(
                painter: _CalmFlowPainter(
                  animationValue: _flowAnimation.value,
                  themeColor: widget.config.themeColor,
                ),
                size: Size.infinite,
              ),
              CustomPaint(
                painter: _ExerciseSpecificVectorPainter(
                  exerciseId: widget.config.id,
                  themeColor: widget.config.themeColor,
                  animationValue: _flowAnimation.value,
                ),
                size: Size.infinite,
              ),
            ],
          );
        },
      ),
    );
  }


  Widget _buildBody() {
    if (_isFinished) return _buildCompletionUI();
    if (_showSurvey) return _buildMoodSurveyUI();
    if (!_isActive) return _buildStartUI();

    return widget.config.type == ExerciseType.breathing
        ? _buildBreathingUI()
        : _buildGroundingUI();
  }

  Widget _buildStartUI() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Hero(
            tag: 'exercise_icon_${widget.config.id}',
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: widget.config.themeColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.config.type == ExerciseType.breathing
                    ? Ionicons.leaf_outline
                    : Ionicons.earth_outline,
                size: 80,
                color: widget.config.themeColor,
              ),
            ),
          ),
          const SizedBox(height: 40),
          Text(widget.config.title, style: AppTheme.heading32),
          const SizedBox(height: 16),
          Text(
            widget.config.description,
            style: AppTheme.body16.copyWith(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          _buildSoundPicker(),
          const SizedBox(height: 24),
          _buildActionButton(label: 'START SESSION', onTap: _startExercise),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: widget.config.themeColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: widget.config.themeColor.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Ionicons.information_circle_outline,
                      size: 18,
                      color: widget.config.themeColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "How this helps",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: widget.config.themeColor,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.config.benefits,
                  style: AppTheme.body16.copyWith(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(widget.config.articleUrl);
                      try {
                        await launchUrl(
                          url,
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (e) {
                        debugPrint('Could not launch $url: $e');
                      }
                    },
                    icon: const Icon(Ionicons.book_outline, size: 16),
                    label: const Text(
                      "Read Clinical Research",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: widget.config.themeColor,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Icon(
                      Ionicons.list_outline,
                      size: 18,
                      color: widget.config.themeColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "How to practice",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: widget.config.themeColor,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (widget.config.type == ExerciseType.breathing &&
                    widget.config.breathPattern != null)
                  ...widget.config.breathPattern!.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: widget.config.themeColor.withValues(
                                alpha: 0.6,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: AppTheme.body16.copyWith(
                                  fontSize: 14,
                                  color: AppTheme.textPrimary,
                                ),
                                children: [
                                  TextSpan(
                                    text: '${step.instruction} ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        'for ${step.duration.inSeconds} seconds ',
                                  ),
                                  TextSpan(
                                    text:
                                        '(${step.subInstruction.toLowerCase()})',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.config.type == ExerciseType.grounding &&
                    widget.config.groundingSteps != null)
                  ...widget.config.groundingSteps!.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            step.icon,
                            size: 16,
                            color: widget.config.themeColor.withValues(
                              alpha: 0.7,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              step.instruction,
                              style: AppTheme.body16.copyWith(
                                fontSize: 14,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildDurationSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Text(
            "SESSION DURATION",
            style: AppTheme.tiny12.copyWith(
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children:
                [1, 2, 5, 10].map((m) {
                  bool isSelected = _selectedDurationMinutes == m;
                  return GestureDetector(
                    onTap:
                        () => setState(() {
                          _selectedDurationMinutes = m;
                          _remainingSessionSeconds = m * 60;
                        }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? widget.config.themeColor
                                : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow:
                            isSelected
                                ? [
                                  BoxShadow(
                                    color: widget.config.themeColor.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                                : [],
                      ),
                      child: Text(
                        "${m}m",
                        style: TextStyle(
                          color:
                              isSelected
                                  ? Colors.white
                                  : AppTheme.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBreathingUI() {
    final stepIndex =
        _currentStepIndex % (widget.config.breathPattern?.length ?? 1);
    final step = widget.config.breathPattern![stepIndex];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Text(
            step.instruction,
            style: AppTheme.heading24.copyWith(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: widget.config.themeColor,
            ),
          ),
          Text(
            step.subInstruction,
            style: AppTheme.body16.copyWith(
              color: AppTheme.textSecondary,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 40),
  
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // AnimatedBuilder isolates repaints to this subtree only.
                // No setState needed — the AnimationController drives it via vsync.
                RepaintBoundary(
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: AnimatedBuilder(
                      animation: _phaseController,
                      builder: (context, child) => CustomPaint(
                        painter: widget.config.id == 'box_breathing'
                            ? _BoxBreathingPainter(
                                progress: _phaseController.value,
                                phaseIndex: stepIndex,
                                themeColor: widget.config.themeColor,
                                isFingerDown: true,
                              )
                            : _OrganicBreathingPainter(
                                progress: _phaseController.value,
                                phase: step.phase,
                                themeColor: widget.config.themeColor,
                                isFingerDown: true,
                              ),
                      ),
                    ),
                  ),
                ),
                // Countdown: only re-renders when _secondsLeftInPhase changes
                // (once per second), not 62 times per second.
                Text(
                  '${_secondsLeftInPhase == 0 ? step.duration.inSeconds : _secondsLeftInPhase}',
                  style: AppTheme.heading56.copyWith(
                    fontSize: 80,
                    fontWeight: FontWeight.w200,
                    color: AppTheme.textPrimary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
  
          _buildActiveSoundControl(),
          const SizedBox(height: 16),
          _buildActionButton(
            label: _isPaused ? 'RESUME' : 'PAUSE',
            icon: _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            onTap: _togglePause,
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildGroundingUI() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: widget.config.groundingSteps?.length ?? 0,
            itemBuilder:
                (context, index) =>
                    SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildGroundingCard(widget.config.groundingSteps![index]),
                    ),
          ),
        ),
        _buildActiveSoundControl(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildGroundingCard(GroundingStep step) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: widget.config.themeColor.withValues(alpha: 0.1),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(step.icon, size: 80, color: widget.config.themeColor),
            const SizedBox(height: 24),
            Text(
              step.sense.toUpperCase(),
              style: TextStyle(
                color: widget.config.themeColor,
                fontWeight: FontWeight.w700,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              step.instruction,
              style: AppTheme.heading24,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: List.generate(step.count, (index) {
                bool isFound = index < _tapsInStep;
                return GestureDetector(
                  onTap: isFound ? null : _handleGroundingTap,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isFound ? widget.config.themeColor : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.config.themeColor,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        isFound ? Ionicons.checkmark : step.icon,
                        size: 24,
                        color:
                            isFound
                                ? Colors.white
                                : widget.config.themeColor.withValues(
                                  alpha: 0.5,
                                ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodSurveyUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "Session Complete",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Text("How are you feeling?", style: AppTheme.heading32),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildMoodOption("Worse", Ionicons.sad_outline, Colors.orange),
            _buildMoodOption(
              "Same",
              Ionicons.remove_circle_outline,
              Colors.blueGrey,
            ),
            _buildMoodOption(
              "Better",
              Ionicons.happy_outline,
              const Color(0xFF10B981),
            ),
          ],
        ),
        const SizedBox(height: 60),
        TextButton(
          onPressed: _skipSurvey,
          child: Text(
            "Skip for now",
            style: TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMoodOption(String label, IconData icon, Color color) {
    return GestureDetector(
      onTap: () => _submitMood(label),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Ionicons.sparkles, size: 100, color: Color(0xFF10B981)),
        const SizedBox(height: 32),
        Text('Mind Recharged', style: AppTheme.heading24),
        const SizedBox(height: 16),
        Text(
          'You completed a $_selectedDurationMinutes minute session. Regular practice builds lasting resilience.',
          style: AppTheme.body16,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 48),
        _buildActionButton(
          label: 'RE-DO SESSION',
          icon: Ionicons.refresh_outline,
          onTap: _resetToStart,
        ),
        const SizedBox(height: 16),
        _buildActionButton(
          label: 'RETURN HOME',
          onTap: () => Navigator.pop(context),
          isOutlined: true,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required VoidCallback onTap,
    IconData? icon,
    bool isOutlined = false,
  }) {
    return Container(
      width: double.infinity,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow:
            isOutlined
                ? []
                : [
                  BoxShadow(
                    color: widget.config.themeColor.withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
      ),
      child:
          isOutlined
              ? OutlinedButton.icon(
                onPressed: onTap,
                icon:
                    icon != null
                        ? Icon(icon, size: 24)
                        : const SizedBox.shrink(),
                label: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: widget.config.themeColor, width: 2),
                  foregroundColor: widget.config.themeColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              )
              : ElevatedButton.icon(
                onPressed: onTap,
                icon:
                    icon != null
                        ? Icon(icon, size: 24)
                        : const SizedBox.shrink(),
                label: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.config.themeColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  // ── SOUND WIDGETS ──

  Widget _buildSoundPicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: widget.config.themeColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.config.themeColor.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Ionicons.musical_notes_outline,
            size: 18,
            color: widget.config.themeColor,
          ),
          const SizedBox(width: 10),
          Text(
            'SOUNDSCAPE',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: widget.config.themeColor,
              fontSize: 12,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: widget.config.themeColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<NatureSound>(
                      value: _selectedSound,
                      isDense: true,
                      isExpanded: true,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: widget.config.themeColor,
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        fontFamily: 'Outfit',
                      ),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedSound = val);
                      },
                      items: NatureSound.values.map((sound) {
                        return DropdownMenuItem(
                          value: sound,
                          child: Row(
                            children: [
                              Icon(
                                sound.iconData,
                                size: 16,
                                color: widget.config.themeColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  sound.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSoundControl() {
    final isOff = _selectedSound == NatureSound.off;
    final color = isOff ? AppTheme.textSecondary : widget.config.themeColor;
    return Center(
      child: GestureDetector(
        onTap: () {
          final sounds = NatureSound.values;
          final next = sounds[(_selectedSound.index + 1) % sounds.length];
          setState(() => _selectedSound = next);
          if (!_isPaused) _soundService.play(next);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isOff
                ? Colors.white.withValues(alpha: 0.85)
                : widget.config.themeColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isOff
                  ? Colors.black12
                  : widget.config.themeColor.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_selectedSound.iconData, size: 15, color: color),
              const SizedBox(width: 8),
              Text(
                _selectedSound.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.swap_horiz_rounded,
                size: 14,
                color: color.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalmFlowPainter extends CustomPainter {
  final double animationValue;
  final Color themeColor;

  _CalmFlowPainter({required this.animationValue, required this.themeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = themeColor.withValues(alpha: 0.05)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

    for (int i = 0; i < 3; i++) {
      double phase = animationValue + (i * 0.33);
      if (phase > 1.0) phase -= 1.0;

      double x = size.width * (0.5 + 0.25 * math.cos(phase * 2 * math.pi));
      double y = size.height * (0.5 + 0.25 * math.sin(phase * 2 * math.pi));

      canvas.drawCircle(Offset(x, y), size.width * 0.6, paint);
    }
  }

  @override
  bool shouldRepaint(_CalmFlowPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

class _ExerciseSpecificVectorPainter extends CustomPainter {
  final String exerciseId;
  final Color themeColor;
  final double animationValue;

  _ExerciseSpecificVectorPainter({
    required this.exerciseId,
    required this.themeColor,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (exerciseId == 'box_breathing') {
      _paintBoxVectors(canvas, size);
    } else if (exerciseId == '478_breathing') {
      _paintRelaxVectors(canvas, size);
    } else if (exerciseId == 'grounding_54321') {
      _paintGroundingVectors(canvas, size);
    }
  }

  void _paintBoxVectors(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = themeColor.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;

    const spacing = 50.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        double dotSize =
            2.0 + 1.5 * math.sin(animationValue * 2 * math.pi + (x + y) * 0.01);
        canvas.drawCircle(
          Offset(x, y),
          dotSize,
          paint..style = PaintingStyle.fill,
        );
      }
    }

    // Subtle large squares
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1.0;
    double squareSize = 200.0 + 30.0 * math.sin(animationValue * math.pi);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width * 0.8, size.height * 0.2),
        width: squareSize,
        height: squareSize,
      ),
      paint,
    );

    double squareSize2 = 150.0 + 20.0 * math.cos(animationValue * math.pi);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width * 0.1, size.height * 0.8),
        width: squareSize2,
        height: squareSize2,
      ),
      paint..strokeWidth = 0.5,
    );
  }

  void _paintRelaxVectors(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = themeColor.withValues(alpha: 0.25);

    final center = Offset(size.width * 0.5, size.height * 0.5);
    for (int i = 0; i < 6; i++) {
      double radius = (size.width * 0.3) + (i * 50) + (animationValue * 50);
      if (radius > size.width * 0.9) radius -= size.width * 0.6;

      double opacity = 0.25 * (1.0 - (radius / (size.width * 0.9)));
      canvas.drawCircle(
        center,
        radius,
        paint..color = themeColor.withValues(alpha: opacity.clamp(0.0, 1.0)),
      );
    }
  }

  void _paintGroundingVectors(Canvas canvas, Size size) {
    final paint = Paint()..color = themeColor.withValues(alpha: 0.15);

    for (int i = 0; i < 8; i++) {
      double phase = animationValue + (i * 0.125);
      double x = size.width * (0.1 + 0.8 * math.cos(phase * 2 * math.pi));
      double y = size.height * (0.05 + 0.9 * math.sin(phase * math.pi));

      _drawLeaf(
        canvas,
        Offset(x, y),
        40 + 15 * math.sin(phase * 4),
        phase * 3,
        paint,
      );
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double size,
    double rotation,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final path = Path();
    path.moveTo(0, -size);
    path.quadraticBezierTo(size * 0.6, 0, 0, size);
    path.quadraticBezierTo(-size * 0.6, 0, 0, -size);
    canvas.drawPath(path, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ExerciseSpecificVectorPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

class _BoxBreathingPainter extends CustomPainter {
  final double progress;
  final int phaseIndex;
  final Color themeColor;
  final bool isFingerDown;

  _BoxBreathingPainter({
    required this.progress,
    required this.phaseIndex,
    required this.themeColor,
    required this.isFingerDown,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final RRect rrect = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(32),
    );

    final bgPaint =
        Paint()
          ..color = themeColor.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
    canvas.drawRRect(rrect, bgPaint);

    if (phaseIndex == 0 || phaseIndex == 1) {
      double fillLevel = phaseIndex == 0 ? progress : 1.0;
      final fillRect = Rect.fromLTWH(
        0,
        size.height * (1 - fillLevel),
        size.width,
        size.height * fillLevel,
      );
      final fillPaint = Paint()..color = themeColor.withValues(alpha: 0.05);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(fillRect, fillPaint);
      canvas.restore();
    } else if (phaseIndex == 2 || phaseIndex == 3) {
      double fillLevel = phaseIndex == 2 ? (1.0 - progress) : 0.0;
      final fillRect = Rect.fromLTWH(
        0,
        size.height * (1 - fillLevel),
        size.width,
        size.height * fillLevel,
      );
      final fillPaint = Paint()..color = themeColor.withValues(alpha: 0.05);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRect(fillRect, fillPaint);
      canvas.restore();
    }

    if (isFingerDown) {
      final activePaint =
          Paint()
            ..color = themeColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round;

      final path = Path()..addRRect(rrect);
      final metrics = path.computeMetrics().first;

      double totalLen = metrics.length;
      double phaseLen = totalLen / 4;
      double startDist = phaseIndex * phaseLen;
      double currentDist = startDist + (progress * phaseLen);

      final extractPath = metrics.extractPath(startDist, currentDist);
      canvas.drawPath(extractPath, activePaint);

      final tangent = metrics.getTangentForOffset(currentDist);
      if (tangent != null) {
        // Remove heavy MaskFilter.blur glow, use a layered transparent circle instead.
        final glowPaint =
            Paint()
              ..color = themeColor.withValues(alpha: 0.3)
              ..style = PaintingStyle.fill;
        canvas.drawCircle(tangent.position, 12, glowPaint);
        canvas.drawCircle(tangent.position, 8, Paint()..color = themeColor);
        canvas.drawCircle(tangent.position, 4, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_BoxBreathingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isFingerDown != isFingerDown;
}

class _OrganicBreathingPainter extends CustomPainter {
  final double progress;
  final BreathPhase phase;
  final Color themeColor;
  final bool isFingerDown;

  _OrganicBreathingPainter({
    required this.progress,
    required this.phase,
    required this.themeColor,
    required this.isFingerDown,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.35;

    double scale = 1.0;
    if (phase == BreathPhase.inhale) {
      scale = 1.0 + (progress * 0.4);
    } else if (phase == BreathPhase.exhale) {
      scale = 1.4 - (progress * 0.4);
    } else if (phase == BreathPhase.hold) {
      scale = 1.4;
    }

    canvas.drawCircle(
      center,
      baseRadius * 1.4,
      Paint()
        ..color = themeColor.withValues(alpha: 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final paint = Paint()..color = themeColor.withValues(alpha: 0.15);

    if (isFingerDown) {
      canvas.drawCircle(center, baseRadius * scale, paint);
      // Changed to stroke to avoid massive pixel overdraw on fill-rate limited GPUs
      canvas.drawCircle(
        center,
        baseRadius * scale * 1.05,
        Paint()
          ..color = themeColor.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0,
      );
    } else {
      canvas.drawCircle(
        center,
        baseRadius,
        Paint()..color = themeColor.withValues(alpha: 0.05),
      );
    }
  }

  @override
  bool shouldRepaint(_OrganicBreathingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isFingerDown != isFingerDown;
}

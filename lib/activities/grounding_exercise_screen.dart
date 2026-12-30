import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import '../core/theme/app_theme.dart';
import '../services/analytics_service.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/premium_header.dart';
import '../core/theme/animated_gradient_bg.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DATA — Each sense step in the technique
// ─────────────────────────────────────────────────────────────────────────────

class _SenseStep {
  final int count;
  final String sense;
  final String verb;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String instruction;
  final String hint;
  final String placeholder;
  final bool skippable;

  const _SenseStep({
    required this.count,
    required this.sense,
    required this.verb,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.instruction,
    required this.hint,
    required this.placeholder,
    this.skippable = false,
  });
}

const List<_SenseStep> _senseSteps = [
  _SenseStep(
    count: 5,
    sense: 'SEE',
    verb: 'can see',
    icon: Ionicons.eye_outline,
    color: Color(0xFF6366F1), // Indigo
    bgColor: Color(0xFFEEF2FF),
    instruction: 'Look around slowly.\nNotice things your mind usually skips.',
    hint: 'Details like shadows, textures, reflections, small objects.',
    placeholder: 'I can see...',
    skippable: false,
  ),
  _SenseStep(
    count: 4,
    sense: 'TOUCH',
    verb: 'can touch',
    icon: Ionicons.hand_left_outline,
    color: Color(0xFF10B981), // Emerald
    bgColor: Color(0xFFECFDF5),
    instruction: 'Feel what is physically\naround and under you.',
    hint: 'The texture of your clothes, the surface you\'re sitting on, the warmth of your skin.',
    placeholder: 'I can feel...',
    skippable: false,
  ),
  _SenseStep(
    count: 3,
    sense: 'HEAR',
    verb: 'can hear',
    icon: Ionicons.ear_outline,
    color: Color(0xFF3B82F6), // Blue
    bgColor: Color(0xFFEFF6FF),
    instruction: 'Close your eyes.\nListen for sounds near and far.',
    hint: 'Background hum, distant traffic, your own breathing, nature.',
    placeholder: 'I can hear...',
    skippable: false,
  ),
  _SenseStep(
    count: 2,
    sense: 'SMELL',
    verb: 'can smell',
    icon: Ionicons.water_outline,
    color: Color(0xFF8B5CF6), // Violet
    bgColor: Color(0xFFF5F3FF),
    instruction: 'Breathe in slowly.\nWhat scents reach you?',
    hint: 'Air, fabric, food, wood, your surroundings. Even "nothing" counts.',
    placeholder: 'I can smell...',
    skippable: true,
  ),
  _SenseStep(
    count: 1,
    sense: 'TASTE',
    verb: 'can taste',
    icon: Ionicons.restaurant_outline,
    color: Color(0xFFFB7185), // Rose (Softer than red)
    bgColor: Color(0xFFFFF1F2),
    instruction: 'Run your tongue gently.\nWhat is present in your mouth?',
    hint: 'Water, coffee, toothpaste, or simply the taste of your own mouth.',
    placeholder: 'I can taste...',
    skippable: true,
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class GroundingExerciseScreen extends StatefulWidget {
  const GroundingExerciseScreen({super.key});

  @override
  State<GroundingExerciseScreen> createState() =>
      _GroundingExerciseScreenState();
}

enum _ScreenPhase {
  anxietyCheckIn,
  activeSense,
  breathingTransition,
  completion,
}

class _GroundingExerciseScreenState extends State<GroundingExerciseScreen>
    with TickerProviderStateMixin {
  // Phase
  _ScreenPhase _phase = _ScreenPhase.anxietyCheckIn;
  int _senseIndex = 0;
  final DateTime _startTime = DateTime.now();

  // Anxiety check-in
  int _anxietyBefore = -1; // -1 = not rated
  int _anxietyAfter = -1;

  // Per-sense state
  final List<String> _currentItems = [];
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  bool _inputError = false;

  // Breathing transition
  late AnimationController _breathController;
  late Animation<double> _breathAnimation;
  bool _breathingIn = true;
  int _breathCyclesLeft = 2;

  // Pulse animation for the sense icon
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Entry animation
  late AnimationController _entryController;
  late Animation<double> _entryAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.92, end: 1.08).animate(
          CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
        );

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _breathAnimation = Tween<double>(
      begin: 0.7,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _breathController, curve: Curves.easeInOut));

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _entryAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _entryController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _breathController.dispose();
    _entryController.dispose();
    _inputController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  // ── Navigation helpers ──

  void _skipAnxietyCheckIn() {
    _transitionToSense(0);
  }

  void _setAnxietyBefore(int value) {
    setState(() => _anxietyBefore = value);
    HapticFeedback.selectionClick();
    Future.delayed(const Duration(milliseconds: 300), () {
      _transitionToSense(0);
    });
  }

  void _transitionToSense(int index) {
    setState(() {
      _senseIndex = index;
      _currentItems.clear();
      _inputController.clear();
      _phase = _ScreenPhase.activeSense;
      _inputError = false;
    });
    _entryController.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && _phase == _ScreenPhase.activeSense) {
        _inputFocus.requestFocus();
      }
    });
    HapticFeedback.mediumImpact();
  }

  void _addItem() {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() => _inputError = true);
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() {
      _currentItems.add(text);
      _inputController.clear();
      _inputError = false;
    });
    HapticFeedback.lightImpact();
  }

  void _removeItem(int index) {
    setState(() => _currentItems.removeAt(index));
    HapticFeedback.lightImpact();
  }

  bool get _senseComplete =>
      _currentItems.length >= _senseSteps[_senseIndex].count;

  void _proceedFromSense() {
    if (!_senseComplete) return;
    _inputFocus.unfocus();

    if (_senseIndex < _senseSteps.length - 1) {
      // Start breathing transition
      setState(() => _phase = _ScreenPhase.breathingTransition);
      _breathCyclesLeft = 1;
      _startBreathCycle();
    } else {
      // Done — go to completion
      _finishExercise();
    }
  }

  void _skipSense() {
    _inputFocus.unfocus();
    if (_senseIndex < _senseSteps.length - 1) {
      _startBreathTransition();
    } else {
      _finishExercise();
    }
  }

  void _startBreathTransition() {
    setState(() => _phase = _ScreenPhase.breathingTransition);
    _breathCyclesLeft = 1;
    _startBreathCycle();
  }

  void _startBreathCycle() {
    _breathingIn = true;
    _breathController.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() => _breathingIn = false);
      _breathController.reverse().then((_) {
        if (!mounted) return;
        _breathCyclesLeft--;
        if (_breathCyclesLeft > 0) {
          _startBreathCycle();
        } else {
          // Move to next sense
          _transitionToSense(_senseIndex + 1);
        }
      });
    });
  }

  void _finishExercise() async {
    setState(() => _phase = _ScreenPhase.completion);
    _breathController.stop();
    HapticFeedback.heavyImpact();

    await AnalyticsService.logSession(ActivitySession(
      id: const Uuid().v4(),
      type: 'grounding',
      timestamp: DateTime.now(),
      duration: DateTime.now().difference(_startTime),
      explicitMoodDelta: _anxietyBefore > 0 ? 1 : null,
    ));
  }

  void _setAnxietyAfter(int value) {
    setState(() {
      _anxietyAfter = value;
    });
    HapticFeedback.selectionClick();
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: AnimatedGradientBackground(
        child: Stack(
          children: [
            // Massive decorative vector watermark
            Positioned(
              bottom: -40,
              right: -40,
              child: Icon(
                Ionicons.earth_outline,
                size: 300,
                color: (_phase == _ScreenPhase.activeSense
                        ? _senseSteps[_senseIndex].color
                        : AppTheme.primaryBlue)
                    .withValues(alpha: 0.05),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  PremiumHeader(
                    title: '5-4-3-2-1 Grounding',
                    titleWidget: _phase == _ScreenPhase.activeSense
                        ? _buildSenseProgress()
                        : null,
                    onBack: _confirmExit,
                    showBottomBorder: false,
                  ),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildSenseProgress() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_senseSteps.length, (i) {
        final done = i < _senseIndex;
        final current = i == _senseIndex;
        final step = _senseSteps[i];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: current ? 28 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: done
                  ? step.color.withValues(alpha: 0.5)
                  : current
                      ? step.color
                      : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _ScreenPhase.anxietyCheckIn:
        return _buildAnxietyCheckIn();
      case _ScreenPhase.activeSense:
        return _buildActiveSense();
      case _ScreenPhase.breathingTransition:
        return _buildBreathingTransition();
      case _ScreenPhase.completion:
        return _buildCompletion();
    }
  }

  // ─────────────────────────────────────────────────────────────
  // PHASE 0: Anxiety Check-In
  // ─────────────────────────────────────────────────────────────

  Widget _buildAnxietyCheckIn() {
    return FadeTransition(
      opacity: _entryAnimation,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Intro card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Ionicons.earth_outline,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "5-4-3-2-1 Grounding",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "You'll name things you actually sense around you — "
                    "right now, in this moment. This interrupts the anxiety spiral by giving your brain a real task.",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            const Text(
              "Before we begin",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Rate your anxiety right now (optional). After the exercise, "
              "you can see how much it shifted.",
              style: AppTheme.body16.copyWith(fontSize: 13, height: 1.5),
            ),

            const SizedBox(height: 24),

            // 0-10 slider row
            _buildAnxietyRater(
              selected: _anxietyBefore,
              onSelect: _setAnxietyBefore,
            ),

            const SizedBox(height: 32),

            // Skip option
            Center(
              child: TextButton(
                onPressed: _skipAnxietyCheckIn,
                child: Text(
                  "Skip & start now",
                  style: AppTheme.body16.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnxietyRater({
    required int selected,
    required void Function(int) onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "0 — Completely calm",
              style: AppTheme.tiny12.copyWith(color: AppTheme.textSecondary),
            ),
            Text(
              "10 — Severe anxiety",
              style: AppTheme.tiny12.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(11, (i) {
            final isSelected = selected == i;
            Color dotColor;
            if (i <= 3) {
              dotColor = const Color(0xFF10B981);
            } else if (i <= 6) {
              dotColor = const Color(0xFFF59E0B);
            } else {
              dotColor = const Color(0xFFEF4444);
            }

            return GestureDetector(
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 36 : 28,
                height: isSelected ? 36 : 28,
                decoration: BoxDecoration(
                  color: isSelected ? dotColor : dotColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? dotColor : dotColor.withValues(alpha: 0.3),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: dotColor.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: Text(
                    "$i",
                    style: TextStyle(
                      fontSize: isSelected ? 13 : 11,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : dotColor,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // PHASE 1-5: Active Sense
  // ─────────────────────────────────────────────────────────────

  Widget _buildActiveSense() {
    final step = _senseSteps[_senseIndex];
    final remaining = step.count - _currentItems.length;
    final done = _senseComplete;

    return FadeTransition(
      opacity: _entryAnimation,
      child: GestureDetector(
        onTap: () => _inputFocus.unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sense header
                    _buildSenseHeader(step, remaining, done),

                    const SizedBox(height: 28),

                    // Instruction
                    _buildSenseInstruction(step),

                    const SizedBox(height: 24),

                    // Items collected so far
                    if (_currentItems.isNotEmpty) ...[
                      _buildCollectedItems(step),
                      const SizedBox(height: 20),
                    ],

                    // Input area (hidden when complete)
                    if (!done) _buildInputArea(step),

                    if (done) _buildSenseCompleteCard(step),

                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

            // Bottom CTA
            _buildSenseBottomCTA(step, done),
          ],
        ),
      ),
    );
  }

  Widget _buildSenseHeader(_SenseStep step, int remaining, bool done) {
    return Row(
      children: [
        // Animated sense icon
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: done ? 1.0 : _pulseAnimation.value,
              child: child,
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: step.bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(step.icon, color: step.color, size: 28),
          ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.sense,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: step.color,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                done
                    ? "All ${step.count} found ✓"
                    : "$remaining more ${remaining == 1 ? 'item' : 'items'} to name",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),

        // Count badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: done ? step.color : step.bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            "${_currentItems.length}/${step.count}",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: done ? Colors.white : step.color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSenseInstruction(_SenseStep step) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: step.bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: step.color.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step.instruction,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: step.color,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Hint: ${step.hint}",
            style: TextStyle(
              fontSize: 12,
              color: step.color.withValues(alpha: 0.7),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectedItems(_SenseStep step) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "What you've found:",
          style: AppTheme.tiny12.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_currentItems.length, (i) {
            return GestureDetector(
              onLongPress: () => _removeItem(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: step.color,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: step.color.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Ionicons.checkmark_circle,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _currentItems[i],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Text(
          "Long-press to remove",
          style: AppTheme.tiny12.copyWith(
            color: AppTheme.textLight,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildInputArea(_SenseStep step) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _inputError
                        ? const Color(0xFFEF4444)
                        : step.color.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: step.color.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _inputController,
                  focusNode: _inputFocus,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _addItem(),
                  onChanged: (_) {
                    if (_inputError) setState(() => _inputError = false);
                  },
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: step.placeholder,
                    hintStyle: AppTheme.body16.copyWith(
                      fontSize: 14,
                      color: AppTheme.textLight,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _addItem,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: step.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: step.color.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Ionicons.add, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
        if (_inputError) ...[
          const SizedBox(height: 8),
          Text(
            "Type something you actually notice",
            style: TextStyle(
              fontSize: 12,
              color: const Color(0xFFEF4444).withValues(alpha: 0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSenseCompleteCard(_SenseStep step) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: step.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: step.color.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Ionicons.sparkles, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Nice — all found!",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _senseIndex < _senseSteps.length - 1
                      ? "One deep breath, then we move to the next sense."
                      : "You've completed all five senses.",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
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

  Widget _buildSenseBottomCTA(_SenseStep step, bool done) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _proceedFromSense,
                style: ElevatedButton.styleFrom(
                  backgroundColor: step.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _senseIndex < _senseSteps.length - 1
                      ? "Next Sense →"
                      : "Finish Exercise",
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ] else ...[
            Row(
              children: [
                if (step.skippable)
                  Expanded(
                    child: TextButton(
                      onPressed: _skipSense,
                      child: Text(
                        "Skip this sense",
                        style: TextStyle(
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                if (step.skippable) const SizedBox(width: 8),
                Expanded(
                  flex: step.skippable ? 2 : 1,
                  child: ElevatedButton.icon(
                    onPressed: _addItem,
                    icon: const Icon(Ionicons.add_circle_outline, size: 18),
                    label: const Text("Add item"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: step.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // BREATHING TRANSITION
  // ─────────────────────────────────────────────────────────────

  Widget _buildBreathingTransition() {
    final nextStep = _senseSteps[_senseIndex + 1];

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Take a breath",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Breathing circle
            AnimatedBuilder(
              animation: _breathController,
              builder: (context, child) {
                return Container(
                  width: 140 * _breathAnimation.value,
                  height: 140 * _breathAnimation.value,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _breathingIn ? "Breathe in..." : "Breathe out...",
                        key: ValueKey(_breathingIn),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 48),

            Text(
              "Up next",
              style: AppTheme.tiny12.copyWith(
                color: AppTheme.textSecondary,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: nextStep.bgColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(nextStep.icon, color: nextStep.color, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    "${nextStep.count} things you can ${nextStep.verb}",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: nextStep.color,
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

  // ─────────────────────────────────────────────────────────────
  // COMPLETION
  // ─────────────────────────────────────────────────────────────

  Widget _buildCompletion() {
    final improvement = _anxietyBefore >= 0 && _anxietyAfter >= 0
        ? _anxietyBefore - _anxietyAfter
        : null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Success card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Ionicons.earth,
                    size: 52,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "You're grounded.",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "You just pulled your brain out of the spiral and into reality. "
                  "That's exactly what this technique is designed to do.",
                  textAlign: TextAlign.center,
                  style: AppTheme.body16.copyWith(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Improvement display
          if (improvement != null) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: improvement > 0
                      ? [const Color(0xFFECFDF5), const Color(0xFFD1FAE5)]
                      : improvement == 0
                          ? [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)]
                          : [const Color(0xFFFEF2F2), const Color(0xFFFEE2E2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    improvement > 0
                        ? Ionicons.trending_down
                        : improvement == 0
                            ? Ionicons.remove_circle_outline
                            : Ionicons.trending_up,
                    color: improvement > 0
                        ? const Color(0xFF059669)
                        : improvement == 0
                            ? AppTheme.primaryBlue
                            : const Color(0xFFDC2626),
                    size: 24,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          improvement > 0
                              ? "Anxiety dropped by $improvement points"
                              : improvement == 0
                                  ? "Anxiety stayed the same"
                                  : "Anxiety rose by ${improvement.abs()} points",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: improvement > 0
                                ? const Color(0xFF065F46)
                                : improvement == 0
                                    ? AppTheme.textPrimary
                                    : const Color(0xFF991B1B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          improvement > 0
                              ? "That shift is the technique working. The more you practice, the faster it works."
                              : improvement == 0
                                  ? "Sometimes one round isn't enough. Try repeating the exercise."
                                  : "That's okay. Sometimes anxiety peaks before it drops. Consider repeating.",
                          style: TextStyle(
                            fontSize: 12,
                            color: improvement > 0
                                ? const Color(0xFF065F46).withValues(alpha: 0.8)
                                : AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Post-anxiety check (only if they rated before)
          if (_anxietyBefore >= 0 && _anxietyAfter < 0) ...[
            const Text(
              "How do you feel now?",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Rate your anxiety again to see the shift.",
              style: AppTheme.body16.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),
            _buildAnxietyRater(
              selected: _anxietyAfter,
              onSelect: _setAnxietyAfter,
            ),
            const SizedBox(height: 24),
          ],

          // Sense summary
          _buildSenseSummary(),

          const SizedBox(height: 32),

          // Action buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // Restart
                setState(() {
                  _phase = _ScreenPhase.anxietyCheckIn;
                  _senseIndex = 0;
                  _currentItems.clear();
                  _inputController.clear();
                  _anxietyBefore = -1;
                  _anxietyAfter = -1;
                });
                _entryController.forward(from: 0);
              },
              icon: const Icon(Ionicons.refresh_outline, size: 18),
              label: const Text("Do it again"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                  color: Color(0xFFF59E0B),
                  width: 1.5,
                ),
                foregroundColor: const Color(0xFFF59E0B),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                "Return to Activities",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSenseSummary() {
    // We can't store all responses easily across senses (they clear),
    // but we can show a summary of the senses completed
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Senses engaged",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _senseSteps.map((s) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: s.bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(s.icon, color: s.color, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    "${s.count} ${s.sense.toLowerCase()}",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: s.color,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────────

  Future<void> _confirmExit() async {
    if (_phase == _ScreenPhase.anxietyCheckIn ||
        _phase == _ScreenPhase.completion) {
      Navigator.pop(context);
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          "Leave exercise?",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text(
          "Your progress won't be saved, but you can always come back.",
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Stay", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Leave"),
          ),
        ],
      ),
    );
    if (result == true && mounted) Navigator.pop(context);
  }
}

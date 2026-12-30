import 'package:remind/offline.dart';
import 'package:flutter/material.dart';

enum ExerciseType { breathing, grounding }

enum BreathPhase { inhale, hold, exhale }

class BreathStep {
  final BreathPhase phase;
  final Duration duration;
  final String instruction;
  final String subInstruction;

  const BreathStep({
    required this.phase,
    required this.duration,
    required this.instruction,
    this.subInstruction = '',
  });
}

class GroundingStep {
  final String sense;
  final int count;
  final IconData icon;
  final String instruction;

  const GroundingStep({
    required this.sense,
    required this.count,
    required this.icon,
    required this.instruction,
  });
}

class ExerciseConfig {
  final String id;
  final String title;
  final String description;
  final ExerciseType type;
  final Color themeColor;
  final String benefits;

  // For Breathing Mode
  final List<BreathStep>? breathPattern;

  // For Grounding Mode
  final List<GroundingStep>? groundingSteps;
  final String articleUrl;

  const ExerciseConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.themeColor,
    required this.benefits,
    this.breathPattern,
    this.groundingSteps,
    required this.articleUrl,
  });

  // Predefined Verified Exercises
  static const boxBreathing = ExerciseConfig(
    id: 'box_breathing',
    title: 'Box Breathing',
    description: 'Immediate nervous system calm',
    type: ExerciseType.breathing,
    themeColor: Color(0xFF3B82F6), // Calm Blue
    benefits:
        'Resets the nervous system by balancing oxygen and carbon dioxide levels. It lowers cortisol and improves focus by engaging the diaphragm.',
    articleUrl: 'https://www.webmd.com/balance/what-is-box-breathing',
    breathPattern: [
      BreathStep(
        phase: BreathPhase.inhale,
        duration: Duration(seconds: 4),
        instruction: 'Inhale',
        subInstruction: 'Through Nose',
      ),
      BreathStep(
        phase: BreathPhase.hold,
        duration: Duration(seconds: 4),
        instruction: 'Hold',
        subInstruction: 'Keep Still',
      ),
      BreathStep(
        phase: BreathPhase.exhale,
        duration: Duration(seconds: 4),
        instruction: 'Exhale',
        subInstruction: 'Through Mouth',
      ),
      BreathStep(
        phase: BreathPhase.hold,
        duration: Duration(seconds: 4),
        instruction: 'Hold',
        subInstruction: 'Relax lungs',
      ),
    ],
  );

  static const breathing478 = ExerciseConfig(
    id: '478_breathing',
    title: '4-7-8 Breathing',
    description: 'Deep calm for the nervous system',
    type: ExerciseType.breathing,
    themeColor: Color(0xFF8B5CF6), // Relaxing Purple
    benefits:
        'It naturally calms the nervous system. Breathing out slowly activates the vagus nerve, helping lower heart rate and blood pressure.',
    articleUrl: 'https://health.clevelandclinic.org/4-7-8-breathing',
    breathPattern: [
      BreathStep(
        phase: BreathPhase.inhale,
        duration: Duration(seconds: 4),
        instruction: 'Inhale',
        subInstruction: 'Through Nose',
      ),
      BreathStep(
        phase: BreathPhase.hold,
        duration: Duration(seconds: 7),
        instruction: 'Hold',
        subInstruction: 'Calm Mind',
      ),
      BreathStep(
        phase: BreathPhase.exhale,
        duration: Duration(seconds: 8),
        instruction: 'Exhale',
        subInstruction: 'Through Mouth',
      ),
    ],
  );

  static const grounding54321 = ExerciseConfig(
    id: 'grounding_54321',
    title: 'Grounding Exercise',
    description: 'The 5-4-3-2-1 technique',
    type: ExerciseType.grounding,
    themeColor: Color(0xFFF59E0B), // Warm Amber/Orange
    benefits:
        'Forces your brain to switch from internal obsessive thoughts to external physical reality, effectively short-circuiting a panic attack or spiral.',
    articleUrl:
        'https://stellamentalhealth.com/resources/54321-grounding-technique',
    groundingSteps: [
      GroundingStep(
        sense: 'See',
        count: 5,
        icon: Icons.visibility_outlined,
        instruction: 'Find 5 things you can see',
      ),
      GroundingStep(
        sense: 'Touch',
        count: 4,
        icon: Icons.back_hand_outlined,
        instruction: 'Find 4 things you can touch',
      ),
      GroundingStep(
        sense: 'Hear',
        count: 3,
        icon: Icons.hearing_outlined,
        instruction: 'Find 3 things you can hear',
      ),
      GroundingStep(
        sense: 'Smell',
        count: 2,
        icon: Icons.air_outlined,
        instruction: 'Find 2 things you can smell',
      ),
      GroundingStep(
        sense: 'Taste',
        count: 1,
        icon: Icons.restaurant_menu_outlined,
        instruction: 'Find 1 thing you can taste',
      ),
    ],
  );
}

import 'package:remind/offline.dart';
import 'dart:async';
import 'dart:math' show sin, pi, Random;

import 'package:flutter/material.dart';


import '../core/theme/app_theme.dart';
import '../core/utils/premium_header.dart';

// ─── Color Palette (Hangman-local for game-specific colors) ───
class HangmanTheme {
  static const Color successGreen = Color(0xFF2ECC71);
  static const Color skinColor = Color(0xFFFFDBAC);
  static const Color shirtColor = Color(0xFF5B8FD8);
  static const Color pantsColor = Color(0xFF34495E);
  static const Color shoeColor = Color(0xFF2C3E50);
  static const Color trophyGold = Color(0xFFFFB800);
}

// ─── Game Data ───
class WordData {
  final String word;
  final String category;
  final List<String> clues;
  const WordData(this.word, this.category, this.clues);
}

// ─── Word List ───
final List<WordData> wordList = [
  const WordData("ELEPHANT", "Animal", [
    "The largest land animal with a trunk",
    "It has 3 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("GALAXY", "Space", [
    "A massive system of stars, gas, and dust",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("PYRAMID", "History", [
    "An ancient triangular structure from Egypt",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("BUTTERFLY", "Insect", [
    "An insect with colorful wings",
    "It has 2 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("VOLCANO", "Nature", [
    "A mountain that erupts lava",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("ORCHESTRA", "Music", [
    "A large group of musicians playing together",
    "It has 3 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("TELESCOPE", "Science", [
    "An instrument to see distant stars",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("HURRICANE", "Weather", [
    "A violent tropical storm with wind",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("KANGAROO", "Animal", [
    "An Australian animal that hops",
    "It has 4 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("LABORATORY", "Science", [
    "A room for scientific experiments",
    "It has 4 vowels.",
    "It is a 10 letter word.",
  ]),
  const WordData("MICROSCOPE", "Science", [
    "Tool to see very small things",
    "It has 4 vowels.",
    "It is a 10 letter word.",
  ]),
  const WordData("ASTRONAUT", "Space", [
    "A person who travels to space",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("DINOSAUR", "History", [
    "An extinct giant reptile",
    "It has 4 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("UMBRELLA", "Object", [
    "Used to protect from rain or sun",
    "It has 3 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("CHOCOLATE", "Food", [
    "A sweet treat made from cocoa",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("ADVENTURE", "Concept", [
    "An exciting or daring experience",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("JUNGLE", "Nature", [
    "A dense forest in tropical regions",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("RAINBOW", "Nature", [
    "Colorful arc seen after rain",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("WHISPER", "Action", [
    "Speaking very softly",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("MYSTERY", "Concept", [
    "Something difficult to explain or solve",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("CASTLE", "History", [
    "A large fortified building from medieval times",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("DIAMOND", "Object", [
    "The hardest natural gemstone",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("FESTIVAL", "Event", [
    "A celebration with events and performances",
    "It has 3 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("GLACIER", "Nature", [
    "A slow-moving river of ice",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("HARMONY", "Music", [
    "A pleasing combination of musical notes",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("ISLAND", "Geography", [
    "Land surrounded by water on all sides",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("JOURNEY", "Action", [
    "Traveling from one place to another",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("KINGDOM", "History", [
    "A territory ruled by a king or queen",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("LIBRARY", "Place", [
    "A building full of books to read",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("MEADOW", "Nature", [
    "A field of grass and wildflowers",
    "It has 3 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("NOTEBOOK", "Object", [
    "A book of blank pages for writing",
    "It has 4 vowels.",
    "It is a 8 letter word.",
  ]),
  const WordData("OXYGEN", "Science", [
    "The gas we need to breathe",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("PALACE", "History", [
    "A grand residence for royalty",
    "It has 3 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("QUARTZ", "Object", [
    "A common hard mineral crystal",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("ROBOT", "Technology", [
    "A machine that can perform tasks automatically",
    "It has 2 vowels.",
    "It is a 5 letter word.",
  ]),
  const WordData("SAHARA", "Geography", [
    "The world's largest hot desert",
    "It has 3 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("TORNADO", "Weather", [
    "A rapidly rotating column of air",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("UNICORN", "Mythology", [
    "A mythical horse with a single horn",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("VAMPIRE", "Mythology", [
    "A mythical creature that drinks blood",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("WIZARD", "Fantasy", [
    "A person who practices magic",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("YACHT", "Vehicle", [
    "A large luxury boat or sailing ship",
    "It has 1 vowels.",
    "It is a 5 letter word.",
  ]),
  const WordData("ZEBRA", "Animal", [
    "An African animal with black and white stripes",
    "It has 2 vowels.",
    "It is a 5 letter word.",
  ]),
  const WordData("BRIDGE", "Structure", [
    "A structure built to cross over something",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("CANYON", "Geography", [
    "A deep valley with steep sides",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("DESERT", "Geography", [
    "A dry barren area with little rain",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("EMERALD", "Object", [
    "A precious green gemstone",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("FOSSIL", "History", [
    "Remains of ancient living things",
    "It has 2 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("GUITAR", "Music", [
    "A stringed musical instrument",
    "It has 3 vowels.",
    "It is a 6 letter word.",
  ]),
  const WordData("HORIZON", "Nature", [
    "The line where earth meets sky",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("ICEBERG", "Nature", [
    "A large floating mass of ice",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("JOURNAL", "Object", [
    "A daily record of news or experiences",
    "It has 3 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("MOUNTAIN", "Nature", [
    "A large natural elevation of the earth's surface",
    "It has 4 vowels.",
    "It is an 8 letter word.",
  ]),
  const WordData("OCEAN", "Nature", [
    "A very large expanse of sea",
    "It has 3 vowels.",
    "It is a 5 letter word.",
  ]),
  const WordData("MEDITATE", "Wellness", [
    "To focus one's mind for a period of time",
    "It has 4 vowels.",
    "It is an 8 letter word.",
  ]),
  const WordData("GRATITUDE", "Wellness", [
    "The quality of being thankful",
    "It has 4 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("RESILIENCE", "Psychology", [
    "The capacity to recover quickly from difficulties",
    "It has 4 vowels.",
    "It is a 10 letter word.",
  ]),
  const WordData("HAPPINESS", "Emotion", [
    "The state of being joyful",
    "It has 3 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("EMPATHY", "Emotion", [
    "The ability to understand and share the feelings of another",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("COMPASSION", "Emotion", [
    "Sympathetic pity and concern for the sufferings of others",
    "It has 4 vowels.",
    "It is a 10 letter word.",
  ]),
  const WordData("MINDFUL", "Wellness", [
    "Conscious or aware of something",
    "It has 2 vowels.",
    "It is a 7 letter word.",
  ]),
  const WordData("SERENITY", "Emotion", [
    "The state of being calm, peaceful, and untroubled",
    "It has 3 vowels.",
    "It is an 8 letter word.",
  ]),
  const WordData("OPTIMISM", "Psychology", [
    "Hopefulness and confidence about the future",
    "It has 3 vowels.",
    "It is an 8 letter word.",
  ]),
  const WordData("SYMPHONY", "Music", [
    "An elaborate musical composition for full orchestra",
    "It has 1 vowel.",
    "It is an 8 letter word.",
  ]),
  const WordData("ASTRONOMY", "Science", [
    "The branch of science which deals with celestial objects",
    "It has 3 vowels.",
    "It is a 9 letter word.",
  ]),
  const WordData("PHILOSOPHY", "Study", [
    "The study of the fundamental nature of knowledge",
    "It has 3 vowels.",
    "It is a 10 letter word.",
  ]),
  const WordData("COURAGE", "Virtue", [
    "The ability to do something that frightens one",
    "It has 4 vowels.",
    "It is a 7 letter word.",
  ]),
];

class HangmanGameScreen extends StatefulWidget {
  const HangmanGameScreen({super.key});
  @override
  State<HangmanGameScreen> createState() => _HangmanGameScreenState();
}

class _HangmanGameScreenState extends State<HangmanGameScreen>
    with SingleTickerProviderStateMixin {
  late String currentWord;
  late String currentCategory;
  late List<String> currentClues;
  final Set<String> guessedLetters = {};

  int wrongGuesses = 0;
  int wins = 0;
  bool gameOver = false;
  bool won = false;

  int cluesRevealed = 1;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(_shakeController);
    _initGame();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _cancelHintTimer();
    super.dispose();
  }

  void _cancelHintTimer() {
    // No longer using hint timer
  }

  void _initGame() {
    final random = Random();
    final item = wordList[random.nextInt(wordList.length)];
    _cancelHintTimer();
    setState(() {
      currentWord = item.word;
      currentCategory = item.category;
      currentClues = item.clues;
      guessedLetters.clear();
      wrongGuesses = 0;
      gameOver = false;
      won = false;
      cluesRevealed = 1;
    });
  }

  void _handleGuess(String letter) {
    if (gameOver || guessedLetters.contains(letter)) return;
    setState(() {
      guessedLetters.add(letter);
      if (currentWord.contains(letter)) {
        _checkWin();
      } else {
        wrongGuesses++;
        _shakeController.forward(from: 0);
        if (wrongGuesses >= 6) {
          gameOver = true;
          won = false;
        }
      }
    });
  }

  void _checkWin() {
    final allRevealed = currentWord
        .split('')
        .every((ch) => guessedLetters.contains(ch));
    if (allRevealed) {
      gameOver = true;
      won = true;
      wins++;
    }
  }

  void _revealClue() {
    if (gameOver) return;
    if (cluesRevealed < currentClues.length) {
      setState(() {
        cluesRevealed++;
      });
    }
  }

  void _revealLetter() {
    if (gameOver || wrongGuesses >= 5) {
      return; // Can't use letter hint if it would hang the player entirely
    }
    final unrevealed =
        currentWord
            .split('')
            .where((ch) => !guessedLetters.contains(ch))
            .toSet()
            .toList();
    if (unrevealed.isNotEmpty) {
      setState(() {
        wrongGuesses++; // Costs a body part
        _shakeController.forward(from: 0);
        final randomLetter = unrevealed[Random().nextInt(unrevealed.length)];
        guessedLetters.add(randomLetter);
        _checkWin();
        if (wrongGuesses >= 6) {
          gameOver = true;
          won = false;
        }
      });
    }
  }

  void _showGameOverDialog() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (context) => GameOverDialog(
              won: won,
              word: currentWord,
              wins: wins,
              onPlayAgain: () {
                Navigator.pop(context);
                _initGame();
              },
            ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (gameOver) {
      _showGameOverDialog();
    }
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;
    final availableWidth = screenWidth - 32;
    // Calculate keyWidth more robustly to avoid overflow on edge-case screen sizes
    final maxKeyWidthAllowed = (availableWidth - 44) / 10.0;
    final keyWidth = maxKeyWidthAllowed.clamp(24.0, 34.0).floorToDouble();
    final keyHeight = isSmallScreen ? 42.0 : 44.0;
    final keyFontSize = isSmallScreen ? 14.0 : 15.0;
    final slotWidth = isSmallScreen ? 28.0 : 34.0;
    final slotHeight = isSmallScreen ? 36.0 : 44.0;
    final slotFontSize = isSmallScreen ? 18.0 : 22.0;

    return Scaffold(
      appBar: PremiumHeader(
        title: 'Mindful Hangman',
        onBack: () => Navigator.pop(context),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    'Guess the word before it is too late!',
                    style: AppTheme.body16,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) {
                      final shakeOffset =
                          wrongGuesses > 0
                              ? sin(_shakeAnimation.value * pi * 4) *
                                  4 *
                                  (1 - _shakeAnimation.value)
                              : 0.0;
                      return Transform.translate(
                        offset: Offset(shakeOffset, 0),
                        child: child,
                      );
                    },
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        color: AppTheme.infoCardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.borderGrey,
                          width: 2,
                        ),
                      ),
                      child: CustomPaint(
                        size: const Size(180, 180),
                        painter: Hangman2DPainter(wrongGuesses: wrongGuesses),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _StatusPill(label: 'Wrong: ', value: '$wrongGuesses/6'),
                      _StatusPill(label: 'Wins: ', value: '$wins'),
                      _StatusPill(
                        label: 'Clues: ',
                        value: '$cluesRevealed/${currentClues.length}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x1F5B8FD8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Topic: $currentCategory',
                      style: TextStyle(fontFamily:'Outfit',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryBlue,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        currentWord.split('').map((ch) {
                          final isRevealed = guessedLetters.contains(ch);
                          return _LetterSlot(
                            letter: isRevealed ? ch : '',
                            isRevealed: isRevealed,
                            width: slotWidth,
                            height: slotHeight,
                            fontSize: slotFontSize,
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // ─── UPDATED HINT SECTION ───
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.infoCardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderGrey),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < cluesRevealed; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i < cluesRevealed - 1 ? 6 : 0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '💡',
                                    style: TextStyle(fontSize: 14),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      currentClues[i],
                                      style: AppTheme.body16.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textSecondary,
                                        fontStyle: FontStyle.italic,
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

                  if (!gameOver)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed:
                              cluesRevealed >= currentClues.length
                                  ? null
                                  : _revealClue,
                          icon: Icon(
                            cluesRevealed >= currentClues.length
                                ? Icons.block
                                : Icons.lightbulb_outline,
                            size: 16,
                            color:
                                cluesRevealed >= currentClues.length
                                    ? AppTheme.textLight
                                    : AppTheme.primaryBlue,
                          ),
                          label: Text(
                            cluesRevealed >= currentClues.length
                                ? 'No more clues'
                                : 'Reveal Clue (Free)',
                            style: AppTheme.body16.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  cluesRevealed >= currentClues.length
                                      ? AppTheme.textLight
                                      : AppTheme.primaryBlue,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            backgroundColor:
                                cluesRevealed >= currentClues.length
                                    ? AppTheme.infoCardBg
                                    : const Color(0x0F5B8FD8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: wrongGuesses >= 5 ? null : _revealLetter,
                          icon: Icon(
                            wrongGuesses >= 5 ? Icons.block : Icons.text_format,
                            size: 16,
                            color:
                                wrongGuesses >= 5
                                    ? AppTheme.textLight
                                    : AppTheme.errorRed,
                          ),
                          label: Text(
                            'Letter Hint (Costs 1 ❤️)',
                            style: AppTheme.body16.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  wrongGuesses >= 5
                                      ? AppTheme.textLight
                                      : AppTheme.errorRed,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            backgroundColor:
                                wrongGuesses >= 5
                                    ? AppTheme.infoCardBg
                                    : const Color(0x14FF5252),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),

                  _QWERTYKeyboard(
                    guessedLetters: guessedLetters,
                    currentWord: currentWord,
                    onGuess: (letter) => _handleGuess(letter),
                    gameOver: gameOver,
                    keyWidth: keyWidth,
                    keyHeight: keyHeight,
                    keyFontSize: keyFontSize,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LetterSlot extends StatelessWidget {
  final String letter;
  final bool isRevealed;
  final double width;
  final double height;
  final double fontSize;
  const _LetterSlot({
    required this.letter,
    required this.isRevealed,
    required this.width,
    required this.height,
    required this.fontSize,
  });
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isRevealed ? const Color(0x0F5B8FD8) : Colors.transparent,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        border: Border(
          bottom: BorderSide(
            color: isRevealed ? AppTheme.primaryBlue : AppTheme.borderGrey,
            width: 3,
          ),
        ),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child:
              isRevealed
                  ? Text(
                    letter,
                    key: ValueKey(letter),
                    style: TextStyle(fontFamily:'Outfit',
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryBlue,
                    ),
                  )
                  : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatusPill({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.infoCardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontFamily:'Outfit',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
          children: [
            TextSpan(text: label),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: AppTheme.primaryBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QWERTYKeyboard extends StatelessWidget {
  final Set<String> guessedLetters;
  final String currentWord;
  final Function(String) onGuess;
  final bool gameOver;
  final double keyWidth;
  final double keyHeight;
  final double keyFontSize;
  const _QWERTYKeyboard({
    required this.guessedLetters,
    required this.currentWord,
    required this.onGuess,
    required this.gameOver,
    required this.keyWidth,
    required this.keyHeight,
    required this.keyFontSize,
  });
  final List<String> rows = const ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];
  @override
  Widget build(BuildContext context) {
    return Column(
      children:
          rows.map((row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    row.split('').map((letter) {
                      final isGuessed = guessedLetters.contains(letter);
                      final isCorrect =
                          isGuessed && currentWord.contains(letter);
                      final isWrong =
                          isGuessed && !currentWord.contains(letter);
                      Color bgColor = Colors.white;
                      Color borderColor = AppTheme.borderGrey;
                      Color textColor = AppTheme.textPrimary;
                      if (isCorrect) {
                        bgColor = const Color(0x1F2ECC71);
                        borderColor = HangmanTheme.successGreen;
                        textColor = HangmanTheme.successGreen;
                      } else if (isWrong) {
                        bgColor = const Color(0x14FF5252);
                        borderColor = AppTheme.errorRed;
                        textColor = AppTheme.errorRed;
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap:
                                gameOver || isGuessed
                                    ? null
                                    : () => onGuess(letter),
                            borderRadius: BorderRadius.circular(8),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: keyWidth,
                              height: keyHeight,
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: borderColor,
                                  width: 1.5,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  letter,
                                  style: TextStyle(fontFamily:'Outfit',
                                    fontSize: keyFontSize,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            );
          }).toList(),
    );
  }
}

class GameOverDialog extends StatelessWidget {
  final bool won;
  final String word;
  final int wins;
  final VoidCallback onPlayAgain;
  const GameOverDialog({
    super.key,
    required this.won,
    required this.word,
    required this.wins,
    required this.onPlayAgain,
  });
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0x33243447),
              blurRadius: 60,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color:
                        won ? const Color(0x1FFFB800) : const Color(0x14FF5252),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      won
                          ? Icons.emoji_events_rounded
                          : Icons.sentiment_very_dissatisfied_rounded,
                      size: 44,
                      color: won ? HangmanTheme.trophyGold : AppTheme.errorRed,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (won) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x1F2ECC71),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: HangmanTheme.successGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$wins Win Streak',
                          style: TextStyle(fontFamily:'Outfit',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: HangmanTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  won ? 'You Won!' : 'Game Over',
                  style: TextStyle(fontFamily:'Outfit',
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: won ? HangmanTheme.successGreen : AppTheme.errorRed,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  won
                      ? 'Great job! The word was $word.'
                      : 'The word was $word. Better luck next time!',
                  style: AppTheme.body16,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onPlayAgain,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text('Play Again', style: AppTheme.button18),
                  ),
                ),
              ],
            ),
            Positioned(
              top: -16,
              right: -16,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Hangman2DPainter extends CustomPainter {
  final int wrongGuesses;
  Hangman2DPainter({required this.wrongGuesses});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 260;
    canvas.scale(scale, scale);

    final gallowsPaint =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      const Offset(20, 240),
      const Offset(180, 240),
      gallowsPaint,
    );
    canvas.drawLine(const Offset(40, 240), const Offset(40, 20), gallowsPaint);
    canvas.drawLine(const Offset(40, 20), const Offset(140, 20), gallowsPaint);
    canvas.drawLine(const Offset(140, 20), const Offset(140, 38), gallowsPaint);

    if (wrongGuesses >= 1) _drawHead(canvas);
    if (wrongGuesses >= 2) _drawBody(canvas);
    if (wrongGuesses >= 3) _drawLeftArm(canvas);
    if (wrongGuesses >= 4) _drawRightArm(canvas);
    if (wrongGuesses >= 5) _drawLeftLeg(canvas);
    if (wrongGuesses >= 6) _drawRightLeg(canvas);
  }

  void _drawHead(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.skinColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    canvas.drawCircle(const Offset(140, 62), 20, paint);
    canvas.drawCircle(const Offset(140, 62), 20, stroke);

    canvas.drawCircle(
      const Offset(133, 57),
      2,
      Paint()..color = AppTheme.textPrimary,
    );
    canvas.drawCircle(
      const Offset(147, 57),
      2,
      Paint()..color = AppTheme.textPrimary,
    );

    final mouthPath = Path();
    if (wrongGuesses >= 4) {
      mouthPath.moveTo(132, 70);
      mouthPath.quadraticBezierTo(140, 65, 148, 70);
    } else {
      mouthPath.moveTo(132, 68);
      mouthPath.quadraticBezierTo(140, 74, 148, 68);
    }
    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = AppTheme.textPrimary
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawBody(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.shirtColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(120, 82, 40, 50),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, paint);
    canvas.drawRRect(rect, stroke);

    canvas.drawCircle(
      const Offset(140, 95),
      1.5,
      Paint()..color = Colors.white.withOpacity( 0.6),
    );
    canvas.drawCircle(
      const Offset(140, 108),
      1.5,
      Paint()..color = Colors.white.withOpacity( 0.6),
    );
    canvas.drawCircle(
      const Offset(140, 121),
      1.5,
      Paint()..color = Colors.white.withOpacity( 0.6),
    );
  }

  void _drawLeftArm(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.shirtColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(120, 88);
    path.lineTo(95, 108);
    path.lineTo(90, 130);
    path.lineTo(98, 128);
    path.lineTo(103, 110);
    path.lineTo(120, 98);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, stroke);

    canvas.drawCircle(
      const Offset(94, 132),
      5,
      Paint()
        ..color = HangmanTheme.skinColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(const Offset(94, 132), 5, stroke);
  }

  void _drawRightArm(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.shirtColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(160, 88);
    path.lineTo(185, 108);
    path.lineTo(190, 130);
    path.lineTo(182, 128);
    path.lineTo(177, 110);
    path.lineTo(160, 98);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, stroke);

    canvas.drawCircle(
      const Offset(186, 132),
      5,
      Paint()
        ..color = HangmanTheme.skinColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(const Offset(186, 132), 5, stroke);
  }

  void _drawLeftLeg(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.pantsColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(124, 132);
    path.lineTo(118, 178);
    path.lineTo(132, 182);
    path.lineTo(136, 140);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, stroke);

    final shoe = RRect.fromRectAndRadius(
      const Rect.fromLTWH(112, 180, 24, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      shoe,
      Paint()
        ..color = HangmanTheme.shoeColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(shoe, stroke);
  }

  void _drawRightLeg(Canvas canvas) {
    final paint =
        Paint()
          ..color = HangmanTheme.pantsColor
          ..style = PaintingStyle.fill;
    final stroke =
        Paint()
          ..color = AppTheme.textPrimary
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(156, 132);
    path.lineTo(162, 178);
    path.lineTo(148, 182);
    path.lineTo(144, 140);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, stroke);

    final shoe = RRect.fromRectAndRadius(
      const Rect.fromLTWH(144, 180, 24, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      shoe,
      Paint()
        ..color = HangmanTheme.shoeColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(shoe, stroke);
  }

  @override
  bool shouldRepaint(covariant Hangman2DPainter oldDelegate) {
    return oldDelegate.wrongGuesses != wrongGuesses;
  }
}

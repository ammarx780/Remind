import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import '../core/utils/premium_header.dart';

class TicTacToeScreen extends StatefulWidget {
  const TicTacToeScreen({super.key});

  @override
  State<TicTacToeScreen> createState() => _TicTacToeScreenState();
}

class _TicTacToeScreenState extends State<TicTacToeScreen>
    with TickerProviderStateMixin {
  List<String> board = List.filled(9, "");
  bool xTurn = true;
  String winner = "";
  List<int>? winningIndices;
  bool vsBot = true;
  bool isBotThinking = false;

  late AnimationController _lineController;
  late Animation<double> _lineAnimation;
  late AnimationController _overlayController;

  @override
  void initState() {
    super.initState();
    _lineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _lineAnimation = CurvedAnimation(
      parent: _lineController,
      curve: Curves.easeInOutQuart,
    );
    _overlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _lineController.dispose();
    _overlayController.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (board[index] == "" && winner == "" && !isBotThinking) {
      _makeMove(index);
    }
  }

  void _makeMove(int index) {
    setState(() {
      board[index] = xTurn ? "X" : "O";
      xTurn = !xTurn;
      _checkWinner();
    });

    if (winner == "" && vsBot && !xTurn) {
      _triggerBotMove();
    }
  }

  void _triggerBotMove() {
    setState(() => isBotThinking = true);

    Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      int bestMove = _findBestMove();
      if (bestMove != -1) {
        _makeMove(bestMove);
      }
      setState(() => isBotThinking = false);
    });
  }

  // --- Logic ---
  void _checkWinner() {
    final res = _evaluateBoard(board);
    if (res.winner != "") {
      setState(() {
        winner = res.winner;
        winningIndices = res.indices;
      });

      if (winningIndices != null) {
        _lineController.forward();
      }

      Timer(const Duration(milliseconds: 800), () {
        if (mounted) _overlayController.forward();
      });

      HapticFeedback.heavyImpact();
    }
  }

  _EvaluationResult _evaluateBoard(List<String> b) {
    List<List<int>> lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (var l in lines) {
      if (b[l[0]] != "" && b[l[0]] == b[l[1]] && b[l[0]] == b[l[2]]) {
        return _EvaluationResult(b[l[0]], l);
      }
    }
    if (!b.contains("")) return _EvaluationResult("Draw");
    return _EvaluationResult("");
  }

  void _resetGame() {
    _lineController.reset();
    _overlayController.reset();
    setState(() {
      board = List.filled(9, "");
      winner = "";
      winningIndices = null;
      xTurn = true;
      isBotThinking = false;
    });
  }

  // --- AI Logic ---
  int _findBestMove() {
    int bestScore = -1000;
    int move = -1;
    for (int i = 0; i < 9; i++) {
      if (board[i] == "") {
        board[i] = "O";
        int score = _minimax(board, 0, false);
        board[i] = "";
        if (score > bestScore) {
          bestScore = score;
          move = i;
        }
      }
    }
    return move;
  }

  int _minimax(List<String> currentBoard, int depth, bool isMaximizing) {
    String res = _evaluateBoard(currentBoard).winner;
    if (res == "O") return 10 - depth;
    if (res == "X") return depth - 10;
    if (res == "Draw") return 0;

    if (isMaximizing) {
      int bestScore = -1000;
      for (int i = 0; i < 9; i++) {
        if (currentBoard[i] == "") {
          currentBoard[i] = "O";
          bestScore = max(bestScore, _minimax(currentBoard, depth + 1, false));
          currentBoard[i] = "";
        }
      }
      return bestScore;
    } else {
      int bestScore = 1000;
      for (int i = 0; i < 9; i++) {
        if (currentBoard[i] == "") {
          currentBoard[i] = "X";
          bestScore = min(bestScore, _minimax(currentBoard, depth + 1, true));
          currentBoard[i] = "";
        }
      }
      return bestScore;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          Column(
            children: [
              PremiumHeader(
                title: "Tic Tac Toe",
                actions: [
                  GestureDetector(
                    onTap: () {
                      setState(() => vsBot = !vsBot);
                      _resetGame();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        vsBot ? Ionicons.hardware_chip : Ionicons.people,
                        color: const Color(0xFF5B8FD8),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _playerCard(
                          "Player X",
                          xTurn && winner == "",
                          const Color(0xFF5B8FD8),
                        ),
                        _playerCard(
                          vsBot ? "AI Bot" : "Player O",
                          !xTurn && winner == "",
                          const Color(0xFFFF6B6B),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Center(
                      child: Text(
                        winner == ""
                            ? (isBotThinking
                                ? "Bot is thinking..."
                                : "${xTurn ? 'X' : 'O'}'s Turn")
                            : "Game Over",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D3142),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 350),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Stack(
                              children: [
                                GridView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                      ),
                                  itemCount: 9,
                                  itemBuilder: (context, i) => _buildTile(i),
                                ),
                                if (winningIndices != null)
                                  IgnorePointer(
                                    child: AnimatedBuilder(
                                      animation: _lineAnimation,
                                      builder: (context, child) {
                                        return CustomPaint(
                                          size: Size.infinite,
                                          painter: _WinningLinePainter(
                                            indices: winningIndices!,
                                            progress: _lineAnimation.value,
                                            color: _getColor(winner),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 50),
                        child: ElevatedButton.icon(
                          onPressed: _resetGame,
                          icon: const Icon(Ionicons.refresh, size: 18),
                          label: const Text("Restart Game"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2D3142),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (winner != "")
            _GameResultOverlay(
              winner: winner,
              isBot: vsBot,
              animation: _overlayController,
              onRestart: _resetGame,
              onClose: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(int i) {
    return GestureDetector(
      onTap: () => _handleTap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color:
                  board[i] == ""
                      ? Colors.black.withValues(alpha: 0.03)
                      : _getColor(board[i]).withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            board[i],
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w700,
              color: _getColor(board[i]),
            ),
          ),
        ),
      ),
    );
  }

  Color _getColor(String val) {
    if (val == "X") return const Color(0xFF5B8FD8);
    if (val == "O") return const Color(0xFFFF6B6B);
    return Colors.transparent;
  }

  Widget _playerCard(String name, bool isActive, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isActive ? color : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? color : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow:
            isActive
                ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
                : null,
      ),
      child: Text(
        name,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.black54,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}



class _EvaluationResult {
  final String winner;
  final List<int>? indices;
  _EvaluationResult(this.winner, [this.indices]);
}

class _WinningLinePainter extends CustomPainter {
  final List<int> indices;
  final double progress;
  final Color color;

  _WinningLinePainter({
    required this.indices,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (indices.length < 3) return;

    final paint =
        Paint()
          ..color = color
          ..strokeWidth = 8.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    final cellSize = size.width / 3;

    Offset getCenter(int index) {
      int row = index ~/ 3;
      int col = index % 3;
      return Offset((col + 0.5) * cellSize, (row + 0.5) * cellSize);
    }

    final start = getCenter(indices[0]);
    final end = getCenter(indices[2]);

    final direction = end - start;
    final extendedStart = start - direction * 0.1;
    final extendedEnd = start + direction * 1.1;

    canvas.drawLine(
      extendedStart,
      extendedStart + (extendedEnd - extendedStart) * progress,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _WinningLinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _GameResultOverlay extends StatelessWidget {
  final String winner;
  final bool isBot;
  final Animation<double> animation;
  final VoidCallback onRestart;
  final VoidCallback onClose;

  const _GameResultOverlay({
    required this.winner,
    required this.isBot,
    required this.animation,
    required this.onRestart,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    Color themeColor = Colors.grey;
    String title = "It's a Draw!";
    IconData icon = Ionicons.git_compare_outline;

    if (winner == "X") {
      themeColor = const Color(0xFF5B8FD8);
      title = "You Win!";
      icon = Ionicons.trophy_outline;
    } else if (winner == "O") {
      themeColor = const Color(0xFFFF6B6B);
      title = isBot ? "Bot Wins!" : "Player O Wins!";
      icon = Ionicons.sad_outline;
    }

    return FadeTransition(
      opacity: animation,
      child: Stack(
        children: [
          // 🔹 DARK BACKGROUND
          Container(
            color: Colors.black.withValues(alpha: 0.6),
            width: double.infinity,
            height: double.infinity,
          ),

          // 🔹 RESULT CARD
          Center(
            child: ScaleTransition(
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.elasticOut,
              ),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 40,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: themeColor.withValues(alpha: 0.3),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: themeColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 60, color: themeColor),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1C24),
                            letterSpacing: -1.0,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          winner == "Draw"
                              ? "That was a tough match!"
                              : (winner == "X"
                                  ? "Excellent focus and strategy."
                                  : "Better luck next time!"),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: onRestart,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: themeColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              "Play Again",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ❌ CLOSE BUTTON (INSIDE THE CARD)
                  Positioned(
                    top: 15,
                    right: 55, // Adjusted for card margin (40) + card padding/alignment
                    child: GestureDetector(
                      onTap: onClose,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 18, color: Colors.black54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

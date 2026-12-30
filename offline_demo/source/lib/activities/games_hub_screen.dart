import 'package:remind/offline.dart';
import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import '../quickaction.dart';
 // Assuming these will be created/exist in this folder
import 'tictactoe_screen.dart';
import 'zip_puzzle_screen.dart';
import '../core/utils/premium_header.dart';
import 'hangman.dart';
import '../core/theme/animated_gradient_bg.dart';

class GamesHubScreen extends StatelessWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                Ionicons.game_controller,
                size: 300,
                color: const Color(0xFF5B8FD8).withOpacity( 0.07),
              ),
            ),
            Column(
              children: [
                const PremiumHeader(title: "Mindful Games"),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    children: [
                      QuickActionTile(
                        icon: Ionicons.brush_outline,
                        title: "Doodle Pad",
                        subtitle: "Express your feelings through art",
                        primaryColor: const Color(0xFF5B8FD8),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const DoodleScreen()),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                      QuickActionTile(
                        icon: Ionicons.grid_outline,
                        title: "Tic Tac Toe",
                        subtitle: "A classic game to focus your mind",
                        primaryColor: const Color(0xFFF2C94C),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TicTacToeScreen(),
                            ),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                      QuickActionTile(
                        icon: Ionicons.extension_puzzle_outline,
                        title: "Zip Puzzle",
                        subtitle: "Connect all numbers in order and fill the space",
                        primaryColor: const Color(0xFF00897B),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ZipPuzzleScreen(),
                            ),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                      QuickActionTile(
                        icon: Ionicons.help_circle_outline,
                        title: "Hangman",
                        subtitle:
                            "Can you figure out the secret word before you run out of chances?",
                        primaryColor: const Color(0xFF10B981),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HangmanGameScreen(),
                            ),
                          );
                        },
                        trailingIcon: Ionicons.play_outline,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

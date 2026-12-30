import 'package:flutter/material.dart';
import 'login_signup_screen.dart';
import 'core/utils/onboarding_manager.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/animated_gradient_bg.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isNavigating = false;

  // Subtle entrance animation for each page card
  late final AnimationController _cardCtrl;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();
    OnboardingManager.setHasSeenOnboarding();

    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _cardFade = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));

    _cardCtrl.forward();
  }

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.favorite_border_outlined,
      'gradient': [Color(0xFF6BA3EE), Color(0xFF4A7EC8)],
      'title': 'Welcome to ReMind',
      'description':
          'Your personal AI companion for mental well-being. Chat about your day, track your mood, and manage stress.',
    },
    {
      'icon': Icons.games_outlined,
      'gradient': [Color(0xFF7B9FDA), Color(0xFF5578B8)],
      'title': 'Mindful Activities',
      'description':
          'Take a break with relaxing games, practice breathing exercises, or use our psychological assessments to reflect on your emotions.',
    },
    {
      'icon': Icons.shield_outlined,
      'gradient': [Color(0xFF5BB8C4), Color(0xFF3A8FA0)],
      'title': 'Safe & Private',
      'description':
          'Your data stays with you. Remember: ReMind is a self-help tool, not a substitute for professional medical advice.',
    },
  ];

  void _goToAuthScreen() async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);
    await Future.delayed(const Duration(milliseconds: 50));
    await OnboardingManager.setHasSeenOnboarding();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const LoginSignupScreen(),
        transitionsBuilder:
            (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _onPageChanged(int index) {
    if (_currentPage != index) {
      setState(() => _currentPage = index);
      _cardCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _cardCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // ── Page Content ────────────────────────────────────────────────
              PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) => _buildPage(index),
              ),

              // ── Skip button ─────────────────────────────────────────────────
              Positioned(
                top: 40,
                right: 20,
                child: GestureDetector(
                  onTap: _goToAuthScreen,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 1,
                      ),
                    ),
                    child: _isNavigating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'Skip',
                            style: AppTheme.label16.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBlue,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
              ),

              // ── Bottom controls ─────────────────────────────────────────────
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildBottomControls(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(int index) {
    final page = _pages[index];
    final gradColors = page['gradient'] as List<Color>;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 200),
      child: FadeTransition(
        opacity: _cardFade,
        child: SlideTransition(
          position: _cardSlide,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Icon bubble ──────────────────────────────────────────
                Container(
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        gradColors[0].withValues(alpha: 0.18),
                        gradColors[1].withValues(alpha: 0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: gradColors[0].withValues(alpha: 0.30),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: gradColors[0].withValues(alpha: 0.20),
                        blurRadius: 36,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    page['icon'] as IconData,
                    size: 52,
                    color: gradColors[0],
                  ),
                ),
                const SizedBox(height: 36),

                // ── Title ────────────────────────────────────────────────
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: gradColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  blendMode: BlendMode.srcIn,
                  child: Text(
                    page['title'] as String,
                    style: AppTheme.heading24.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),

                // ── Description ──────────────────────────────────────────
                Text(
                  page['description'] as String,
                  style: AppTheme.body16.copyWith(
                    color: AppTheme.textSecondary,
                    height: 1.55,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Progress dots ─────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _pages.length,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: _currentPage == index ? 32 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: _currentPage == index
                        ? const LinearGradient(
                            colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                          )
                        : null,
                    color: _currentPage == index
                        ? null
                        : AppTheme.borderGrey.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: _currentPage == index
                        ? [
                            BoxShadow(
                              color: const Color(0xFF5B8FD8)
                                  .withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Next / Get Started button ──────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _isNavigating
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: _isNavigating ? Colors.grey.shade300 : null,
                borderRadius: BorderRadius.circular(18),
                boxShadow: _isNavigating
                    ? null
                    : [
                        BoxShadow(
                          color: const Color(0xFF5B8FD8).withValues(alpha: 0.38),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
              ),
              child: ElevatedButton(
                onPressed: _isNavigating
                    ? null
                    : () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOutCubic,
                          );
                        } else {
                          _goToAuthScreen();
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 0,
                ),
                child: _isNavigating && _currentPage == _pages.length - 1
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        _currentPage < _pages.length - 1
                            ? 'Next'
                            : 'Get Started',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Back button ───────────────────────────────────────────────────
          if (_currentPage > 0)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: GestureDetector(
                onTap: () => _pageController.previousPage(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOutCubic,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'Back',
                      style: AppTheme.label16.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryBlue,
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
}

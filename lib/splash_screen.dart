import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'onboarding_screen.dart';
import 'login_signup_screen.dart';
import 'navigation_wrapper.dart';
import 'core/utils/onboarding_manager.dart';
import 'core/theme/animated_gradient_bg.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Color brandPrimary = Color(0xFF5B8FD8);

  final List<String> fullWords = [
    "Relax",
    "Reflect",
    "Recover",
    "Recharge",
    "Reconnect",
  ];

  late final AnimationController _typingController;
  late final AnimationController _suffixFadeController;
  late final AnimationController _logoController;

  // ValueNotifier ensures only the suffix text rebuilds, keeping the UI thread green.
  final ValueNotifier<int> _charIndexNotifier = ValueNotifier<int>(0);

  int _currentWordIndex = 0;
  bool? _isFirstTime;
  bool _showFullLogo = false;

  // Auth future starts immediately — resolved in parallel with the splash animation.
  late final Future<User?> _authFuture = _resolveAuthUser();

  @override
  void initState() {
    super.initState();

    // typing effect controller
    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..addListener(() {
      final suffix = fullWords[_currentWordIndex].substring(2);
      _charIndexNotifier.value =
          (_typingController.value * suffix.length).round();
    });

    // Only fades the suffix, not the "Re"
    _suffixFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _initSplash();
  }

  /// Resolves auth status independently of the animation so the result is
  /// ready (or very nearly ready) by the time the minimum display time elapses.
  Future<User?> _resolveAuthUser() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) return _verifyUser(user);

    try {
      user = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(milliseconds: 1000));
      if (user != null) return _verifyUser(user);

      await Future.delayed(const Duration(milliseconds: 400));
      user = FirebaseAuth.instance.currentUser;
      if (user != null) return _verifyUser(user);
    } catch (_) {
      // Timeout or error — proceed as null
    }

    return null;
  }

  Future<User?> _verifyUser(User user) async {
    try {
      await user.reload();
      final updated = FirebaseAuth.instance.currentUser;
      if (updated == null) return null;
      final isVerified = updated.isAnonymous || updated.emailVerified;
      if (!isVerified) {
        await FirebaseAuth.instance.signOut();
        return null;
      }
      return updated;
    } catch (_) {
      // Offline fallback — trust the cached auth state.
      final isVerified = user.isAnonymous || user.emailVerified;
      return isVerified ? user : null;
    }
  }

  Future<void> _initSplash() async {
    final hasSeen = await OnboardingManager.hasSeenOnboarding();
    if (!mounted) return;

    setState(() => _isFirstTime = !hasSeen);

    if (_isFirstTime == true) {
      _runWordSequence();
    } else {
      _transitionToLogo();
    }
  }

  Future<void> _runWordSequence() async {
    for (int i = 0; i < fullWords.length; i++) {
      if (!mounted) return;

      setState(() => _currentWordIndex = i);

      await _typingController.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 800));

      if (i < fullWords.length - 1) {
        await _suffixFadeController.forward();
        _charIndexNotifier.value = 0;
        _suffixFadeController.reset();
      }
    }
    _transitionToLogo();
  }

  void _transitionToLogo() {
    if (!mounted) return;
    setState(() => _showFullLogo = true);
    _logoController.forward();
    _performNavigationCheck();
  }

  Future<void> _performNavigationCheck() async {
    final minDisplay = Duration(
      milliseconds: _isFirstTime == true ? 1800 : 800,
    );

    final results = await Future.wait<dynamic>([
      Future.delayed(minDisplay),
      _authFuture,
    ]);

    if (!mounted) return;

    final user = results[1] as User?;

    final nextScreen =
        (_isFirstTime == true)
            ? const OnboardingScreen()
            : (user != null ? const NavigationWrapper() : const LoginSignupScreen());

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => nextScreen,
        transitionsBuilder:
            (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _typingController.dispose();
    _suffixFadeController.dispose();
    _logoController.dispose();
    _charIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isFirstTime == null) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(child: SizedBox.expand()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: Center(
          child: RepaintBoundary(
            child: _showFullLogo ? _buildFullLogo() : _buildWordSequence(),
          ),
        ),
      ),
    );
  }

  Widget _buildWordSequence() {
    const textStyle = TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w700,
      color: brandPrimary,
      letterSpacing: -0.5,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Re", style: textStyle),
        FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.0).animate(_suffixFadeController),
          child: ValueListenableBuilder<int>(
            valueListenable: _charIndexNotifier,
            builder: (context, val, child) {
              final suffix = fullWords[_currentWordIndex].substring(2);
              final visible = suffix.substring(0, val);
              return Text(visible, style: textStyle);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFullLogo() {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _logoController, curve: Curves.easeIn),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(
          CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds),
                  blendMode: BlendMode.srcIn,
                  child: const Text(
                    "Re",
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Text(
                  "Mind",
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF243447),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Your mental well-being companion",
              style: TextStyle(
                fontSize: 15,
                color: Colors.blueGrey.withValues(alpha: 0.60),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

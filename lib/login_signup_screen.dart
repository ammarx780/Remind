import 'dart:async';
import 'package:flutter/gestures.dart';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ionicons/ionicons.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'navigation_wrapper.dart';
import 'core/utils/dialog_utils.dart';
import 'core/services/user_stats_service.dart';
import 'core/theme/animated_gradient_bg.dart';

class LoginSignupScreen extends StatefulWidget {
  const LoginSignupScreen({super.key});

  @override
  State<LoginSignupScreen> createState() => _LoginSignupScreenState();
}

class _LoginSignupScreenState extends State<LoginSignupScreen>
    with SingleTickerProviderStateMixin {
  static const Color brandPrimary = Color(0xFF5B8FD8);
  static const Color errorRed = Color(0xFFE57373);
  static const Color brandtextPrimary = Color(0xFF243447);
  static const Color fieldFill = Color(0xFFF8F9FB);

  static const TextStyle labelStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: brandtextPrimary,
  );

  bool _isLogin = true;
  bool _isLoading = false;
  bool _acceptedTerms = false;

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _resetEmailController = TextEditingController();

  // Verification Resend Logic
  int _resendCooldown = 0;
  Timer? _resendTimer;
  bool _showResendButton = false;

  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;
  final _auth = FirebaseAuth.instance;
  late final DatabaseReference _db;

  @override
  void initState() {
    super.initState();
    _db =
        FirebaseDatabase.instanceFor(
          app: Firebase.app(),
          databaseURL:
              const String.fromEnvironment('FIREBASE_DATABASE_URL'),
        ).ref();

    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _shakeController, curve: Curves.linear));
  }

  void _playShake() => _shakeController.forward(from: 0.0);

  void _switchAuthMode() {
    FocusScope.of(context).unfocus();
    if (mounted) {
      setState(() {
        _isLogin = !_isLogin;
        _formKey.currentState?.reset();
        if (_isLogin) {
          _usernameController.clear();
          _confirmPasswordController.clear();
        }
      });
    }
  }

  Future<void> _handleForgotPassword() async {
    final prefillEmail = _emailController.text.trim();
    final bool emailIsValid =
        prefillEmail.isNotEmpty &&
        RegExp(r'\S+@\S+\.\S+').hasMatch(prefillEmail);

    if (!emailIsValid) {
      _showBanner("Enter your email in the field above first.", isError: false);
      return;
    }

    _resetEmailController.text = prefillEmail;

    DialogUtils.showCustomDialog(
      context: context,
      title: 'Reset Password',
      message: "We'll send a recovery link to your email address.",
      confirmLabel: 'Send Link',
      icon: Ionicons.key_outline,
      content: _buildTextField(
        _resetEmailController,
        "Email address",
        false,
        type: TextInputType.emailAddress,
        validator:
            (v) =>
                (v == null || !v.contains('@')) ? "Enter a valid email" : null,
      ),
    ).then((confirmed) async {
      if (confirmed == true) {
        final email = _resetEmailController.text.trim();
        if (email.isEmpty) {
          _showBanner("Enter your email first.", isError: true);
          return;
        }
        setState(() => _isLoading = true);
        try {
          await _auth.sendPasswordResetEmail(email: email);
          _showBanner(
            "Reset link sent! Check your inbox & SPAM.",
            isError: false,
          );
        } catch (e) {
          _handleAuthError(e);
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      }
    });
  }

  void _handleAuthError(dynamic e) {
    _playShake();
    String message = "An unexpected error occurred. Please try again.";

    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          message = "No account found with this email. Please sign up first.";
          break;
        case 'wrong-password':
          message = "Incorrect password. Please try again.";
          break;
        case 'invalid-email':
          message = "The email address is not valid.";
          break;
        case 'user-disabled':
          message = "This account has been disabled.";
          break;
        case 'email-already-in-use':
          message = "An account already exists with this email.";
          break;
        case 'operation-not-allowed':
          message = "This login method is currently disabled.";
          break;
        case 'weak-password':
          message = "The password is too weak. Try a stronger one.";
          break;
        case 'invalid-credential':
          message =
              "Invalid email or password. If you don't have an account, please Sign Up first.";
          break;
        case 'too-many-requests':
          message = "Too many failed attempts. Please try again later.";
          break;
        case 'network-request-failed':
          message = "Network error. Please check your internet connection.";
          break;
        default:
          message = e.message ?? message;
      }
    } else if (e is GoogleSignInException) {
      // Show the exact code so we can debug issues on specific devices
      message = "Google Sign-In failed [${e.code.name}]: ${e.description ?? 'Unknown error'}";
    } else {
      message = e.toString();
    }
    _showBanner(message, isError: true);
  }

  void _showBanner(String message, {required bool isError}) {
    if (!mounted) return;
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder:
          (context) => Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF333333),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      isError
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      color: isError ? errorRed : Colors.greenAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
    overlay.insert(overlayEntry);
    // Increased duration to 7 seconds so users can read the "Spam" instructions
    Future.delayed(const Duration(seconds: 10), () => overlayEntry.remove());
  }

  Future<void> _handleSubmit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) {
      _playShake();
      return;
    }
    if (!_acceptedTerms) {
      _playShake();
      _showBanner(
        "Please accept the Terms of Service to continue.",
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isLogin) {
        UserCredential cred = await _auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        // SECURITY: Check if email is verified before allowing entry
        if (cred.user != null && !cred.user!.emailVerified) {
          await _auth.signOut();
          setState(() => _showResendButton = true);
          _showBanner(
            "Please verify your email to continue. Check your inbox & SPAM folder!",
            isError: true,
          );
          return;
        }

        // Update isVerified in database now that email is confirmed
        // (fixes accounts stuck at false or missing the field entirely)
        if (cred.user != null) {
          _db.child('users/${cred.user!.uid}/isVerified').set(true);
        }
      } else {
        UserCredential cred = await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        if (cred.user != null) {
          // SECURITY: Send verification email immediately on signup
          await cred.user!.sendEmailVerification();

          await cred.user!.updateDisplayName(_usernameController.text.trim());
          await _db.child('users/${cred.user!.uid}').set({
            'username': _usernameController.text.trim(),
            'email': _emailController.text.trim(),
            'createdAt': ServerValue.timestamp,
            'isVerified': false,
          });

          // Inform the user and switch to login mode
          _showBanner(
            "Account created! Check your inbox & SPAM folder for the verification link.",
            isError: false,
          );
          _switchAuthMode();
          return;
        }
      }

      if (mounted) {
        // Clear any existing state before entering with new user
        UserStatsService.instance.clearAllState();

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const NavigationWrapper()),
          (route) => false,
        );
      }
    } catch (e) {
      _handleAuthError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget cardContent = RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.95),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B8FD8).withValues(alpha: 0.10),
              blurRadius: 40,
              spreadRadius: 2,
              offset: const Offset(0, 16),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLogo(),
                  const SizedBox(height: 32),
                  _buildToggle(),
                  const SizedBox(height: 28),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (
                      Widget? currentChild,
                      List<Widget> previousChildren,
                    ) {
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      );
                    },
                    child:
                        _isLogin ? _buildLoginFields() : _buildSignupFields(),
                  ),
                  const SizedBox(height: 16),
                  _buildTermsCheckbox(),
                  const SizedBox(height: 16),
                  _buildPrimaryButton(),
                  if (_isLogin && _showResendButton) ...[
                    const SizedBox(height: 8),
                    _buildResendButton(),
                  ],
                  const SizedBox(height: 16),
                  _buildDivider(),
                  const SizedBox(height: 16),
                  _buildGoogleButton(),
                  const SizedBox(height: 12),
                  _buildAnonymousButton(),
                  const SizedBox(height: 24),
                  _buildBottomSwitch(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: AnimatedBuilder(
                  animation: _shakeAnimation,
                  builder: (context, child) {
                    final double offset =
                        sin(_shakeAnimation.value * pi * 4.0) * 6.0;
                    return Transform.translate(
                      offset: Offset(offset, 0),
                      child: child,
                    );
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: cardContent,
                  ),
                ),
              ),
            ),
            if (_isLoading)
              const Opacity(
                opacity: 0.3,
                child: ModalBarrier(dismissible: false, color: Colors.black),
              ),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(color: brandPrimary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginFields() {
    return Column(
      key: const ValueKey('login_fields'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFieldLabel('Email'),
        _buildTextField(
          _emailController,
          'you@example.com',
          false,
          type: TextInputType.emailAddress,
          validator:
              (v) =>
                  (v == null || !v.contains('@'))
                      ? "Enter a valid email"
                      : null,
        ),
        const SizedBox(height: 18),
        _buildFieldLabel('Password'),
        _buildTextField(
          _passwordController,
          '••••••••',
          true,
          validator:
              (v) => (v == null || v.length < 6) ? "Password too short" : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _handleForgotPassword,
            child: const Text(
              "Forgot Password?",
              style: TextStyle(
                color: brandPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSignupFields() {
    return Column(
      key: const ValueKey('signup_fields'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFieldLabel('Username'),
        _buildTextField(
          _usernameController,
          'Alex123',
          false,
          validator:
              (v) => (v == null || v.isEmpty) ? "Username required" : null,
        ),
        const SizedBox(height: 18),
        _buildFieldLabel('Email'),
        _buildTextField(
          _emailController,
          'you@example.com',
          false,
          type: TextInputType.emailAddress,
          validator:
              (v) =>
                  (v == null || !v.contains('@'))
                      ? "Enter a valid email"
                      : null,
        ),
        const SizedBox(height: 18),
        _buildFieldLabel('Password'),
        _buildTextField(
          _passwordController,
          '••••••••',
          true,
          validator: (value) {
            if (value == null || value.isEmpty) return "Password required";
            if (value.length < 8) {
              return "Password must be at least 8 characters";
            }
            final regex = RegExp(r'[!@#$%^&*(),.?":{}|<>]');
            if (!regex.hasMatch(value)) {
              return "Include at least one symbol (e.g. !@#\$)";
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        _buildFieldLabel('Confirm Password'),
        _buildTextField(
          _confirmPasswordController,
          '••••••••',
          true,
          validator:
              (v) =>
                  (v != _passwordController.text)
                      ? "Passwords do not match"
                      : null,
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              blendMode: BlendMode.srcIn,
              child: const Text(
                'Re',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: Colors.white, // required for ShaderMask
                ),
              ),
            ),
            const Text(
              'Mind',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                color: brandtextPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'Your mental well-being companion',
          style: TextStyle(
            color: brandtextPrimary.withValues(alpha: 0.55),
            fontSize: 13,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String hint,
    bool isPw, {
    TextInputType? type,
    String? Function(String?)? validator,
  }) {
    if (isPw) {
      return _PasswordField(
        controller: ctrl,
        hint: hint,
        brandtextPrimary: brandtextPrimary,
        validator: validator,
      );
    }
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      validator: validator,
      style: const TextStyle(fontSize: 15, color: brandtextPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: brandtextPrimary.withValues(alpha: 0.4)),
        filled: true,
        fillColor: fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brandPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        errorStyle: const TextStyle(color: errorRed, fontSize: 11),
      ),
    );
  }

  Widget _buildPrimaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: _isLoading
              ? null
              : const LinearGradient(
                  colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: _isLoading ? const Color(0xFFDDE3EE) : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _isLoading
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF5B8FD8).withValues(alpha: 0.38),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _handleSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
          child: Text(
            _isLogin ? 'Sign In' : 'Create Account',
            style: TextStyle(
              color: _isLoading
                  ? Colors.grey.shade500
                  : Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResendButton() {
    return TextButton(
      onPressed: _resendCooldown > 0 ? null : _resendVerificationEmail,
      child: Text(
        _resendCooldown > 0
            ? "Resend link in ${_resendCooldown}s"
            : "Didn't get the email? Resend link",
        style: const TextStyle(
          color: brandPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static const String _googleLogoSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
  <path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
  <path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
  <path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
  <path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
  <path fill="none" d="M0 0h48v48H0z"/>
</svg>
''';

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: _isLoading ? null : _handleGoogleSignIn,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey[200]!),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.string(_googleLogoSvg, height: 20, width: 20),
            const SizedBox(width: 12),
            const Flexible(
              child: Text(
                "Continue with Google",
                style: TextStyle(
                  color: Color(0xFF3C4043),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnonymousButton() {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: TextButton(
        onPressed: _isLoading ? null : _handleAnonymousLogin,
        child: const Text(
          "Continue Anonymously",
          style: TextStyle(
            color: brandPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF5B8FD8).withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton("Login", _isLogin, () {
              if (!_isLogin) _switchAuthMode();
            }),
          ),
          Expanded(
            child: _buildTabButton("Sign Up", !_isLogin, () {
              if (_isLogin) _switchAuthMode();
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFF6BA3EE), Color(0xFF3D74C5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: active ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: const Color(0xFF5B8FD8).withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : brandtextPrimary.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey[200])),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            "OR",
            style: TextStyle(
              color: brandtextPrimary.withValues(alpha: 0.5),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey[200])),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(label, style: labelStyle),
      ),
    );
  }

  Widget _buildTermsCheckbox() {
    return GestureDetector(
      // Tapping anywhere in this row (including the text) toggles the checkbox.
      onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        // Extra vertical padding enlarges the touch target on small screens.
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 28,
              width: 28,
              child: Checkbox(
                value: _acceptedTerms,
                activeColor: brandPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                side: const BorderSide(color: Colors.grey, width: 1.5),
                // onChanged is handled by parent GestureDetector.
                onChanged:
                    (value) => setState(() => _acceptedTerms = value ?? false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      color: brandtextPrimary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(text: "I agree to the "),
                      TextSpan(
                        text: "Terms of Service",
                        style: const TextStyle(
                          color: brandPrimary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer:
                            TapGestureRecognizer()
                              ..onTap = _showTermsBottomSheet,
                      ),
                      const TextSpan(text: " & "),
                      TextSpan(
                        text: "Privacy Policy",
                        style: const TextStyle(
                          color: brandPrimary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer:
                            TapGestureRecognizer()
                              ..onTap = _showTermsBottomSheet,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTermsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text(
                    "Terms & Privacy Policy",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: brandtextPrimary,
                    ),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTermSection(
                          "1. Acceptance of Terms",
                          "By accessing and using ReMind, you accept and agree to be bound by the terms and provision of this agreement. ReMind is designed for personal wellness and is not a substitute for professional medical advice, diagnosis, or treatment.",
                        ),
                        _buildTermSection(
                          "2. Medical Disclaimer",
                          "ReMind is a supportive tool, NOT a medical device or therapy service. Always seek the advice of your physician or other qualified health provider with any questions you may have regarding a medical or mental health condition. In case of an emergency, immediately call your local emergency services (e.g., Edhi 115, Rescue 1122).",
                        ),
                        _buildTermSection(
                          "3. User Data & Privacy",
                          "Your privacy is critically important. We store journal entries and mood logs securely. For 'Anonymous' sessions, data is stored locally on your device. For 'Logged In' sessions, data is securely synced to Firebase. Temporary 'Private' chats with the AI companion are never saved to any database.",
                        ),
                        _buildTermSection(
                          "4. Location Services",
                          "We may request your location context (if permitted) solely for the purpose of providing relevant local emergency contacts or culturally appropriate contextual support. We do not track or sell your location data.",
                        ),
                        _buildTermSection(
                          "5. AI Companion Usage",
                          "Interactions with the 'ReMind Companion' are generated by artificial intelligence. While we strive for empathetic and helpful responses, the AI may produce inaccurate or unhelpful information. Do not rely on it for medical or critical life decisions.",
                        ),
                        _buildTermSection(
                          "6. User Conduct",
                          "You agree not to use the app for any unlawful purpose or in any way that could damage, disable, overburden, or impair the service. Respectful use of the AI companion is required.",
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              setState(() => _acceptedTerms = true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brandPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "I Understand and Agree",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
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
    );
  }

  Widget _buildTermSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: brandtextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: brandtextPrimary.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSwitch() {
    return GestureDetector(
      onTap: _switchAuthMode,
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            color: brandtextPrimary.withValues(alpha: 0.7),
            fontSize: 14,
          ),
          children: [
            TextSpan(
              text:
                  _isLogin
                      ? "Don't have an account? "
                      : "Already have an account? ",
            ),
            TextSpan(
              text: _isLogin ? "Sign Up" : "Login",
              style: const TextStyle(
                color: brandPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    if (!_acceptedTerms) {
      _playShake();
      _showBanner(
        "Please accept the Terms of Service to continue.",
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Initialize Google Sign-In (v7.2.0+ API)
      // On some Android devices (especially Samsung), passing the serverClientId
      // instead of just clientId is required for the Credential Manager to work.
      await GoogleSignIn.instance.initialize(
        clientId: const String.fromEnvironment('GOOGLE_CLIENT_ID'),
        serverClientId: const String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
      );

      // Credential Manager flow
      final googleUser = await GoogleSignIn.instance.authenticate();


      // Synchronous getter in v7.2.0+
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      // Access token is no longer available by default in v7.2.0, use idToken
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        UserStatsService.instance.clearAllState();

        final snapshot = await _db.child('users/${user.uid}').get();
        if (!snapshot.exists) {
          await _db.child('users/${user.uid}').set({
            'username': user.displayName ?? 'User',
            'email': user.email ?? '',
            'createdAt': ServerValue.timestamp,
            'isVerified': true,
          });
        } else {
          // Ensure isVerified is true for existing Google users
          await _db.child('users/${user.uid}/isVerified').set(true);
        }

        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const NavigationWrapper()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (e is GoogleSignInException && e.code == GoogleSignInExceptionCode.canceled) {
        // User closed the account picker without selecting — no error needed
        return;
      }
      _handleAuthError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAnonymousLogin() async {
    if (!_acceptedTerms) {
      _playShake();
      _showBanner(
        "Please accept the Terms of Service to continue.",
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _auth.signInAnonymously();
      if (mounted) {
        // Clear state even for anonymous login
        UserStatsService.instance.clearAllState();

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const NavigationWrapper()),
          (route) => false,
        );
      }
    } catch (e) {
      _handleAuthError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendCooldown() {
    setState(() => _resendCooldown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _resendCooldown > 0) {
        setState(() => _resendCooldown--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _resendVerificationEmail() async {
    if (_resendCooldown > 0) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showBanner("Enter your credentials first.", isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      // We need to sign in temporarily to send the verification email
      UserCredential cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await cred.user?.sendEmailVerification();
      await _auth.signOut(); // Sign out again to keep the gate closed

      _showBanner(
        "Verification email resent! Please check your inbox and SPAM folder.",
        isError: false,
      );
      _startResendCooldown();
    } catch (e) {
      _handleAuthError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final Color brandtextPrimary;
  final String? Function(String?)? validator;

  const _PasswordField({
    required this.controller,
    required this.hint,
    required this.brandtextPrimary,
    this.validator,
  });

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      validator: widget.validator,
      style: TextStyle(fontSize: 15, color: widget.brandtextPrimary),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(
          color: widget.brandtextPrimary.withValues(alpha: 0.4),
        ),
        filled: true,
        fillColor: const Color(0xFFF8F9FB),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const ColorSide(color: Color(0xFF5B8FD8), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE57373), width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE57373), width: 1.5),
        ),
        errorStyle: const TextStyle(color: Color(0xFFE57373), fontSize: 11),
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? Icons.visibility_off : Icons.visibility,
            size: 18,
            color: widget.brandtextPrimary.withValues(alpha: 0.4),
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

// Small fix for a typo in the focusedBorder of _PasswordField
class ColorSide extends BorderSide {
  const ColorSide({required super.color, super.width});
}

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================
//  1. PASTEL COUTURE TOKENS
// ============================================================
class PCTokens {
  static const Color mistBg = Color(0xFFF7F4FC);
  static const Color ink = Color(0xFF1A1730);
  static const Color secondaryInk = Color(0xFF5E5776);
  static const Color softViolet = Color(0xFF8874CB);
  static const Color royalViolet = Color(0xFF51417F);
  static const Color pearlLavender = Color(0xFFDCCBFF);
  static const Color champagne = Color(0xFFD7B982);
  static const Color border = Color(0xFFE6DDF8);
  static const Color success = Color(0xFF2E7D64);
  static const Color successBg = Color(0xFFE4F4EE);
  static const Color warning = Color(0xFF9C6826);
  static const Color coral = Color(0xFFF26B5E);

  static const BorderRadius pebble = BorderRadius.only(
    topLeft: Radius.circular(42),
    topRight: Radius.circular(14),
    bottomLeft: Radius.circular(14),
    bottomRight: Radius.circular(42),
  );

  static const BorderRadius card = BorderRadius.all(Radius.circular(24));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));

  static TextStyle serif({
    double size = 30,
    FontWeight weight = FontWeight.w700,
    Color color = ink,
    double height = 1.15,
  }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = ink,
    double spacing = 0,
    double height = 1.38,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: spacing,
        height: height,
      );

  static TextStyle eyebrow({Color color = softViolet}) => sans(
        size: 9.5,
        weight: FontWeight.w800,
        color: color,
        spacing: 1.8,
      );
}

// ============================================================
//  2. AUTH MODE
// ============================================================
enum AuthMode { signIn, signUp }

// ============================================================
//  3. MAIN AUTH SCREEN
// ============================================================
class MissKarnatakaAuthScreen extends StatefulWidget {
  final AuthMode initialMode;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onGuest;
  final VoidCallback? onBackToIntro;

  const MissKarnatakaAuthScreen({
    super.key,
    this.initialMode = AuthMode.signIn,
    this.onAuthenticated,
    this.onGuest,
    this.onBackToIntro,
  });

  @override
  State<MissKarnatakaAuthScreen> createState() =>
      _MissKarnatakaAuthScreenState();
}

class _MissKarnatakaAuthScreenState extends State<MissKarnatakaAuthScreen>
    with TickerProviderStateMixin {
  late AnimationController _auroraController;
  late AnimationController _entryController;

  late AuthMode _mode;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = true;

  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  @override
  void dispose() {
    _auroraController.dispose();
    _entryController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode mode) {
    if (_mode == mode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = mode;
      _formKey.currentState?.reset();
    });
    _entryController.forward(from: 0);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    if (_mode == AuthMode.signUp && !_acceptTerms) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: PCTokens.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Text(
            "Please accept the Terms & Privacy Policy to continue.",
            style: PCTokens.sans(
              size: 13,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    // Simulate API auth call
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    setState(() => _isLoading = false);
    widget.onAuthenticated?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PCTokens.mistBg,
      body: Stack(
        children: [
          _buildAurora(),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                22,
                12,
                22,
                28 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stagger(0, _buildTopBar()),
                  const SizedBox(height: 24),
                  _stagger(1, _buildHeroHeading()),
                  const SizedBox(height: 24),
                  _stagger(2, _buildModeSwitcher()),
                  const SizedBox(height: 20),
                  _stagger(3, _buildFormCard()),
                  const SizedBox(height: 22),
                  _stagger(4, _buildGuestEntry()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  AURORA BACKGROUND
  // ============================================================
  Widget _buildAurora() {
    return AnimatedBuilder(
      animation: _auroraController,
      builder: (_, __) {
        final t = _auroraController.value;
        return Stack(
          children: [
            Container(color: PCTokens.mistBg),
            Positioned(
              top: -90 + (t * 32),
              right: -70 - (t * 28),
              child: _blob(PCTokens.pearlLavender, 0.58, 390),
            ),
            Positioned(
              top: 320 - (t * 26),
              left: -130 + (t * 34),
              child: _blob(PCTokens.champagne, 0.16, 420),
            ),
            Positioned(
              bottom: -50 + (t * 22),
              right: -80,
              child: _blob(PCTokens.softViolet, 0.12, 360),
            ),
          ],
        );
      },
    );
  }

  Widget _blob(Color color, double opacity, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(opacity), Colors.transparent],
          ),
        ),
      );

  // ============================================================
  //  TOP BAR
  // ============================================================
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _Pressable(
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onBackToIntro?.call();
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.88),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: PCTokens.softViolet.withOpacity(0.10),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: PCTokens.ink,
              size: 20,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.82),
            borderRadius: PCTokens.pill,
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: PCTokens.champagne,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                "MISS KARNATAKA 2027",
                style: PCTokens.sans(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: PCTokens.royalViolet,
                  spacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  //  HERO HEADING
  // ============================================================
  Widget _buildHeroHeading() {
    final isSignUp = _mode == AuthMode.signUp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isSignUp ? "CREATE CONTESTANT PROFILE" : "WELCOME BACK",
          style: PCTokens.eyebrow(),
        ),
        const SizedBox(height: 6),
        Text(
          isSignUp
              ? "Begin your\npageant story."
              : "Step back into\nyour atelier.",
          style: PCTokens.serif(size: 34),
        ),
        const SizedBox(height: 8),
        Text(
          isSignUp
              ? "Register to unlock eligibility, portfolio uploads, KYC vault, and live audition passes."
              : "Sign in to track your verification progress, explore masterclasses, and receive organizer updates.",
          style: PCTokens.sans(
            size: 13.5,
            color: PCTokens.secondaryInk,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  // ============================================================
  //  MODE SWITCHER (Sign In / Create Account)
  // ============================================================
  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.82),
        borderRadius: PCTokens.pill,
        border: Border.all(color: Colors.white, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: PCTokens.softViolet.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildModeTab(
              label: "Sign In",
              active: _mode == AuthMode.signIn,
              onTap: () => _switchMode(AuthMode.signIn),
            ),
          ),
          Expanded(
            child: _buildModeTab(
              label: "Create Account",
              active: _mode == AuthMode.signUp,
              onTap: () => _switchMode(AuthMode.signUp),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: active ? PCTokens.ink : Colors.transparent,
          borderRadius: PCTokens.pill,
          boxShadow: active
              ? [
                  BoxShadow(
                    color: PCTokens.ink.withOpacity(0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            label,
            style: PCTokens.sans(
              size: 13,
              weight: active ? FontWeight.w800 : FontWeight.w600,
              color: active
                  ? Colors.white
                  : PCTokens.secondaryInk.withOpacity(0.85),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  FORM CARD
  // ============================================================
  Widget _buildFormCard() {
    final isSignUp = _mode == AuthMode.signUp;

    return ClipRRect(
      borderRadius: PCTokens.pebble,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.86),
            borderRadius: PCTokens.pebble,
            border: Border.all(color: Colors.white, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: PCTokens.softViolet.withOpacity(0.12),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSignUp) ...[
                  _buildGlassField(
                    label: "Full Name",
                    hint: "Ananya Sharma",
                    controller: _nameController,
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().length < 3) {
                        return "Please enter your full name";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                _buildGlassField(
                  label: "Email Address",
                  hint: "ananya@example.com",
                  controller: _emailController,
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final text = v?.trim() ?? "";
                    if (text.isEmpty ||
                        !text.contains("@") ||
                        !text.contains(".")) {
                      return "Enter a valid email address";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                if (isSignUp) ...[
                  _buildGlassField(
                    label: "Phone Number",
                    hint: "+91 98765 43210",
                    controller: _phoneController,
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final digits = (v ?? "").replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 10) {
                        return "Enter a valid 10-digit mobile number";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                _buildGlassField(
                  label: "Password",
                  hint: "••••••••••",
                  controller: _passwordController,
                  icon: Icons.lock_outline_rounded,
                  obscureText: _obscurePassword,
                  textInputAction:
                      isSignUp ? TextInputAction.next : TextInputAction.done,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: PCTokens.secondaryInk.withOpacity(0.65),
                      size: 20,
                    ),
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.length < 6) {
                      return "Password must be at least 6 characters";
                    }
                    return null;
                  },
                ),

                if (isSignUp) ...[
                  const SizedBox(height: 16),
                  _buildGlassField(
                    label: "Confirm Password",
                    hint: "Re-enter password",
                    controller: _confirmController,
                    icon: Icons.lock_reset_rounded,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    suffix: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: PCTokens.secondaryInk.withOpacity(0.65),
                        size: 20,
                      ),
                      onPressed: () => setState(
                        () => _obscureConfirm = !_obscureConfirm,
                      ),
                    ),
                    validator: (v) {
                      if (v != _passwordController.text) {
                        return "Passwords do not match";
                      }
                      return null;
                    },
                  ),
                ],

                if (!isSignUp) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _Pressable(
                      onTap: _openForgotPasswordSheet,
                      child: Text(
                        "Forgot password?",
                        style: PCTokens.sans(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: PCTokens.royalViolet,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  _Pressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _acceptTerms = !_acceptTerms);
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: _acceptTerms
                                ? PCTokens.softViolet
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: _acceptTerms
                                  ? PCTokens.softViolet
                                  : PCTokens.secondaryInk.withOpacity(0.4),
                              width: 2,
                            ),
                          ),
                          child: _acceptTerms
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 15,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "I agree to the Miss Karnataka Terms of Service and Privacy Policy.",
                            style: PCTokens.sans(
                              size: 12,
                              color: PCTokens.secondaryInk,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                // Submit CTA
                _Pressable(
                  onTap: _isLoading ? null : _submit,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          isSignUp ? PCTokens.champagne : PCTokens.softViolet,
                      borderRadius: PCTokens.pill,
                      boxShadow: [
                        BoxShadow(
                          color: (isSignUp
                                  ? PCTokens.champagne
                                  : PCTokens.softViolet)
                              .withOpacity(0.38),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isSignUp
                                  ? "Create Contestant Account"
                                  : "Sign In to Atelier",
                              style: PCTokens.sans(
                                size: 14.5,
                                weight: FontWeight.w800,
                                color: isSignUp ? PCTokens.ink : Colors.white,
                                spacing: 0.4,
                              ),
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: Divider(color: PCTokens.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        "OR CONTINUE WITH",
                        style: PCTokens.sans(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: PCTokens.secondaryInk.withOpacity(0.65),
                          spacing: 1.2,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: PCTokens.border)),
                  ],
                ),
                const SizedBox(height: 16),

                // Social / Quick Auth Buttons
                Row(
                  children: [
                    Expanded(
                      child: _socialAuthButton(
                        icon: Icons.g_mobiledata_rounded,
                        label: "Google",
                        onTap: () => _mockSocialAuth("Google"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _socialAuthButton(
                        icon: Icons.phone_iphone_rounded,
                        label: "Phone OTP",
                        onTap: _openPhoneOtpSheet,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  GLASS TEXT FIELD
  // ============================================================
  Widget _buildGlassField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: PCTokens.sans(
            size: 11.5,
            weight: FontWeight.w700,
            color: PCTokens.secondaryInk.withOpacity(0.85),
          ),
        ),
        const SizedBox(height: 7),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: PCTokens.softViolet.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            style: PCTokens.sans(
              size: 14,
              weight: FontWeight.w600,
              color: PCTokens.ink,
            ),
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: PCTokens.sans(
                size: 13.5,
                color: PCTokens.secondaryInk.withOpacity(0.45),
              ),
              prefixIcon: Icon(
                icon,
                color: PCTokens.softViolet,
                size: 20,
              ),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: PCTokens.softViolet.withOpacity(0.55),
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: PCTokens.coral,
                  width: 1.4,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: PCTokens.coral,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _socialAuthButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: PCTokens.mistBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PCTokens.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: PCTokens.ink, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: PCTokens.sans(
                size: 13,
                weight: FontWeight.w700,
                color: PCTokens.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  //  GUEST ENTRY
  // ============================================================
  Widget _buildGuestEntry() {
    return Center(
      child: Column(
        children: [
          _Pressable(
            onTap: widget.onGuest,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.75),
                borderRadius: PCTokens.pill,
                border: Border.all(color: Colors.white, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: PCTokens.softViolet.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.explore_outlined,
                    color: PCTokens.royalViolet,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Explore Miss Karnataka as Guest",
                    style: PCTokens.sans(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: PCTokens.royalViolet,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Protected pages like Portfolio & Profile require sign in.",
            textAlign: TextAlign.center,
            style: PCTokens.sans(
              size: 11.5,
              color: PCTokens.secondaryInk.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  FORGOT PASSWORD SHEET
  // ============================================================
  void _openForgotPasswordSheet() {
    final resetController = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              28 + MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: PCTokens.mistBg.withOpacity(0.95),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(34)),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PCTokens.ink.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text("Reset Password", style: PCTokens.serif(size: 25)),
                const SizedBox(height: 6),
                Text(
                  "Enter your registered email address and we’ll send a secure reset link.",
                  style: PCTokens.sans(
                    size: 13,
                    color: PCTokens.secondaryInk,
                  ),
                ),
                const SizedBox(height: 16),
                _buildGlassField(
                  label: "Email Address",
                  hint: "ananya@example.com",
                  controller: resetController,
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 10),
                _Pressable(
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: PCTokens.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        content: Text(
                          "Password reset link sent to your email.",
                          style: PCTokens.sans(
                            size: 13,
                            weight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: PCTokens.ink,
                      borderRadius: PCTokens.pill,
                    ),
                    child: Center(
                      child: Text(
                        "Send Reset Link",
                        style: PCTokens.sans(
                          size: 14,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  PHONE OTP SHEET
  // ============================================================
  void _openPhoneOtpSheet() {
    final phoneController = TextEditingController();
    final otpController = TextEditingController();
    bool otpSent = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  24,
                  14,
                  24,
                  28 + MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: PCTokens.mistBg.withOpacity(0.95),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(34)),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: PCTokens.ink.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text("Phone OTP Sign In", style: PCTokens.serif(size: 25)),
                    const SizedBox(height: 6),
                    Text(
                      "We’ll send a 6-digit verification code to your mobile number.",
                      style: PCTokens.sans(
                        size: 13,
                        color: PCTokens.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!otpSent) ...[
                      _buildGlassField(
                        label: "Mobile Number",
                        hint: "+91 98765 43210",
                        controller: phoneController,
                        icon: Icons.phone_iphone_rounded,
                        keyboardType: TextInputType.phone,
                      ),
                      _Pressable(
                        onTap: () => setSheetState(() => otpSent = true),
                        child: Container(
                          height: 52,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: PCTokens.softViolet,
                            borderRadius: PCTokens.pill,
                          ),
                          child: Center(
                            child: Text(
                              "Send OTP",
                              style: PCTokens.sans(
                                size: 14,
                                weight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      _buildGlassField(
                        label: "Enter 6-Digit OTP",
                        hint: "••••••",
                        controller: otpController,
                        icon: Icons.security_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      _Pressable(
                        onTap: () {
                          Navigator.pop(context);
                          widget.onAuthenticated?.call();
                        },
                        child: Container(
                          height: 52,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: PCTokens.ink,
                            borderRadius: PCTokens.pill,
                          ),
                          child: Center(
                            child: Text(
                              "Verify & Continue",
                              style: PCTokens.sans(
                                size: 14,
                                weight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _mockSocialAuth(String provider) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PCTokens.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Text(
          "Continuing with $provider...",
          style: PCTokens.sans(
            size: 13,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // ============================================================
  //  STAGGERED ENTRY
  // ============================================================
  Widget _stagger(int index, Widget child) {
    final delay = (index * 0.1).clamp(0.0, 0.6);
    final curved = CurvedAnimation(
      parent: _entryController,
      curve: Interval(delay, 1.0, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

// ============================================================
//  4. TACTILE PRESSABLE WRAPPER
// ============================================================
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Pressable({required this.child, this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 130),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChangePasswordScreen extends StatefulWidget {
  final String employeeCode;

  const ChangePasswordScreen({required this.employeeCode, super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with SingleTickerProviderStateMixin {
  // ── Premium Brand Palette ──────────────────────────────────────────
  final Color primaryDark = const Color(0xFF0A2540);
  final Color primaryBlue = const Color(0xFF0F62FE);
  final Color bgLight = const Color(0xFFF8FAFC);
  final Color textMain = const Color(0xFF0F172A);
  final Color textMuted = const Color(0xFF64748B);
  final Color successColor = const Color(0xFF10B981);
  final Color dangerColor = const Color(0xFFF43F5E);

  // 0 = send OTP, 1 = verify OTP, 2 = new password
  int _step = 0;
  bool _isLoading = false;

  final _newPassController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // 6 OTP boxes
  final List<TextEditingController> _otpBoxes =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocus = List.generate(6, (_) => FocusNode());

  String get _enteredOtp => _otpBoxes.map((c) => c.text).join();

  // 🎬 Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // Setup Entrance Animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _newPassController.dispose();
    _confirmController.dispose();
    for (final c in _otpBoxes) c.dispose();
    for (final f in _otpFocus) f.dispose();
    super.dispose();
  }

  // ── API LOGIC (Untouched) ──────────────────────────────────────────

  Future<void> _sendOtp() async {
    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse('https://softwareengineerz.com/attendance_api/send_otp.php'),
        body: {'employee_code': widget.employeeCode},
      );

      print("SEND OTP STATUS: ${res.statusCode}");
      print("SEND OTP RESPONSE: ${res.body}");

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        setState(() => _step = 1);
        _showSnack(data['message'], isError: false);
      } else {
        _showSnack(data['message'], isError: true);
      }
    } catch (e) {
      print("SEND OTP ERROR: $e");
      _showSnack('Network error: $e', isError: true);
    }

    setState(() => _isLoading = false);
  }

  Future<void> _verifyOtp() async {
    if (_enteredOtp.length < 6) {
      _showSnack('Please enter the full 6-digit OTP', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse(
            'https://softwareengineerz.com/attendance_api/verify_otp.php'),
        body: {
          'employee_code': widget.employeeCode,
          'otp': _enteredOtp,
        },
      );

      print("VERIFY OTP STATUS: ${res.statusCode}");
      print("VERIFY OTP RESPONSE: ${res.body}");

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        setState(() => _step = 2);
        _showSnack('OTP verified ✓', isError: false);
      } else {
        _showSnack(data['message'], isError: true);
      }
    } catch (e) {
      print("VERIFY OTP ERROR: $e");
      _showSnack('Network error: $e', isError: true);
    }

    setState(() => _isLoading = false);
  }

  Future<void> _changePassword() async {
    final newPass = _newPassController.text.trim();
    final confirm = _confirmController.text.trim();

    if (newPass.length < 6) {
      _showSnack('Password must be at least 6 characters', isError: true);
      return;
    }

    if (newPass != confirm) {
      _showSnack('Passwords do not match', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse(
            'https://softwareengineerz.com/attendance_api/change_password.php'),
        body: {
          'employee_code': widget.employeeCode,
          'new_password': newPass,
        },
      );

      print("CHANGE PASSWORD STATUS: ${res.statusCode}");
      print("CHANGE PASSWORD RESPONSE: ${res.body}");

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        _showSnack('Password changed successfully!', isError: false);
        await Future.delayed(const Duration(milliseconds: 1200));
        if (mounted) Navigator.pop(context);
      } else {
        _showSnack(data['message'], isError: true);
      }
    } catch (e) {
      print("CHANGE PASSWORD ERROR: $e");
      _showSnack('Network error: $e', isError: true);
    }

    setState(() => _isLoading = false);
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        backgroundColor: isError ? dangerColor : successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  // ── ULTRA-PREMIUM UI ──────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      body: Stack(
        children: [
          // 🌌 Deep Navy Header Background
          Container(
            height: 240,
            width: double.infinity,
            decoration: BoxDecoration(
              color: primaryDark,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔙 Custom Top Bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      const Text(
                        "Security",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(flex: 2),
                    ],
                  ),
                ),

                // 📝 Title Area
                _buildHeader(),

                const SizedBox(height: 30),

                // 📜 The Form Area (Animated Entrance)
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(40),
                            topRight: Radius.circular(40),
                          ),
                        ),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 40),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, anim) =>
                                FadeTransition(opacity: anim, child: child),
                            child: _buildStepContent(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🔵 Pinned Floating Action Button
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withOpacity(0.0), Colors.white],
                  stops: const [0.0, 0.4],
                ),
              ),
              child: _buildDynamicButton(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final titles = ['Send OTP', 'Verify OTP', 'New Password'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_reset_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              const Text(
                'Change Password',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Step ${_step + 1} of 3 — ${titles[_step]}',
            style: TextStyle(
                fontSize: 15,
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          // Premium Progress bar
          Row(
            children: List.generate(3, (i) {
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: EdgeInsets.only(right: i < 2 ? 10 : 0),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= _step
                        ? primaryBlue
                        : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildStep0();
      case 1:
        return _buildStep1();
      default:
        return _buildStep2();
    }
  }

  // ── Step 0: Send OTP ─────────────────────────────────────────────────────
  Widget _buildStep0() {
    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoCard(
          icon: Icons.email_rounded,
          color: primaryBlue,
          title: 'OTP via Registered Email',
          body:
              'We will send a one-time password to the email address saved in your account to verify your identity.',
        ),
        const SizedBox(height: 32),
        _fieldLabel('Your Employee Code'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: bgLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(Icons.badge_rounded, color: primaryBlue, size: 22),
              const SizedBox(width: 12),
              Text(widget.employeeCode,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                      letterSpacing: -0.5)),
            ],
          ),
        ),
        const SizedBox(height: 100), // Spacing for bottom button
      ],
    );
  }

  // ── Step 1: Verify OTP ───────────────────────────────────────────────────
  Widget _buildStep1() {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoCard(
          icon: Icons.mark_email_read_rounded,
          color: successColor,
          title: 'Check Your Email',
          body:
              'Enter the 6-digit OTP we sent to your registered email. Valid for 10 minutes.',
        ),
        const SizedBox(height: 32),
        _fieldLabel('Enter OTP'),
        const SizedBox(height: 16),
        // ✅ CRASH-PROOF OTP BOXES
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (i) {
            return Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: TextFormField(
                  controller: _otpBoxes[i],
                  focusNode: _otpFocus[i],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: textMain),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: bgLight,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: Colors.grey.shade200, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: primaryBlue, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: Colors.grey.shade200, width: 1.5),
                    ),
                  ),
                  onChanged: (val) {
                    if (val.isNotEmpty && i < 5) {
                      _otpFocus[i + 1].requestFocus();
                    } else if (val.isEmpty && i > 0) {
                      _otpFocus[i - 1].requestFocus();
                    }
                  },
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        Center(
          child: TextButton.icon(
            onPressed: _isLoading ? null : _sendOtp,
            icon: Icon(Icons.refresh_rounded, color: primaryBlue, size: 18),
            label: Text('Resend Code',
                style: TextStyle(
                    color: primaryBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ),
        ),
        const SizedBox(height: 100), // Spacing for bottom button
      ],
    );
  }

  // ── Step 2: New Password ─────────────────────────────────────────────────
  Widget _buildStep2() {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoCard(
          icon: Icons.shield_rounded,
          color: const Color(0xFF8B5CF6),
          title: 'Set New Password',
          body: 'Choose a strong password with at least 6 characters.',
        ),
        const SizedBox(height: 32),
        _fieldLabel('New Password'),
        const SizedBox(height: 12),
        _passwordField(
          controller: _newPassController,
          hint: 'Enter new password',
          obscure: _obscureNew,
          onToggle: () => setState(() => _obscureNew = !_obscureNew),
        ),
        const SizedBox(height: 24),
        _fieldLabel('Confirm Password'),
        const SizedBox(height: 12),
        _passwordField(
          controller: _confirmController,
          hint: 'Confirm new password',
          obscure: _obscureConfirm,
          onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
        const SizedBox(height: 100), // Spacing for bottom button
      ],
    );
  }

  // ── Reusable Widgets ─────────────────────────────────────────────────────

  Widget _buildDynamicButton() {
    String label;
    IconData icon;
    VoidCallback action;

    if (_step == 0) {
      label = "Send OTP Code";
      icon = Icons.send_rounded;
      action = _sendOtp;
    } else if (_step == 1) {
      label = "Verify OTP";
      icon = Icons.verified_rounded;
      action = _verifyOtp;
    } else {
      label = "Update Password";
      icon = Icons.lock_reset_rounded;
      action = _changePassword;
    }

    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: _isLoading ? null : action,
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.5),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(
        label,
        style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textMuted,
            letterSpacing: 0.2),
      );

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.blueGrey.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 8))
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w600, color: textMain),
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: bgLight,
          hintStyle: TextStyle(
              color: textMuted.withOpacity(0.6), fontWeight: FontWeight.w500),
          prefixIcon:
              Icon(Icons.lock_outline_rounded, color: textMuted, size: 22),
          suffixIcon: IconButton(
            icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: textMuted,
                size: 20),
            onPressed: onToggle,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: primaryBlue, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: textMain)),
                const SizedBox(height: 6),
                Text(body,
                    style:
                        TextStyle(fontSize: 14, color: textMuted, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

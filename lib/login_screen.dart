import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_application_1/dashboard_screen.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _employeeCodeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // 💎 Corrected Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep rich navy
  final Color primaryBlue =
      const Color(0xFF0D47A1); // Your original corporate blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool off-white
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // 🎬 Smooth Entrance Animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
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
    _employeeCodeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ================================
  // LOGIC (Untouched)
  // ================================

  Future<void> _login() async {
    setState(() => _isLoading = true);

    final employeeCode = _employeeCodeController.text.trim();
    final password = _passwordController.text;

    if (employeeCode.isEmpty || password.isEmpty) {
      _showSnackBar('Please enter your employee code and password',
          isError: true);
      setState(() => _isLoading = false);
      return;
    }

    try {
      final loginResponse = await SyncService().login(employeeCode, password);

      if (loginResponse['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('employeeCode', employeeCode);
        await prefs.setString('role', loginResponse['role']);
        await prefs.setString('username', loginResponse['username']);

        try {
          await NotificationService.initialize();
          String? fcmToken = await FirebaseMessaging.instance.getToken();

          if (fcmToken != null) {
            final dbRef = FirebaseDatabase.instance
                .ref()
                .child('users')
                .child(employeeCode);
            await dbRef.child('fcmToken').set(fcmToken);
          }
        } catch (e) {
          debugPrint('Error saving FCM token: $e');
        }

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => DashboardScreen(
                employeeCode: employeeCode,
                username: loginResponse['username'],
                role: loginResponse['role'],
              ),
            ),
          );
        }
      } else {
        _showSnackBar(loginResponse['message'], isError: true);
      }
    } catch (e) {
      _showSnackBar('Connection error. Please try again.', isError: true);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        backgroundColor:
            isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  // ================================
  // ENTERPRISE UI
  // ================================

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: primaryDark,
      body: Stack(
        children: [
          // 🌌 Background Graphic Elements
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              height: 300,
              width: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryBlue.withOpacity(0.2),
              ),
            ),
          ),
          Positioned(
            top: 150,
            left: -100,
            child: Container(
              height: 250,
              width: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF38BDF8).withOpacity(0.15),
              ),
            ),
          ),

          // 📄 Main Content
          SafeArea(
            bottom: false,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  children: [
                    // Header Area
                    SizedBox(height: size.height * 0.04),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.1), width: 1),
                      ),
                      child: Image.asset(
                        'assets/logo3.png',
                        height: 50,
                        width: 50,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Welcome Back',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Securely access your workspace',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: size.height * 0.05),

                    // 💎 Elevated White Bottom Sheet
                    Expanded(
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 40),
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Sign In",
                                style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: textMain,
                                    letterSpacing: -0.5),
                              ),
                              const SizedBox(height: 32),

                              // Employee Code Field
                              _buildInputField(
                                controller: _employeeCodeController,
                                label: 'Employee Code',
                                hint: 'EMP-1234',
                                icon: Icons.badge_outlined,
                              ),
                              const SizedBox(height: 24),

                              // Password Field
                              _buildInputField(
                                controller: _passwordController,
                                label: 'Password',
                                hint: 'Enter your password',
                                icon: Icons.lock_outline_rounded,
                                isPassword: true,
                              ),

                              const SizedBox(height: 16),

                              // Forgot Password (Subtle Slate Grey)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => _showSnackBar(
                                      "Please contact your IT administrator."),
                                  style: TextButton.styleFrom(
                                    foregroundColor: textMuted, // ✅ Soft Grey
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8, horizontal: 8),
                                  ),
                                  child: const Text("Forgot Password?",
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14)),
                                ),
                              ),

                              const SizedBox(height: 32),

                              // Dynamic Login Button (Deep Premium Navy)
                              SizedBox(
                                width: double.infinity,
                                height: 60,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryDark, // ✅ Deep Navy
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        primaryDark.withOpacity(0.7),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 3),
                                        )
                                      : const Text(
                                          'Continue to Portal',
                                          style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.3),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 40),

                              // Footer
                              Center(
                                child: Text(
                                  "Powered by SoftwareEngineerz",
                                  style: TextStyle(
                                      color: textMuted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================================
  // PREMIUM INPUT WIDGET
  // ================================

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: textMain),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          obscureText: isPassword && _obscurePassword,
          style: TextStyle(
              color: textMain, fontSize: 16, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            filled: true,
            fillColor: bgLight,
            hintText: hint,
            hintStyle: TextStyle(
                color: textMuted.withOpacity(0.7),
                fontSize: 15,
                fontWeight: FontWeight.w400),
            prefixIcon: Icon(icon, color: textMuted, size: 22),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: textMuted,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    splashRadius: 20,
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                  color: primaryDark, width: 2), // ✅ Navy focus border
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'services/notification_service.dart';

class RequestLeaveScreen extends StatefulWidget {
  final String employeeCode;

  const RequestLeaveScreen({super.key, required this.employeeCode});

  @override
  State<RequestLeaveScreen> createState() => _RequestLeaveScreenState();
}

class _RequestLeaveScreenState extends State<RequestLeaveScreen>
    with SingleTickerProviderStateMixin {
  DateTime? _startDate;
  DateTime? _endDate;

  final TextEditingController _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // 💎 Premium Brand Palette (Matching Login & Dashboard)
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color successColor = const Color(0xFF10B981); // Emerald
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  // 🎬 Animation Controllers
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // Setup smooth entrance animation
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
    _reasonController.dispose();
    super.dispose();
  }

  // Helper to calculate total days
  int get _leaveDuration {
    if (_startDate == null || _endDate == null) return 0;
    return _endDate!.difference(_startDate!).inDays + 1;
  }

  // ================= API & LOGIC (Untouched) =================

  Future<void> _submitLeaveRequest() async {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate == null || _endDate == null) {
      _showSnackBar("Please select both start and end dates.", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final payload = {
        'employee_code': widget.employeeCode,
        'start_date': DateFormat('yyyy-MM-dd').format(_startDate!),
        'end_date': DateFormat('yyyy-MM-dd').format(_endDate!),
        'reason': _reasonController.text
      };

      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/submit_leave.php"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      final responseData = json.decode(response.body);

      if (responseData['success'] == true) {
        // Send Notification to Managers
        try {
          final usersRef = FirebaseDatabase.instance.ref().child("users");
          final snapshot = await usersRef.get();

          if (snapshot.exists) {
            final Map<dynamic, dynamic> users =
                snapshot.value as Map<dynamic, dynamic>;

            for (var entry in users.entries) {
              if (entry.value is Map) {
                final Map<dynamic, dynamic> userData =
                    entry.value as Map<dynamic, dynamic>;

                if (userData['role'] == 'manager') {
                  final String managerId = entry.key.toString();
                  final String managerName =
                      userData['username']?.toString() ?? 'Manager';

                  await NotificationService.sendNotification(
                    widget.employeeCode,
                    widget.employeeCode,
                    managerId,
                    managerName,
                    "New Leave Request 📅",
                    "Employee ${widget.employeeCode} has requested $_leaveDuration days off.",
                  );
                }
              }
            }
          }
        } catch (e) {
          debugPrint("Failed to send notification to managers: $e");
        }

        if (mounted) {
          _showSnackBar("Leave request submitted successfully", isError: false);
          Navigator.pop(context);
        }
      } else {
        if (mounted) _showSnackBar(responseData['message'], isError: true);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
            "Error submitting leave request. Please check your connection.",
            isError: true);
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        backgroundColor: isError ? const Color(0xFFEF4444) : successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  Future<void> _selectDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? _startDate ?? DateTime.now()),
      firstDate: isStart ? DateTime.now() : (_startDate ?? DateTime.now()),
      lastDate: DateTime(DateTime.now().year + 1),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryBlue,
              onPrimary: Colors.white,
              onSurface: textMain,
            ),
            dialogTheme: DialogTheme(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // ================= ULTRA-PREMIUM UI =================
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
                        "Time Off",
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
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Submit a Request",
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Plan your leave and notify management.",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 65),

                // 📜 The Form Area (Animated Entrance)
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Form(
                          key: _formKey,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Select Dates",
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: textMain,
                                      letterSpacing: -0.5),
                                ),
                                const SizedBox(height: 16),

                                // 📅 Side-by-side Bento Date Pickers
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildDateCard(
                                        label: "Start Date",
                                        date: _startDate,
                                        onTap: () => _selectDate(true),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildDateCard(
                                        label: "End Date",
                                        date: _endDate,
                                        onTap: () => _selectDate(false),
                                      ),
                                    ),
                                  ],
                                ),

                                // ⏳ Dynamic Duration Indicator
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: _startDate != null && _endDate != null
                                      ? Container(
                                          margin:
                                              const EdgeInsets.only(top: 16),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 16, horizontal: 20),
                                          decoration: BoxDecoration(
                                            color:
                                                primaryBlue.withOpacity(0.08),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: primaryBlue
                                                    .withOpacity(0.2),
                                                width: 1.5),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.auto_awesome_rounded,
                                                  color: primaryBlue, size: 24),
                                              const SizedBox(width: 12),
                                              Text(
                                                "Total Leave Duration: ",
                                                style: TextStyle(
                                                    color: textMain,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15),
                                              ),
                                              Text(
                                                "$_leaveDuration Day${_leaveDuration > 1 ? 's' : ''}",
                                                style: TextStyle(
                                                    color: primaryBlue,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 16),
                                              ),
                                            ],
                                          ),
                                        )
                                      : const SizedBox(width: double.infinity),
                                ),

                                const SizedBox(height: 36),

                                Text(
                                  "Reason for Leave",
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: textMain,
                                      letterSpacing: -0.5),
                                ),
                                const SizedBox(height: 16),

                                // 📝 SaaS Style Reason Field
                                TextFormField(
                                  controller: _reasonController,
                                  maxLines: 5,
                                  textInputAction: TextInputAction.done,
                                  style: TextStyle(
                                      color: textMain,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500),
                                  decoration: InputDecoration(
                                    hintText:
                                        "Briefly explain the reason for your request...",
                                    hintStyle: TextStyle(
                                        color: textMuted.withOpacity(0.7),
                                        fontWeight: FontWeight.normal),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.all(20),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade200,
                                          width: 1.5),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide(
                                          color: primaryBlue, width: 2),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: const BorderSide(
                                          color: Colors.redAccent, width: 1.5),
                                    ),
                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: const BorderSide(
                                          color: Colors.redAccent, width: 2),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return "Please enter a reason for your leave.";
                                    }
                                    if (value.trim().length < 5) {
                                      return "Please provide a bit more detail.";
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 120), // Bottom padding
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🔵 Floating Submit Button (Deep Navy)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bgLight.withOpacity(0.0),
                    bgLight,
                  ],
                  stops: const [0.0, 0.4],
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _isLoading ? null : _submitLeaveRequest,
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          "Submit Request",
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= PREMIUM DATE CARD =================
  Widget _buildDateCard({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final bool isSelected = date != null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primaryBlue : Colors.grey.shade200,
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? primaryBlue.withOpacity(0.15)
                  : Colors.blueGrey.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 20,
                  color: isSelected ? primaryBlue : textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isSelected ? DateFormat('MMM dd, yyyy').format(date) : "Select",
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected ? textMain : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

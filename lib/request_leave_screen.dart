import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart'; // ✅ Added for finding managers
import 'dart:convert';
import 'package:intl/intl.dart';
import 'services/notification_service.dart'; // ✅ Added for sending notifications

class RequestLeaveScreen extends StatefulWidget {
  final String employeeCode;

  const RequestLeaveScreen({super.key, required this.employeeCode});

  @override
  State<RequestLeaveScreen> createState() => _RequestLeaveScreenState();
}

class _RequestLeaveScreenState extends State<RequestLeaveScreen> {
  DateTime? _startDate;
  DateTime? _endDate;

  final TextEditingController _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Premium brand colors
  final Color primaryColor = const Color(0xFF0D47A1);
  final Color textDark = const Color(0xFF1E293B);

  // Helper to calculate total days
  int get _leaveDuration {
    if (_startDate == null || _endDate == null) return 0;
    // Add 1 to make it inclusive (e.g., Monday to Monday is 1 day)
    return _endDate!.difference(_startDate!).inDays + 1;
  }

  // ================= SUBMIT REQUEST =================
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
        // ✅ NEW: Send Notification to Managers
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

                // Find users who are managers
                if (userData['role'] == 'manager') {
                  final String managerId = entry.key.toString();
                  final String managerName =
                      userData['username']?.toString() ?? 'Manager';

                  await NotificationService.sendNotification(
                    widget.employeeCode,
                    widget.employeeCode, // Sender name (using code)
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
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ================= DATE PICKER =================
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
              primary: primaryColor, // header background color
              onPrimary: Colors.white, // header text color
              onSurface: Colors.black87, // body text color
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
          // Reset end date if it's now before the new start date
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // ================= ENTERPRISE UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      extendBodyBehindAppBar: true, // Seamless Integration
      appBar: AppBar(
        title: const Text(
          "Request Leave",
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // 1. Deep Blue Hero Header
          Container(
            height: 260,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor, const Color(0xFF1E88E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // 2. Main Content
          SafeArea(
            bottom: false, // Let the white canvas drop to the bottom edge
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Titles
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 35),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Time Off",
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withOpacity(0.8),
                            letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Submit a Request",
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ),

                // 3. Overlapping White Canvas
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(35),
                        topRight: Radius.circular(35),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(35),
                        topRight: Radius.circular(35),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 30),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Grab Handle Indicator
                                    Center(
                                      child: Container(
                                        width: 40,
                                        height: 5,
                                        margin:
                                            const EdgeInsets.only(bottom: 24),
                                        decoration: BoxDecoration(
                                            color: Colors.grey.shade300,
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),

                                    Text(
                                      "Leave Duration",
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: textDark),
                                    ),
                                    const SizedBox(height: 16),

                                    // Side-by-side Date Pickers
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

                                    // Dynamic Duration Indicator
                                    if (_startDate != null &&
                                        _endDate != null) ...[
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14, horizontal: 16),
                                        decoration: BoxDecoration(
                                          color: primaryColor.withOpacity(0.08),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: primaryColor
                                                  .withOpacity(0.15)),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.info_outline_rounded,
                                                color: primaryColor, size: 22),
                                            const SizedBox(width: 12),
                                            Text(
                                              "Total Leave: ",
                                              style: TextStyle(
                                                  color: primaryColor,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15),
                                            ),
                                            Text(
                                              "$_leaveDuration Day${_leaveDuration > 1 ? 's' : ''}",
                                              style: TextStyle(
                                                  color: primaryColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 36),

                                    Text(
                                      "Details",
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: textDark),
                                    ),
                                    const SizedBox(height: 16),

                                    // Reason Field (SaaS Style)
                                    TextFormField(
                                      controller: _reasonController,
                                      maxLines: 5,
                                      textInputAction: TextInputAction.done,
                                      style: TextStyle(
                                          color: textDark,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500),
                                      decoration: InputDecoration(
                                        hintText:
                                            "Briefly explain the reason for your leave...",
                                        hintStyle: TextStyle(
                                            color: Colors.grey.shade400,
                                            fontWeight: FontWeight.normal),
                                        filled: true,
                                        fillColor: Colors.grey.shade50,
                                        contentPadding:
                                            const EdgeInsets.all(20),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: BorderSide(
                                              color: Colors.grey.shade200,
                                              width: 1.5),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: BorderSide(
                                              color: primaryColor, width: 2),
                                        ),
                                        errorBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: const BorderSide(
                                              color: Colors.redAccent,
                                              width: 1.5),
                                        ),
                                        focusedErrorBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: const BorderSide(
                                              color: Colors.redAccent,
                                              width: 2),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return "Please enter a reason for your leave.";
                                        }
                                        if (value.trim().length < 5) {
                                          return "Please provide a bit more detail.";
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 40),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Bottom Fixed Submit Button
                          Container(
                            padding: const EdgeInsets.fromLTRB(
                                24, 16, 24, 32), // Safe area accounted for
                            decoration: BoxDecoration(
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 15,
                                  offset: const Offset(0, -5),
                                )
                              ],
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16)),
                                ),
                                onPressed:
                                    _isLoading ? null : _submitLeaveRequest,
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 24,
                                        width: 24,
                                        child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5),
                                      )
                                    : const Text(
                                        "Submit Request",
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5),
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
          ),
        ],
      ),
    );
  }

  // ================= CUSTOM DATE CARD =================
  Widget _buildDateCard({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final bool isSelected = date != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? primaryColor.withOpacity(0.5)
                : Colors.grey.shade200,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blueGrey.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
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
                  color: isSelected ? primaryColor : Colors.blueGrey.shade400,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.blueGrey.shade500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isSelected
                  ? DateFormat('MMM dd, yyyy').format(date)
                  : "Select Date",
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? textDark : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AllEmployeesScreen extends StatefulWidget {
  const AllEmployeesScreen({super.key});

  @override
  State<AllEmployeesScreen> createState() => _AllEmployeesScreenState();
}

class _AllEmployeesScreenState extends State<AllEmployeesScreen>
    with SingleTickerProviderStateMixin {
  List employees = [];
  bool isLoading = true;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500
  final Color successColor = const Color(0xFF10B981); // Emerald
  final Color dangerColor = const Color(0xFFF43F5E); // Modern Rose/Red

  // 🎬 Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    fetchEmployees();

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
    super.dispose();
  }

  // ================= API & LOGIC =================

  Future<void> fetchEmployees() async {
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_all_employees.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({}),
      );

      final data = jsonDecode(response.body);

      if (data["success"]) {
        setState(() {
          employees = data["data"];
        });
      } else {
        _showSnackBar(data["message"] ?? "Failed to load employees",
            isError: true);
      }
    } catch (e) {
      _showSnackBar("Connection error: $e", isError: true);
    }

    setState(() => isLoading = false);
  }

  Future<void> deleteEmployee(String code) async {
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/delete_employee.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"employee_code": code}),
      );

      final data = jsonDecode(response.body);

      if (data["success"]) {
        _showSnackBar("Employee removed successfully", isError: false);
        fetchEmployees(); // Refresh the list
      } else {
        _showSnackBar(data["message"], isError: true);
        setState(() => isLoading = false);
      }
    } catch (e) {
      _showSnackBar("Error removing employee", isError: true);
      setState(() => isLoading = false);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? dangerColor : successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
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
            height: 220,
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
                        "Company Directory",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white),
                        onPressed: isLoading ? null : fetchEmployees,
                      ),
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
                        "Manager Workspace",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "All Employees",
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -1.0),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📜 The Employee List
                Expanded(
                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : employees.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(
                                  top: 10, left: 24, right: 24, bottom: 40),
                              itemCount: employees.length,
                              itemBuilder: (context, index) {
                                final emp = employees[index];
                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration: Duration(
                                      milliseconds:
                                          400 + (index * 100).clamp(0, 500)),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    return Transform.translate(
                                      offset: Offset(0, 50 * (1 - value)),
                                      child: Opacity(
                                        opacity: value,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: _buildEmployeeCard(emp),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🧑 The SaaS-Grade Employee Card
  Widget _buildEmployeeCard(Map emp) {
    bool isManager = emp['role'] == 'manager';

    return GestureDetector(
      onTap: () => _showEmployeeDetails(emp),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.blueGrey.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // Avatar
            Container(
              height: 54,
              width: 54,
              decoration: BoxDecoration(
                color: isManager
                    ? primaryDark.withOpacity(0.1)
                    : primaryBlue.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                    color: isManager
                        ? primaryDark.withOpacity(0.2)
                        : primaryBlue.withOpacity(0.2)),
              ),
              child: Center(
                child: Text(
                  emp['username'].toString().substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    color: isManager ? primaryDark : primaryBlue,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    emp['username'],
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: textMain,
                      letterSpacing: -0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    emp['employee_code'],
                    style: TextStyle(
                      fontSize: 13,
                      color: textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Delete Button (Subtle until tapped)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  color: dangerColor.withOpacity(0.7)),
              onPressed: () => _showDeleteConfirmation(
                  emp['employee_code'], emp['username']),
              splashRadius: 24,
            ),
          ],
        ),
      ),
    );
  }

  // 📋 Premium Bottom Sheet for Details
  void _showEmployeeDetails(Map emp) {
    bool isManager = emp['role'] == 'manager';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Drag Handle
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 32),

              // Large Avatar
              Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    emp['username'].toString().substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: primaryBlue,
                      fontWeight: FontWeight.w800,
                      fontSize: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                emp['username'],
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textMain,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),

              // Role Pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isManager
                      ? primaryDark.withOpacity(0.1)
                      : primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  emp['role'].toString().toUpperCase(),
                  style: TextStyle(
                    color: isManager ? primaryDark : primaryBlue,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Details Cards
              _buildDetailRow(
                  Icons.badge_outlined, "Employee Code", emp['employee_code']),
              const SizedBox(height: 16),
              _buildDetailRow(
                  Icons.email_outlined, "Email Address", emp['email']),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: textMuted, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textMain),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🛑 Premium Delete Confirmation Bottom Sheet
  void _showDeleteConfirmation(String code, String name) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dangerColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.warning_amber_rounded,
                    color: dangerColor, size: 32),
              ),
              const SizedBox(height: 20),
              Text(
                "Remove Employee?",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textMain,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 12),
              Text(
                "Are you sure you want to permanently delete $name ($code) from the system? This cannot be undone.",
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15,
                    color: textMuted,
                    fontWeight: FontWeight.w500,
                    height: 1.5),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textMain,
                        side:
                            BorderSide(color: Colors.grey.shade300, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Cancel",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: dangerColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        Navigator.pop(context); // Close sheet
                        deleteEmployee(code); // Call delete function
                      },
                      child: const Text("Yes, Remove",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.blueGrey.withOpacity(0.08),
                    blurRadius: 30,
                    offset: const Offset(0, 10))
              ],
            ),
            child: Icon(Icons.people_outline_rounded,
                size: 60, color: primaryBlue.withOpacity(0.5)),
          ),
          const SizedBox(height: 24),
          Text("No Employees Found",
              style: TextStyle(
                  fontSize: 22,
                  color: textMain,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text("The directory is currently empty.",
              style: TextStyle(
                  fontSize: 15, color: textMuted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

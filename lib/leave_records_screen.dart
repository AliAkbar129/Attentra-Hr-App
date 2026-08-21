import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

class LeaveRecordsScreen extends StatefulWidget {
  final String employeeCode;
  final String role;

  const LeaveRecordsScreen({
    super.key,
    required this.employeeCode,
    required this.role,
  });

  @override
  State<LeaveRecordsScreen> createState() => _LeaveRecordsScreenState();
}

class _LeaveRecordsScreenState extends State<LeaveRecordsScreen> {
  List leaves = [];
  bool isLoading = true;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  final Color approvedColor = const Color(0xFF10B981); // Emerald
  final Color rejectedColor = const Color(0xFFF43F5E); // Modern Rose/Red
  final Color pendingColor = const Color(0xFFF59E0B); // Amber

  @override
  void initState() {
    super.initState();
    fetchLeaves();
  }

  // ================= API LOGIC =================
  Future<void> fetchLeaves() async {
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_leave_records.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "employee_code": widget.employeeCode,
          "role": widget.role,
        }),
      );

      final data = jsonDecode(response.body);

      if (data["success"]) {
        setState(() {
          leaves = data["data"];
        });
      } else {
        _showSnackBar(data["message"] ?? "Failed to load data", true);
      }
    } catch (e) {
      _showSnackBar("Error: $e", true);
    }

    setState(() => isLoading = false);
  }

  // 🎨 STATUS STYLING HELPER
  Map<String, dynamic> _getStatusStyle(String status) {
    switch (status.toLowerCase()) {
      case "approved":
        return {"color": approvedColor, "icon": Icons.check_circle_rounded};
      case "rejected":
        return {"color": rejectedColor, "icon": Icons.cancel_rounded};
      default:
        return {"color": pendingColor, "icon": Icons.schedule_rounded};
    }
  }

  // 📅 PREMIUM DATE FORMATTER
  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr.split(" ")[0]);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  void _showSnackBar(String msg, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        backgroundColor: isError ? rejectedColor : approvedColor,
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
          // 🌌 Deep Navy Hero Header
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
                        "History",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white),
                        onPressed: isLoading ? null : fetchLeaves,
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
                        widget.role == "manager"
                            ? "Company Directory"
                            : "My Records",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Leave History",
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -1.0),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📜 The Feed Area
                Expanded(
                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : leaves.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(
                                  top: 10, left: 24, right: 24, bottom: 40),
                              itemCount: leaves.length,
                              itemBuilder: (context, index) {
                                final leave = leaves[index];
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
                                  child: _buildLeaveCard(leave),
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

  Widget _buildLeaveCard(Map leave) {
    final statusStyle = _getStatusStyle(leave['status']);
    final Color sColor = statusStyle["color"];
    final IconData sIcon = statusStyle["icon"];

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Status Pill & Employee Code (if manager)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.role == "manager")
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.person_rounded,
                          size: 16, color: primaryBlue),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      leave['employee_code'],
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: textMain,
                          letterSpacing: -0.3),
                    ),
                  ],
                )
              else
                Text(
                  "Time Off Request",
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: textMuted),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: sColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: sColor.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(sIcon, color: sColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      leave['status'].toUpperCase(),
                      style: TextStyle(
                          color: sColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          letterSpacing: 0.5),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),

          // Dates
          Row(
            children: [
              Icon(Icons.event_available_rounded, color: textMuted, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "${_formatDate(leave['start_date'])}  →  ${_formatDate(leave['end_date'])}",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textMain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Reason (Blockquote Style)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bgLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.format_quote_rounded,
                    color: Colors.grey.shade400, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    leave['reason'] ?? "No reason provided.",
                    style: TextStyle(
                        fontSize: 14,
                        color: textMuted,
                        height: 1.4,
                        fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
            child: Icon(Icons.history_rounded,
                size: 60, color: primaryBlue.withOpacity(0.5)),
          ),
          const SizedBox(height: 24),
          Text("No Records Found",
              style: TextStyle(
                  fontSize: 22,
                  color: textMain,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text("There is no leave history to display yet.",
              style: TextStyle(
                  fontSize: 15, color: textMuted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

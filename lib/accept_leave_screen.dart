import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'services/notification_service.dart'; // ✅ Added for sending notifications

class AcceptLeaveScreen extends StatefulWidget {
  final String employeeCode;

  const AcceptLeaveScreen({super.key, required this.employeeCode});

  @override
  State<AcceptLeaveScreen> createState() => _AcceptLeaveScreenState();
}

class _AcceptLeaveScreenState extends State<AcceptLeaveScreen> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  List leaves = [];
  bool loading = true;
  Map<int, bool> btnLoading = {}; // Tracks individual button loading

  // Premium Brand Colors
  final Color primaryBlue = const Color(0xFF0D47A1);
  final Color bgGray = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);

  @override
  void initState() {
    super.initState();
    fetchLeaves();
  }

  // ================= FETCH LEAVES =================
  Future fetchLeaves() async {
    try {
      final response = await http.get(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_leaves.php"),
      );

      final data = json.decode(response.body);
      setState(() {
        leaves = data['leaves'];
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      debugPrint("Error fetching leaves: $e");
      if (mounted) {
        _showSnackBar("Failed to fetch leave requests", isError: true);
      }
    }
  }

  // ================= APPROVE / REJECT =================
  Future updateLeave(int id, String status, int index) async {
    setState(() => btnLoading[id] = true);

    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/update_leave.php"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "id": id,
          "status": status,
          "manager_code": widget.employeeCode,
        }),
      );

      final data = json.decode(response.body);

      if (data['success'] == true) {
        final removedLeave = leaves[index];
        final String targetEmployeeId =
            removedLeave['employee_code'].toString();
        final int days =
            calculateDays(removedLeave['start_date'], removedLeave['end_date']);

        // Remove item from AnimatedList with slide & fade
        _listKey.currentState?.removeItem(
          index,
          (context, animation) =>
              _buildLeaveItem(removedLeave, index, animation),
          duration: const Duration(milliseconds: 400),
        );

        setState(() {
          leaves.removeAt(index);
          btnLoading.remove(id);
        });

        // ✅ NEW: Send Notification back to the Employee!
        String notifTitle =
            status == "approved" ? "Leave Approved ✅" : "Leave Rejected ❌";
        String notifBody = status == "approved"
            ? "Your leave request for $days days has been approved by management."
            : "Unfortunately, your leave request for $days days has been rejected.";

        await NotificationService.sendNotification(
          widget.employeeCode,
          "Management", // Sender
          targetEmployeeId, // Send directly to the specific employee!
          "Employee",
          notifTitle,
          notifBody,
        );

        if (mounted) {
          _showSnackBar("Leave $status successfully", isError: false);
        }
      } else {
        setState(() => btnLoading[id] = false);
        debugPrint("Error updating leave: ${data['message']}");
        if (mounted) {
          _showSnackBar("Failed: ${data['message']}", isError: true);
        }
      }
    } catch (e) {
      setState(() => btnLoading[id] = false);
      debugPrint("Error updating leave: $e");
      if (mounted) {
        _showSnackBar("Error updating leave: $e", isError: true);
      }
    }
  }

  int calculateDays(String start, String end) {
    final startDate = DateTime.parse(start);
    final endDate = DateTime.parse(end);
    return endDate.difference(startDate).inDays + 1;
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ================= ENTERPRISE UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGray,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Leave Approvals",
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 18)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 1. PREMIUM HEADER
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.of(context).padding.top + 60, 24, 30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryBlue, const Color(0xFF1E88E5)],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Manager Dashboard",
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5),
                ),
                const SizedBox(height: 6),
                Text(
                  "Code: ${widget.employeeCode}",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5),
                ),
                const SizedBox(height: 20),

                // Pending Requests Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pending_actions_rounded,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "${leaves.length} Pending Requests",
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),

          // 2. LEAVE LIST
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: primaryBlue))
                : leaves.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async => fetchLeaves(),
                        color: primaryBlue,
                        child: AnimatedList(
                          key: _listKey,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          initialItemCount: leaves.length,
                          itemBuilder: (context, index, animation) {
                            return _buildLeaveItem(
                                leaves[index], index, animation);
                          },
                        ),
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
                      color: Colors.black.withOpacity(0.05), blurRadius: 20)
                ]),
            child: Icon(Icons.check_circle_outline_rounded,
                size: 60, color: Colors.green.shade400),
          ),
          const SizedBox(height: 20),
          Text("All Caught Up!",
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: textDark)),
          const SizedBox(height: 8),
          Text("There are no pending leave requests.",
              style: TextStyle(fontSize: 15, color: Colors.blueGrey.shade400)),
        ],
      ),
    );
  }

  Widget _buildLeaveItem(Map leave, int index, Animation<double> animation) {
    final int leaveId = int.parse(leave['id'].toString());
    final days = calculateDays(leave['start_date'], leave['end_date']);
    final isLoading = btnLoading[leaveId] ?? false;

    return SizeTransition(
      sizeFactor: animation,
      axis: Axis.vertical,
      child: FadeTransition(
        opacity: animation,
        child: Container(
          margin: const EdgeInsets.only(bottom: 16, left: 20, right: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.blueGrey.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // EMPLOYEE ROW
                Row(
                  children: [
                    Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          leave['employee_code']
                              .toString()
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                              color: primaryBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            leave['employee_code'],
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: textDark),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "$days day${days > 1 ? 's' : ''} requested",
                            style: TextStyle(
                                color: Colors.blueGrey.shade400,
                                fontSize: 13,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // DATES (Pill style)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_rounded,
                          color: primaryBlue, size: 18),
                      const SizedBox(width: 8),
                      Text(leave['start_date'],
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 14, color: Colors.grey),
                      ),
                      Text(leave['end_date'],
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textDark)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // REASON
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.format_quote_rounded,
                        color: Colors.amber.shade600, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        leave['reason'],
                        style: TextStyle(
                            fontSize: 14,
                            color: Colors.blueGrey.shade700,
                            height: 1.4),
                      ),
                    )
                  ],
                ),

                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // ACTION BUTTONS
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(
                              color: Colors.redAccent.withOpacity(0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isLoading
                            ? null
                            : () => updateLeave(leaveId, "rejected", index),
                        child: isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.redAccent))
                            : const Text("Reject",
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF10B981), // Emerald Green
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isLoading
                            ? null
                            : () => updateLeave(leaveId, "approved", index),
                        child: isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Text("Approve",
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

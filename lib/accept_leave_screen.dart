import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'services/notification_service.dart';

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

  // Track the specific action ('approved' or 'rejected')
  Map<int, String> btnLoadingAction = {};

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500
  final Color successColor = const Color(0xFF10B981); // Emerald
  final Color dangerColor = const Color(0xFFF43F5E); // Modern Rose/Red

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
    setState(() => btnLoadingAction[id] = status);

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

        _listKey.currentState?.removeItem(
          index,
          (context, animation) =>
              _buildLeaveItem(removedLeave, index, animation),
          duration: const Duration(milliseconds: 400),
        );

        setState(() {
          leaves.removeAt(index);
          btnLoadingAction.remove(id);
        });

        String notifTitle =
            status == "approved" ? "Leave Approved ✅" : "Leave Rejected ❌";
        String notifBody = status == "approved"
            ? "Your leave request for $days days has been approved by management."
            : "Unfortunately, your leave request for $days days has been rejected.";

        await NotificationService.sendNotification(
          widget.employeeCode,
          "Management",
          targetEmployeeId,
          "Employee",
          notifTitle,
          notifBody,
        );

        if (mounted) {
          _showSnackBar("Leave $status successfully", isError: false);
        }
      } else {
        setState(() => btnLoadingAction.remove(id));
        if (mounted) {
          _showSnackBar("Failed: ${data['message']}", isError: true);
        }
      }
    } catch (e) {
      setState(() => btnLoadingAction.remove(id));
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

  String formatDisplayDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    return DateFormat('MMM dd, yyyy').format(date);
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

  // ================= ULTRA PREMIUM UI =================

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
                        "Leave Approvals",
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
                        "Manager Dashboard",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.employeeCode,
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5),
                      ),
                      const SizedBox(height: 20),

                      // Elegant Pending Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.inbox_rounded,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              "${leaves.length} Pending Request${leaves.length == 1 ? '' : 's'}",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 📜 LEAVE LIST
                Expanded(
                  child: loading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : leaves.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              onRefresh: () async => fetchLeaves(),
                              color: primaryBlue,
                              child: AnimatedList(
                                key: _listKey,
                                physics: const BouncingScrollPhysics(),
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 40),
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
            child: Icon(Icons.check_circle_outline_rounded,
                size: 60, color: successColor),
          ),
          const SizedBox(height: 24),
          Text("Inbox Zero!",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textMain,
                  letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text("No pending leave requests to review.",
              style: TextStyle(
                  fontSize: 15, color: textMuted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildLeaveItem(Map leave, int index, Animation<double> animation) {
    final int leaveId = int.parse(leave['id'].toString());
    final days = calculateDays(leave['start_date'], leave['end_date']);

    final String currentAction = btnLoadingAction[leaveId] ?? '';
    final bool isApproving = currentAction == 'approved';
    final bool isRejecting = currentAction == 'rejected';
    final bool isAnyLoading = isApproving || isRejecting;

    return SizeTransition(
      sizeFactor: animation,
      axis: Axis.vertical,
      child: FadeTransition(
        opacity: animation,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20, left: 24, right: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.blueGrey.withOpacity(0.06),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // EMPLOYEE ROW
                Row(
                  children: [
                    Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: primaryBlue.withOpacity(0.2)),
                      ),
                      child: Center(
                        child: Text(
                          leave['employee_code']
                              .toString()
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                              color: primaryBlue,
                              fontWeight: FontWeight.w800,
                              fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            leave['employee_code'],
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: textMain,
                                letterSpacing: -0.5),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.schedule_rounded,
                                  size: 14, color: primaryBlue),
                              const SizedBox(width: 4),
                              Text(
                                "$days Day${days > 1 ? 's' : ''} Requested",
                                style: TextStyle(
                                    color: primaryBlue,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // DATES (SaaS Grey Box with FittedBox Fix)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: bgLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Icon(Icons.event_available_rounded,
                            color: textMuted, size: 20),
                        const SizedBox(width: 12),
                        Text(formatDisplayDate(leave['start_date']),
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textMain)),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12.0),
                          child: Icon(Icons.arrow_forward_rounded,
                              size: 16, color: Colors.grey),
                        ),
                        Text(formatDisplayDate(leave['end_date']),
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textMain)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // REASON (Premium Blockquote Style - Crash Proof)
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        // The Blue "Quote" Stripe
                        Container(
                          width: 4,
                          color: primaryBlue,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              "\"${leave['reason']}\"",
                              style: TextStyle(
                                  fontSize: 14,
                                  color: textMuted,
                                  height: 1.5,
                                  fontStyle: FontStyle.italic),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 🧠 AI INSIGHTS ENGINE BLOCK
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              color: Color(0xFF0284C7), size: 18),
                          SizedBox(width: 8),
                          Text(
                            "AHR System AI Analysis",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0369A1),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 1. NLP Urgency & 2. Impact Engine
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildAiBadge(
                              "Priority",
                              leave['ai_priority']?.toString() ?? "Standard",
                              (leave['ai_priority'] != null &&
                                      leave['ai_priority']
                                          .toString()
                                          .contains('Critical'))
                                  ? dangerColor
                                  : primaryBlue),
                          _buildAiBadge(
                              "Impact Risk",
                              leave['ai_impact_risk']?.toString() ?? "Low",
                              (leave['ai_impact_risk'] != null &&
                                      leave['ai_impact_risk']
                                          .toString()
                                          .contains('High'))
                                  ? const Color(0xFFF59E0B)
                                  : successColor),
                        ],
                      ),

                      // 3. Pattern Catcher (Only shows if the AI caught something)
                      if (leave['ai_anomaly_flag'] != null &&
                          leave['ai_anomaly_flag'].toString().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Color(0xFFF43F5E), size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                leave['ai_anomaly_flag'].toString(),
                                style: const TextStyle(
                                  color: Color(0xFFE11D48),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        )
                      ]
                    ],
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Divider(height: 1),
                ),

                // ACTION BUTTONS
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: dangerColor,
                          side: BorderSide(
                              color: isAnyLoading
                                  ? Colors.grey.shade300
                                  : dangerColor.withOpacity(0.5),
                              width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: isAnyLoading
                            ? null
                            : () => updateLeave(leaveId, "rejected", index),
                        child: isRejecting
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: dangerColor))
                            : const Text("Decline",
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: successColor,
                          disabledBackgroundColor: Colors.grey.shade300,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: isAnyLoading
                            ? null
                            : () => updateLeave(leaveId, "approved", index),
                        child: isApproving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : const Text("Approve",
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700)),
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

  // ================= AI HELPER WIDGET =================
  Widget _buildAiBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("$label: ",
              style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                  fontWeight: FontWeight.w600)),
          Text(value,
              style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

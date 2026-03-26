import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

class CheckAttendanceScreen extends StatefulWidget {
  final String employeecode;

  const CheckAttendanceScreen({super.key, required this.employeecode});

  @override
  State<CheckAttendanceScreen> createState() => _CheckAttendanceScreenState();
}

class _CheckAttendanceScreenState extends State<CheckAttendanceScreen> {
  late DateTime _selectedDate;
  late CalendarFormat _calendarFormat;

  Map<DateTime, Map<String, dynamic>> _attendanceRecords = {};
  DateTime? _firstPresentDate;

  bool _isLoading = false;

  // Enterprise Brand Colors
  final Color primaryColor = const Color(0xFF0D47A1);
  final Color bgGray = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);

  final Color presentColor = const Color(0xFF10B981); // Emerald Green
  final Color absentColor = const Color(0xFFEF4444); // Red
  final Color leaveColor = const Color(0xFFF59E0B); // Amber

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _calendarFormat = CalendarFormat.month;
    _fetchAttendanceData();
  }

  // ==========================================
  // API & LOGIC (Untouched)
  // ==========================================

  Future<void> _fetchAttendanceData() async {
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(
            'https://softwareengineerz.com/attendance_api/get_attendance_records.php'),
        body: {'employee_code': widget.employeecode},
      );

      final data = json.decode(response.body);

      if (data['success'] == true) {
        final records = data['attendance'];

        setState(() {
          _attendanceRecords = {};
          _firstPresentDate = null;

          for (var record in records) {
            final date = DateTime.parse(record['date']);
            final dateOnly = DateTime(date.year, date.month, date.day);

            _attendanceRecords[dateOnly] = record;

            if (_firstPresentDate == null ||
                dateOnly.isBefore(_firstPresentDate!)) {
              _firstPresentDate = dateOnly;
            }
          }
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Color _getDateColor(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final today = DateTime.now();

    if (_attendanceRecords.containsKey(dateOnly)) {
      final status = _attendanceRecords[dateOnly]!["status"];
      if (status == "leave") return leaveColor;
      if (status == "present") return presentColor;
    }

    if (_firstPresentDate == null) return Colors.transparent;
    if (dateOnly.isBefore(_firstPresentDate!)) return Colors.transparent;
    if (dateOnly.isAfter(today)) return Colors.transparent;

    return absentColor; // Absent
  }

  String formatTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '--:--';
    try {
      final time = DateTime.parse(timeStr);
      return DateFormat.jm().format(time); // e.g., 3:45 PM
    } catch (e) {
      return timeStr;
    }
  }

  void _showAttendanceDetails(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (!_attendanceRecords.containsKey(dateOnly)) {
      if (_firstPresentDate == null || dateOnly.isBefore(_firstPresentDate!))
        return;
      _showDetailsSheet(dateOnly, "Absent", null, null);
      return;
    }

    final record = _attendanceRecords[dateOnly]!;
    _showDetailsSheet(
        dateOnly, record['status'], record['checkin'], record['checkout']);
  }

  // ==========================================
  // PREMIUM ENTERPRISE UI
  // ==========================================

  void _showDetailsSheet(
      DateTime date, String status, String? checkin, String? checkout) {
    Color statusColor = status == 'present'
        ? presentColor
        : (status == 'leave' ? leaveColor : absentColor);
    IconData statusIcon = status == 'present'
        ? Icons.check_circle_rounded
        : (status == 'leave'
            ? Icons.flight_takeoff_rounded
            : Icons.cancel_rounded);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 30),

              // Date Header & Status Pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMMM d, yyyy').format(date),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textDark),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          status.toUpperCase(),
                          style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Time Details (Check In / Out)
              if (status == 'present' || status == 'leave')
                Row(
                  children: [
                    Expanded(
                        child: _buildTimeCard("Check In", formatTime(checkin),
                            Icons.login_rounded, const Color(0xFF3B82F6))),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _buildTimeCard("Check Out", formatTime(checkout),
                            Icons.logout_rounded, const Color(0xFFF59E0B))),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.event_busy_rounded,
                          size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text(
                        "No tracking data available for this date.",
                        style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 15,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimeCard(
      String title, String time, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            time,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: textDark),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGray,
      extendBodyBehindAppBar: true, // Seamless Integration
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Attendance Record',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _isLoading ? null : _fetchAttendanceData,
            tooltip: 'Refresh Data',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // 1. Deep Blue Hero Header
          Container(
            height: 260,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor, const Color(0xFF1976D2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // 2. Main Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                  top: 20, left: 20, right: 20, bottom: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Overview",
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                        letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Monthly Calendar",
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 24),

                  // Main Premium Calendar Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 24,
                            offset: const Offset(0, 12))
                      ],
                    ),
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        TableCalendar(
                          firstDay: DateTime.utc(2020, 1, 1),
                          lastDay:
                              DateTime.utc(DateTime.now().year + 5, 12, 31),
                          focusedDay: _selectedDate,
                          calendarFormat: _calendarFormat,
                          startingDayOfWeek: StartingDayOfWeek.monday,
                          onFormatChanged: (format) =>
                              setState(() => _calendarFormat = format),
                          onDaySelected: (selectedDay, _) {
                            setState(() => _selectedDate = selectedDay);
                            _showAttendanceDetails(selectedDay);
                          },

                          // Modern Calendar Styling
                          calendarStyle: CalendarStyle(
                            todayDecoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            todayTextStyle: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold),
                            selectedDecoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: primaryColor.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4))
                              ],
                            ),
                            outsideDaysVisible: false,
                            weekendTextStyle: TextStyle(
                                color: absentColor.withOpacity(0.8),
                                fontWeight: FontWeight.w500),
                            defaultTextStyle: TextStyle(
                                color: textDark, fontWeight: FontWeight.w500),
                          ),
                          headerStyle: HeaderStyle(
                            formatButtonVisible: true,
                            titleCentered: true,
                            titleTextStyle: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textDark),
                            formatButtonDecoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            formatButtonTextStyle: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                            leftChevronIcon: Icon(Icons.chevron_left_rounded,
                                color: primaryColor),
                            rightChevronIcon: Icon(Icons.chevron_right_rounded,
                                color: primaryColor),
                          ),

                          // Custom Status Markers
                          calendarBuilders: CalendarBuilders(
                            markerBuilder: (context, date, _) {
                              final color = _getDateColor(date);
                              if (color == Colors.transparent)
                                return const SizedBox.shrink();

                              return Positioned(
                                bottom: 6,
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                      color: color, shape: BoxShape.circle),
                                ),
                              );
                            },
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Divider(height: 1),
                        ),

                        // Beautiful Pill Legend Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildLegendPill(presentColor, 'Present'),
                            _buildLegendPill(absentColor, 'Absent'),
                            _buildLegendPill(leaveColor, 'Leave'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /*
  SAAS-GRADE LEGEND PILL
  */
  Widget _buildLegendPill(Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

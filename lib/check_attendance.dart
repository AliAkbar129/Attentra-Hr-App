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

class _CheckAttendanceScreenState extends State<CheckAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late DateTime _selectedDate;
  late DateTime _focusedDay;

  Map<DateTime, Map<String, dynamic>> _attendanceRecords = {};
  DateTime? _firstPresentDate;

  bool _isLoading = false;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  final Color presentColor = const Color(0xFF10B981); // Emerald Green
  final Color absentColor = const Color(0xFFF43F5E); // Modern Rose/Red
  final Color leaveColor = const Color(0xFFF59E0B); // Amber
  final Color autoCheckoutColor =
      const Color(0xFF8B5CF6); // ✅ NEW: Sleek Purple

  // 🎬 Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _focusedDay = DateTime.now();
    _fetchAttendanceData();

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
    super.dispose();
  }

  // ==========================================
  // API & LOGIC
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
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    if (_attendanceRecords.containsKey(dateOnly)) {
      final status = _attendanceRecords[dateOnly]!["status"];
      if (status == "leave") return leaveColor;
      if (status == "absent") return absentColor; // ✅ Handle absent
      if (status == "auto_checkout") return autoCheckoutColor; // ✅ Handle auto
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
      // ✅ Dummy date avoids format errors
      final time = DateTime.parse("2026-01-01 $timeStr");
      return DateFormat.jm().format(time); // e.g., 3:45 PM
    } catch (e) {
      return timeStr;
    }
  }

  void _showAttendanceDetails(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (!_attendanceRecords.containsKey(dateOnly)) {
      if (_firstPresentDate == null || dateOnly.isBefore(_firstPresentDate!)) {
        return;
      }
      _showDetailsSheet(dateOnly, "Absent", null, null);
      return;
    }

    final record = _attendanceRecords[dateOnly]!;
    _showDetailsSheet(
        dateOnly, record['status'], record['checkin'], record['checkout']);
  }

  // ==========================================
  // ULTRA-PREMIUM ENTERPRISE UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      body: Stack(
        children: [
          // 🌌 Deep Navy Hero Header
          Container(
            height: 280,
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
                        "Attendance Record",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : const Icon(Icons.refresh_rounded,
                                color: Colors.white),
                        onPressed: _isLoading ? null : _fetchAttendanceData,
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
                        "Overview",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Monthly Calendar",
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📅 The Calendar Area (Animated Entrance)
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            // Main Premium Calendar Card
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(32),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blueGrey.withOpacity(0.08),
                                    blurRadius: 30,
                                    offset: const Offset(0, 15),
                                  )
                                ],
                              ),
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  TableCalendar(
                                    firstDay: DateTime.utc(2020, 1, 1),
                                    lastDay: DateTime.utc(
                                        DateTime.now().year + 5, 12, 31),
                                    focusedDay: _focusedDay,
                                    calendarFormat: CalendarFormat.month,
                                    startingDayOfWeek: StartingDayOfWeek.monday,

                                    // Lock format to month only to remove clutter
                                    availableCalendarFormats: const {
                                      CalendarFormat.month: 'Month'
                                    },

                                    onDaySelected: (selectedDay, focusedDay) {
                                      setState(() {
                                        _selectedDate = selectedDay;
                                        _focusedDay = focusedDay;
                                      });
                                      _showAttendanceDetails(selectedDay);
                                    },

                                    // 🎨 Sleek Header Styling
                                    headerStyle: HeaderStyle(
                                      titleCentered: true,
                                      formatButtonVisible: false,
                                      titleTextStyle: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: textMain,
                                        letterSpacing: -0.5,
                                      ),
                                      leftChevronIcon: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: bgLight,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(Icons.chevron_left_rounded,
                                            color: textMain),
                                      ),
                                      rightChevronIcon: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: bgLight,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(Icons.chevron_right_rounded,
                                            color: textMain),
                                      ),
                                    ),

                                    daysOfWeekStyle: DaysOfWeekStyle(
                                      weekdayStyle: TextStyle(
                                          color: textMuted,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                      weekendStyle: TextStyle(
                                          color: textMuted,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                    ),

                                    // ✨ Custom Cell Builders for absolute control
                                    calendarBuilders: CalendarBuilders(
                                      // Normal days
                                      defaultBuilder:
                                          (context, day, focusedDay) {
                                        return Center(
                                          child: Text(
                                            '${day.day}',
                                            style: TextStyle(
                                                color: textMain,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15),
                                          ),
                                        );
                                      },
                                      // Outside days (next/prev month)
                                      outsideBuilder:
                                          (context, day, focusedDay) {
                                        return Center(
                                          child: Text(
                                            '${day.day}',
                                            style: TextStyle(
                                                color: Colors.grey.shade300,
                                                fontWeight: FontWeight.w500,
                                                fontSize: 15),
                                          ),
                                        );
                                      },
                                      // Today's Date
                                      todayBuilder: (context, day, focusedDay) {
                                        return Center(
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color:
                                                  primaryBlue.withOpacity(0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${day.day}',
                                                style: TextStyle(
                                                    color: primaryBlue,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 16),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      // Selected Date
                                      selectedBuilder:
                                          (context, day, focusedDay) {
                                        return Center(
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                                color: primaryDark, // Deep Navy
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                      color: primaryDark
                                                          .withOpacity(0.4),
                                                      blurRadius: 10,
                                                      offset:
                                                          const Offset(0, 4))
                                                ]),
                                            child: Center(
                                              child: Text(
                                                '${day.day}',
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 16),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      // The Neon Dots
                                      markerBuilder: (context, date, _) {
                                        final color = _getDateColor(date);
                                        if (color == Colors.transparent) {
                                          return const SizedBox.shrink();
                                        }

                                        return Positioned(
                                          bottom: 6,
                                          child: Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                                color: color,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color:
                                                        color.withOpacity(0.5),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  )
                                                ]),
                                          ),
                                        );
                                      },
                                    ),
                                  ),

                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 24),
                                    child: Divider(
                                        height: 1, color: Colors.grey.shade200),
                                  ),

                                  // ✅ Beautiful Pill Legend Row FIX
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _buildLegendPill(
                                            presentColor, 'Present'),
                                        const SizedBox(width: 8),
                                        _buildLegendPill(autoCheckoutColor,
                                            'Auto'), // ✅ Added Auto checkout
                                        const SizedBox(width: 8),
                                        _buildLegendPill(absentColor, 'Absent'),
                                        const SizedBox(width: 8),
                                        _buildLegendPill(leaveColor, 'Leave'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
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

  /*
  SAAS-GRADE LEGEND PILL
  */
  Widget _buildLegendPill(Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)
                ]),
          ),
          const SizedBox(width: 6),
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

  /*
  PREMIUM BOTTOM SHEET MODAL
  */
  void _showDetailsSheet(
      DateTime date, String status, String? checkin, String? checkout) {
    // ✅ Logic updated to interpret new database outputs correctly
    Color statusColor = absentColor;
    IconData statusIcon = Icons.cancel_rounded;
    String displayStatus = "Absent";

    if (status == 'present' || status == 'checkin') {
      statusColor = presentColor;
      statusIcon = Icons.check_circle_rounded;
      displayStatus = "Present";
    } else if (status == 'auto_checkout') {
      statusColor = autoCheckoutColor;
      statusIcon = Icons.sensors_rounded;
      displayStatus = "Auto Checked-Out";
    } else if (status == 'leave') {
      statusColor = leaveColor;
      statusIcon = Icons.flight_takeoff_rounded;
      displayStatus = "On Leave";
    } else if (status == 'absent' || status == 'Absent') {
      statusColor = absentColor;
      statusIcon = Icons.cancel_rounded;
      displayStatus = "Absent";
    }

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 32),

              // Date Header & Status Pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMMM d, yyyy').format(date),
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: textMain,
                        letterSpacing: -0.5),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          displayStatus.toUpperCase(),
                          style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              letterSpacing: 0.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ✅ Time Details (Check In / Out) Logic Updates
              if (status == 'present' ||
                  status == 'auto_checkout' ||
                  status == 'checkin')
                Row(
                  children: [
                    Expanded(
                        child: _buildTimeCard("Check In", formatTime(checkin),
                            Icons.login_rounded, primaryBlue)),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _buildTimeCard(
                            "Check Out",
                            formatTime(checkout),
                            Icons.logout_rounded,
                            status == 'auto_checkout'
                                ? autoCheckoutColor
                                : leaveColor)),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: bgLight,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10)
                            ]),
                        child: Icon(Icons.event_busy_rounded,
                            size: 32, color: textMuted),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No Data Available",
                        style: TextStyle(
                            color: textMain,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        status.toLowerCase() == 'absent'
                            ? "Employee was marked absent."
                            : "No tracking logs found for this date.",
                        style: TextStyle(
                            color: textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ✅ OVERFLOW FIX APPLIED HERE
  Widget _buildTimeCard(
      String title, String time, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.04),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                      fontSize: 14,
                      color: textMuted,
                      fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              time,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textMain,
                  letterSpacing: -0.5),
            ),
          ),
        ],
      ),
    );
  }
}

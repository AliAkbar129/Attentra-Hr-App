import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

class LiveRosterScreen extends StatefulWidget {
  const LiveRosterScreen({super.key});

  @override
  State<LiveRosterScreen> createState() => _LiveRosterScreenState();
}

class _LiveRosterScreenState extends State<LiveRosterScreen>
    with SingleTickerProviderStateMixin {
  bool isLoading = true;
  List roster = [];
  Map stats = {"present": 0, "absent": 0, "leave": 0};

  // ✅ NEW: Search and Filter State
  String searchQuery = "";
  String selectedFilter = "All";

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  final Color presentColor = const Color(0xFF10B981); // Emerald
  final Color absentColor = const Color(0xFFF43F5E); // Rose
  final Color leaveColor = const Color(0xFFF59E0B); // Amber
  final Color autoCheckoutColor = const Color(0xFF8B5CF6); // ✅ NEW

  late AnimationController _animationController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    fetchLiveRoster();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchLiveRoster() async {
    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_live_roster.php"),
      );
      final data = jsonDecode(response.body);
      if (data["success"]) {
        setState(() {
          roster = data["roster"];
          stats = data["stats"];
        });
        _animationController.forward(from: 0.0);
      }
    } catch (e) {
      debugPrint("Error fetching roster: $e");
    }
    setState(() => isLoading = false);
  }

  // ✅ NEW: Dynamic Filtering Logic
  List get filteredRoster {
    return roster.where((emp) {
      final nameMatches = emp['username']
          .toString()
          .toLowerCase()
          .contains(searchQuery.toLowerCase());
      final codeMatches = emp['employee_code']
          .toString()
          .toLowerCase()
          .contains(searchQuery.toLowerCase());

      // ✅ Allow "present" filter to show checkin, checkout, and auto_checkout
      bool statusMatches = false;
      if (selectedFilter == "All") {
        statusMatches = true;
      } else if (selectedFilter.toLowerCase() == "present") {
        statusMatches = ['checkin', 'checkout', 'auto_checkout', 'present']
            .contains(emp['status'].toString().toLowerCase());
      } else {
        statusMatches = emp['status'].toString().toLowerCase() ==
            selectedFilter.toLowerCase();
      }

      return (nameMatches || codeMatches) && statusMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    String todayStr = DateFormat('EEEE, MMM dd').format(DateTime.now());
    final currentRoster = filteredRoster; // Grab the filtered list

    return Scaffold(
      backgroundColor: bgLight,
      body: Stack(
        children: [
          // 🌌 Deep Navy Header
          Container(
            height: 310, // Slightly taller to accommodate search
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
                      const Text("Live Roster",
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white),
                        onPressed: isLoading ? null : fetchLiveRoster,
                      ),
                    ],
                  ),
                ),

                // 📝 Title Area
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(todayStr,
                          style: TextStyle(
                              fontSize: 15,
                              color: Colors.white.withOpacity(0.7),
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      const Text("Who's In Today?",
                          style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -1.0)),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 🔍 Enterprise Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                      onChanged: (value) => setState(() => searchQuery = value),
                      decoration: InputDecoration(
                        hintText: "Search employee name or code...",
                        hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.5), fontSize: 15),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: Colors.white.withOpacity(0.7)),
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 16),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded,
                                    color: Colors.white.withOpacity(0.7),
                                    size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => searchQuery = "");
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 📊 Interactive Stats Row (Now acts as filters!)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Expanded(
                          child: _buildStatCard(
                              "Present",
                              stats["present"].toString(),
                              presentColor,
                              Icons.how_to_reg_rounded,
                              "present")),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _buildStatCard(
                              "Absent",
                              stats["absent"].toString(),
                              absentColor,
                              Icons.person_off_rounded,
                              "absent")),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _buildStatCard(
                              "Leave",
                              stats["leave"].toString(),
                              leaveColor,
                              Icons.beach_access_rounded,
                              "leave")),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 📜 The Roster List (With Pull-to-Refresh)
                Expanded(
                  child: isLoading
                      ? Center(
                          child: CircularProgressIndicator(color: primaryBlue))
                      : RefreshIndicator(
                          onRefresh: fetchLiveRoster,
                          color: primaryBlue,
                          child: currentRoster.isEmpty
                              ? _buildEmptyState()
                              : ListView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(
                                      parent: BouncingScrollPhysics()),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 10),
                                  itemCount: currentRoster.length,
                                  itemBuilder: (context, index) {
                                    final emp = currentRoster[index];
                                    return TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      duration: Duration(
                                          milliseconds:
                                              300 + (index * 50).clamp(0, 300)),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, value, child) {
                                        return Transform.translate(
                                          offset: Offset(0, 30 * (1 - value)),
                                          child: Opacity(
                                              opacity: value, child: child),
                                        );
                                      },
                                      child: _buildEmployeeRow(emp),
                                    );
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

  // ✅ Upgraded to act as a filter button
  Widget _buildStatCard(String title, String count, Color color, IconData icon,
      String filterValue) {
    bool isSelected = selectedFilter == filterValue || selectedFilter == "All";

    return GestureDetector(
      onTap: () {
        setState(() {
          // Toggle filter off if already selected, otherwise set it
          selectedFilter = selectedFilter == filterValue ? "All" : filterValue;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selectedFilter == filterValue ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
                color: selectedFilter == filterValue
                    ? color.withOpacity(0.2)
                    : Colors.blueGrey.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 8))
          ],
        ),
        child: Column(
          children: [
            Icon(icon,
                color: isSelected ? color : Colors.grey.shade400, size: 24),
            const SizedBox(height: 8),
            Text(count,
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? textMain : Colors.grey.shade400,
                    letterSpacing: -0.5)),
            Text(title,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? textMuted : Colors.grey.shade400)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployeeRow(Map emp) {
    String status = emp['status'];
    Color sColor = absentColor;
    IconData sIcon = Icons.cancel_rounded;
    String displayStatus = "Absent";

    // ✅ Map backend states perfectly to UI
    if (status == 'checkin' || status == 'present') {
      sColor = presentColor;
      sIcon = Icons.login_rounded;
      displayStatus = "Checked In";
    } else if (status == 'checkout') {
      sColor = leaveColor;
      sIcon = Icons.logout_rounded;
      displayStatus = "Checked Out";
    } else if (status == 'auto_checkout') {
      sColor = autoCheckoutColor;
      sIcon = Icons.sensors_rounded;
      displayStatus = "Auto Out";
    } else if (status == 'leave') {
      sColor = leaveColor;
      sIcon = Icons.flight_takeoff_rounded;
      displayStatus = "On Leave";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
              color: Colors.blueGrey.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
                color: sColor.withOpacity(0.1), shape: BoxShape.circle),
            child: Center(
              child: Text(
                emp['username'].toString().substring(0, 1).toUpperCase(),
                style: TextStyle(
                    color: sColor, fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(emp['username'],
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: textMain)),
                const SizedBox(height: 4),
                Text(emp['employee_code'],
                    style: TextStyle(
                        fontSize: 13,
                        color: textMuted,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: sColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(sIcon, size: 12, color: sColor),
                    const SizedBox(width: 4),
                    Text(displayStatus.toUpperCase(),
                        style: TextStyle(
                            color: sColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              // ✅ Dynamic Time Display based on exact timestamps
              if (status == 'checkin' || status == 'present')
                Text("In: ${emp['checkin_time']}",
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textMuted))
              else if (status == 'checkout' || status == 'auto_checkout')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("In: ${emp['checkin_time']}",
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade500)),
                    Text("Out: ${emp['checkout_time']}",
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: textMain)),
                  ],
                )
              else
                Text("--:--",
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade400)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      children: [
        const SizedBox(height: 60),
        Center(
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
                child: Icon(Icons.search_off_rounded,
                    size: 60, color: textMuted.withOpacity(0.5)),
              ),
              const SizedBox(height: 24),
              Text("No results found",
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                      letterSpacing: -0.5)),
              const SizedBox(height: 8),
              Text("Try adjusting your search or filters.",
                  style: TextStyle(
                      fontSize: 15,
                      color: textMuted,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

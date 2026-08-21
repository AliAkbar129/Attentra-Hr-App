import 'package:flutter/material.dart';
import 'package:flutter_application_1/attendance_screen.dart';
import 'package:flutter_application_1/check_attendance.dart';
import 'package:flutter_application_1/request_leave_screen.dart';
import 'package:flutter_application_1/login_screen.dart';
import 'package:flutter_application_1/register_face.dart';
import 'package:flutter_application_1/accept_leave_screen.dart';
import 'package:flutter_application_1/manager_announcement_screen.dart';
import 'package:flutter_application_1/employee_announcement_screen.dart';
import 'package:flutter_application_1/leave_records_screen.dart';
import 'package:flutter_application_1/create_user_screen.dart';
import 'package:flutter_application_1/all_employees_screen.dart';
import 'package:flutter_application_1/change_password_screen.dart';
import 'package:flutter_application_1/live_roster_screen.dart';
import 'package:flutter_application_1/manager_live_map_screen.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_application_1/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class DashboardScreen extends StatefulWidget {
  final String employeeCode;
  final String username;
  final String role;

  const DashboardScreen({
    required this.employeeCode,
    required this.username,
    required this.role,
    super.key,
  });

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int present = 0;
  int absent = 0;
  int leave = 0;
  int percentage = 0;
  int leaveBalance = 0;
  int yearlyLeavesTaken = 0;
  int pendingLeavesCount = 0;

  bool isLoadingStats = true;
  bool isLoadingLeave = true;

  String? profilePic;
  bool isLoadingProfile = true;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540);
  final Color primaryBlue = const Color(0xFF0F62FE);
  final Color bgLight = const Color(0xFFF8FAFC);
  final Color textMain = const Color(0xFF0F172A);
  final Color textMuted = const Color(0xFF64748B);
  final Color successColor = const Color(0xFF10B981);
  final Color dangerColor = const Color(0xFFF43F5E);

  @override
  void initState() {
    super.initState();

    // 🚨 THE DEAD MAN'S SWITCH: Run this before anything else!
    _runSecurityCheck();

    fetchDashboardStats();
    fetchLeaveBalance();
    fetchUserProfile();
    fetchPendingLeavesCount();
    _setupNotificationListeners();

    // Check once on load
    SyncService().syncOfflineData();
    SyncService().syncBackgroundLogs();

    // 🌐 UPGRADED: The Patient Internet Listener
    Connectivity().onConnectivityChanged.listen((connectivityResult) async {
      bool isOffline = (connectivityResult is List)
          ? connectivityResult.contains(ConnectivityResult.none)
          : connectivityResult == ConnectivityResult.none;

      if (!isOffline) {
        // ⏳ Give the router 5 seconds to actually establish an internet connection
        await Future.delayed(const Duration(seconds: 5));

        // NOW blast the vault to the server!
        SyncService().syncOfflineData();
        SyncService().syncBackgroundLogs();
      }
    });
  }

  // 🚨 ADD THIS METHOD RIGHT BELOW initState
  Future<void> _runSecurityCheck() async {
    final prefs = await SharedPreferences.getInstance();

    // Make sure 'current_employee_code' is the exact key you use to save their code when they log in!
    String? empCode = prefs.getString('current_employee_code');

    if (empCode != null) {
      // This will catch them instantly if they Force-Stopped the app during an active shift
      await SyncService().enforceTrackerHealth(empCode);
    }
  }
  // ================================
  // LOGIC & API
  // ================================

  void _setupNotificationListeners() async {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap();
    });

    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationTap();
      });
    }
  }

  void _handleNotificationTap() {
    if (widget.role == "employee") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const EmployeeAnnouncementScreen(),
        ),
      );
    }
  }

  Future<void> fetchPendingLeavesCount() async {
    if (widget.role != "manager") return;
    try {
      final response = await http.get(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_leaves.php"),
      );
      final data = jsonDecode(response.body);
      if (data['leaves'] != null) {
        List leavesList = data['leaves'];
        if (mounted) {
          setState(() {
            pendingLeavesCount = leavesList.length;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching pending leaves count: $e");
    }
  }

  Future<void> fetchUserProfile() async {
    setState(() => isLoadingProfile = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      String? savedLocalPath =
          prefs.getString('localProfilePic_${widget.employeeCode}');

      if (savedLocalPath != null && File(savedLocalPath).existsSync()) {
        setState(() {
          profilePic = savedLocalPath;
          isLoadingProfile = false;
        });
        return;
      }

      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_user_profile.php"),
        body: {"employee_code": widget.employeeCode},
      );

      final data = jsonDecode(response.body);

      if (data["success"] &&
          data["profile_pic"] != null &&
          data["profile_pic"].toString().isNotEmpty) {
        final String serverUrl = data["profile_pic"];
        final file = await _downloadAndSaveImage(serverUrl);
        await prefs.setString(
            'localProfilePic_${widget.employeeCode}', file.path);

        setState(() {
          profilePic = file.path;
        });
      }
    } catch (e) {
      debugPrint("Profile error: $e");
    }

    setState(() => isLoadingProfile = false);
  }

  Future<File> _downloadAndSaveImage(String url) async {
    final response = await http.get(Uri.parse(url));
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/profile_${widget.employeeCode}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await file.writeAsBytes(response.bodyBytes);
    return file;
  }

  void _showProfileOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Wrap(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: primaryBlue.withOpacity(0.1),
                    child: Icon(Icons.upload_rounded, color: primaryBlue),
                  ),
                  title: const Text("Upload New Picture",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadImage();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    File file = File(pickedFile.path);

    final compressedFile = await FlutterImageCompress.compressAndGetFile(
      file.path,
      "${file.path}_compressed.jpg",
      quality: 70,
    );

    if (compressedFile != null) {
      await _uploadImage(File(compressedFile.path));
    }
  }

  Future<void> _uploadImage(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/upload_profile_pic.php"),
      );

      request.fields['employee_code'] = widget.employeeCode;
      request.files
          .add(await http.MultipartFile.fromPath('image', imageFile.path));

      var response = await request.send();
      var res = await http.Response.fromStream(response);
      var data = jsonDecode(res.body);

      if (data['success'] == true) {
        final dir = await getApplicationDocumentsDirectory();
        final localFile = File(
            '${dir.path}/profile_${widget.employeeCode}_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await imageFile.copy(localFile.path);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'localProfilePic_${widget.employeeCode}', localFile.path);

        setState(() {
          profilePic = localFile.path;
        });

        if (mounted) {
          _showSnackBar("Profile updated successfully", isError: false);
        }
      } else {
        if (mounted) {
          _showSnackBar("Error: ${data['message']}", isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar("Upload crashed: $e", isError: true);
      }
    }
  }

  Future<void> fetchDashboardStats() async {
    setState(() => isLoadingStats = true);
    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_attendance_records.php"),
        body: {"employee_code": widget.employeeCode},
      );

      final data = jsonDecode(response.body);

      if (data["success"] == true) {
        List records = data["attendance"];

        DateTime today = DateTime.now();
        int currentMonth = today.month;
        int currentYear = today.year;

        int presentCountMonth = 0;
        int leaveCountMonth = 0;
        int leaveCountYear = 0;

        for (var record in records) {
          DateTime date = DateTime.parse(record["date"]);

          if (date.year == currentYear) {
            String status = record["status"];

            if (status == "leave") leaveCountYear++;

            if (date.month == currentMonth) {
              if (status == "present") presentCountMonth++;
              if (status == "leave") leaveCountMonth++;
            }
          }
        }

        int totalDaysElapsed = today.day;

        int absentCount =
            totalDaysElapsed - presentCountMonth - leaveCountMonth;
        if (absentCount < 0) absentCount = 0;

        int currentPercentage = 0;
        if (totalDaysElapsed > 0) {
          currentPercentage =
              ((presentCountMonth / totalDaysElapsed) * 100).round();
        }

        setState(() {
          present = presentCountMonth;
          leave = leaveCountMonth;
          yearlyLeavesTaken = leaveCountYear;
          absent = absentCount;
          percentage = currentPercentage;
        });
      }
    } catch (e) {
      debugPrint("Dashboard error: $e");
    }
    setState(() => isLoadingStats = false);
  }

  Future<void> fetchLeaveBalance() async {
    setState(() => isLoadingLeave = true);
    try {
      final response = await http.post(
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/get_leave_balance.php"),
        body: {"employee_code": widget.employeeCode},
      );

      final data = jsonDecode(response.body);

      if (data["success"]) {
        setState(() {
          leaveBalance = data["balance"];
        });
      }
    } catch (e) {
      debugPrint("Leave balance error: $e");
    }
    setState(() => isLoadingLeave = false);
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    // ==========================================
    // 🚨 1. THE LOGOUT FIREWALL (Blocks Cheaters)
    // ==========================================
    String today = DateTime.now().toIso8601String().split('T')[0];
    String? lastDate = prefs.getString('attendance_date');
    int count = prefs.getInt('attendance_count') ?? 0;

    if (lastDate == today && count == 1) {
      // 🛑 THEY ARE STILL CHECKED IN! Block the logout!
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              "Action Denied: You must Check-Out before logging out!",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(20),
          ),
        );
      }
      return; // ❌ Instantly aborts the logout process!
    }

    // ==========================================
    // 🛑 2. GHOST TRACKER KILL SWITCH
    // ==========================================
    final service = FlutterBackgroundService();
    bool isRunning = await service.isRunning();
    if (isRunning) {
      service.invoke("stopService"); // Instantly kills the background engine
    }

    // 🧹 3. CLEAR DATA & NAVIGATE
    await prefs.clear();

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    await Firebase.initializeApp();
    final remoteConfig = FirebaseRemoteConfig.instance;

    try {
      await remoteConfig.fetchAndActivate();
      final latestVersion = remoteConfig.getString('app_version');
      const currentVersion = '1.0.0';

      if (latestVersion != currentVersion) {
        _showUpdateDialog(context, latestVersion);
      } else {
        _showSnackBar("Your app is up-to-date!", isError: false);
      }
    } catch (e) {
      _showSnackBar('Failed to check for updates.', isError: true);
    }
  }

  void _showUpdateDialog(BuildContext context, String latestVersion) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Update Available',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'A new version ($latestVersion) is available. Please update.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final url = Uri.parse(
                  'https://play.google.com/store/apps/details?id=com.yourpackage.name');
              if (await canLaunchUrl(url)) {
                await launchUrl(url);
              }
            },
            child:
                const Text('Update Now', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
  // SMART GREETING LOGIC
  // ================================

  Widget _buildSmartGreetingRow() {
    final hour = DateTime.now().hour;
    String greeting;
    IconData icon;
    Color iconColor;

    if (hour >= 5 && hour < 12) {
      greeting = "Good Morning,";
      icon = Icons.wb_twilight_rounded; // Sunrise
      iconColor = const Color(0xFFFBBF24); // Warm Amber
    } else if (hour >= 12 && hour < 17) {
      greeting = "Good Afternoon,";
      icon = Icons.wb_sunny_rounded; // Full Sun
      iconColor = const Color(0xFFF59E0B); // Deeper Amber
    } else if (hour >= 17 && hour < 21) {
      greeting = "Good Evening,";
      icon = Icons.nights_stay_rounded; // Moon and stars
      iconColor = const Color(0xFF818CF8); // Indigo
    } else {
      greeting = "Working Late,";
      icon = Icons.bedtime_rounded; // Moon
      iconColor = const Color(0xFF94A3B8); // Slate
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: iconColor, size: 16),
        const SizedBox(width: 6),
        Text(
          greeting,
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  // ================================
  // ULTRA-PREMIUM UI
  // ================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🌌 1. Custom Hero Header
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: widget.role == "employee" ? 280 : 220,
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
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        // 🔝 Custom Top Bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Image.asset('assets/logo2.png',
                                height: 32, color: Colors.white),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.system_update_rounded,
                                      color: Colors.white70),
                                  onPressed: () => _checkForAppUpdate(context),
                                  splashRadius: 24,
                                ),
                                IconButton(
                                  icon: const Icon(Icons.logout_rounded,
                                      color: Colors.white70),
                                  onPressed: () => _logout(context),
                                  splashRadius: 24,
                                ),
                              ],
                            )
                          ],
                        ),
                        const SizedBox(height: 30),

                        // 👤 Profile & TOP TIER Smart Greeting
                        Row(
                          children: [
                            GestureDetector(
                              onTap: _showProfileOptions,
                              child: Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  Container(
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.2),
                                          width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.2),
                                            blurRadius: 15,
                                            offset: const Offset(0, 5))
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: isLoadingProfile
                                          ? const Center(
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white),
                                            )
                                          : profilePic != null &&
                                                  profilePic!.isNotEmpty
                                              ? (profilePic!.startsWith('http')
                                                  ? Image.network(profilePic!,
                                                      fit: BoxFit.cover)
                                                  : Image.file(
                                                      File(profilePic!),
                                                      fit: BoxFit.cover,
                                                      key:
                                                          ValueKey(profilePic)))
                                              : const Icon(Icons.person,
                                                  color: Colors.white,
                                                  size: 30),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: primaryBlue,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: primaryDark, width: 2),
                                    ),
                                    child: const Icon(Icons.camera_alt,
                                        size: 12, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // ✅ SMART GREETING ROW
                                  _buildSmartGreetingRow(),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.username,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 📊 OVERLAPPING STATS CARD (Employees Only)
                if (widget.role == "employee")
                  Positioned(
                    bottom: -40,
                    left: 24,
                    right: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blueGrey.withOpacity(0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                          )
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _showAttendanceDetailsSheet,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 20),
                                      child: _buildPremiumStat(
                                        title: 'Attendance',
                                        value: isLoadingStats
                                            ? "..."
                                            : "$percentage%",
                                        icon: Icons.donut_large_rounded,
                                        color: primaryBlue,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                  width: 1,
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  color: Colors.grey.shade200),
                              Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _showLeaveBalanceSheet,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 20),
                                      child: _buildPremiumStat(
                                        title: 'Leave Balance',
                                        value: isLoadingLeave
                                            ? "..."
                                            : "$leaveBalance",
                                        icon: Icons.beach_access_rounded,
                                        color: successColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            SizedBox(height: widget.role == "employee" ? 70 : 30),

            // 🎛️ 2. BENTO UI WORKSPACE
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workspace',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textMain,
                        letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 20),

                  // ==============================
                  // EMPLOYEE LAYOUT
                  // ==============================
                  if (widget.role == "employee") ...[
                    _buildHeroCard(
                      title: "Ready for work?",
                      subtitle: "Tap to Mark Attendance",
                      icon: Icons.fingerprint_rounded,
                      colors: [primaryBlue, const Color(0xFF06B6D4)],
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => AttendanceScreen(
                                  employeeCode: widget.employeeCode)),
                        );
                        fetchDashboardStats();
                        fetchLeaveBalance();
                      },
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.05,
                      children: [
                        _buildGridCard(
                          title: 'Request\nLeave',
                          icon: Icons.edit_calendar_rounded,
                          color: const Color(0xFF8B5CF6),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => RequestLeaveScreen(
                                      employeeCode: widget.employeeCode)),
                            );
                            fetchLeaveBalance();
                          },
                        ),
                        _buildGridCard(
                          title: 'Check\nAttendance',
                          icon: Icons.insert_chart_outlined_rounded,
                          color: const Color(0xFFF59E0B),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CheckAttendanceScreen(
                                    employeecode: widget.employeeCode)),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Leave\nRecords',
                          icon: Icons.work_history_rounded,
                          color: const Color(0xFF6366F1),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => LeaveRecordsScreen(
                                    employeeCode: widget.employeeCode,
                                    role: widget.role)),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Company\nBoard',
                          icon: Icons.campaign_rounded,
                          color: const Color(0xFFEC4899),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const EmployeeAnnouncementScreen()),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Register\nFace',
                          icon: Icons.face_retouching_natural_rounded,
                          color: const Color(0xFF14B8A6),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => RegisterFaceScreen(
                                      employeeCode: widget.employeeCode)),
                            );
                          },
                        ),
                        _buildGridCard(
                          title: 'Change\nPassword',
                          icon: Icons.shield_rounded,
                          color: const Color(0xFF334155),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ChangePasswordScreen(
                                    employeeCode: widget.employeeCode)),
                          ),
                        ),
                      ],
                    ),
                  ],

                  // ==============================
                  // MANAGER LAYOUT
                  // ==============================
                  if (widget.role == "manager") ...[
                    // ✅ FIXED MANAGER HERO: Identical dimensions to Employee Hero
                    _buildHeroCard(
                      title: "Who's In Today?",
                      subtitle: "Tap to view live roster",
                      icon: Icons.radar_rounded,
                      colors: [
                        const Color(0xFFF59E0B),
                        const Color(0xFFD97706)
                      ],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const LiveRosterScreen()),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.05,
                      children: [
                        _buildGridCard(
                          title: 'Leave\nApprovals',
                          icon: Icons.fact_check_outlined,
                          color: const Color(0xFF10B981),
                          badgeCount: pendingLeavesCount,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => AcceptLeaveScreen(
                                      employeeCode: widget.employeeCode)),
                            );
                            fetchPendingLeavesCount();
                          },
                        ),
                        _buildGridCard(
                          title: 'All Leave\nRecords',
                          icon: Icons.folder_shared_rounded,
                          color: const Color(0xFF6366F1),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => LeaveRecordsScreen(
                                    employeeCode: widget.employeeCode,
                                    role: widget.role)),
                          ),
                        ),
                        // inside dashboard_screen.dart, inside the Manager layout
                        _buildGridCard(
                          title: 'Live GPS\nMap',
                          icon: Icons.map_rounded,
                          color: const Color(0xFF3B82F6), // Blue
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ManagerLiveMapScreen()),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Broadcast\nNotice',
                          icon: Icons.add_alert_rounded,
                          color: const Color(0xFFF43F5E),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ManagerAnnouncementScreen(
                                    managerId: widget.employeeCode,
                                    managerName: widget.username)),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Company\nDirectory',
                          icon: Icons.people_alt_rounded,
                          color: const Color(0xFF3B82F6),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const AllEmployeesScreen()),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Add New\nEmployee',
                          icon: Icons.person_add_alt_1_rounded,
                          color: const Color(0xFF8B5CF6),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CreateUserScreen()),
                          ),
                        ),
                        _buildGridCard(
                          title: 'Change\nPassword',
                          icon: Icons.shield_rounded,
                          color: const Color(0xFF334155),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ChangePasswordScreen(
                                    employeeCode: widget.employeeCode)),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================
  // NEW ENTERPRISE UI COMPONENTS
  // ================================

  // 🌟 The Massive Hero Card (Fixed with maxLines)
  Widget _buildHeroCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1, // ✅ Prevents card stretching
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.8),
                        ),
                        maxLines: 1, // ✅ Prevents card stretching
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    color: Colors.white.withOpacity(0.5), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ⏹️ The Square Grid Card
  Widget _buildGridCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          splashColor: color.withOpacity(0.1),
          highlightColor: color.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: color, size: 28),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          constraints:
                              const BoxConstraints(minWidth: 20, minHeight: 20),
                          decoration: BoxDecoration(
                            color: dangerColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              badgeCount > 9 ? '9+' : badgeCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textMain,
                    height: 1.2,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumStat({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: textMain,
            letterSpacing: -1.0,
          ),
        ),
      ],
    );
  }

  // ================================
  // BOTTOM SHEETS
  // ================================

  void _showAttendanceDetailsSheet() {
    final currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());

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
              Text(
                "Attendance Overview",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textMain,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              Text(
                currentMonth,
                style: TextStyle(
                    fontSize: 15,
                    color: textMuted,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _buildDetailCard("Present", present.toString(),
                        primaryBlue, Icons.check_circle_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDetailCard("Absent", absent.toString(),
                        dangerColor, Icons.cancel_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDetailCard("Leave", leave.toString(),
                        const Color(0xFFF59E0B), Icons.beach_access_rounded),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLeaveBalanceSheet() {
    int annualRemaining = 60 - yearlyLeavesTaken;
    if (annualRemaining < 0) annualRemaining = 0;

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
              Text(
                "Leave Allowances",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textMain,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              Text(
                "Your available time off balances.",
                style: TextStyle(
                    fontSize: 15,
                    color: textMuted,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _buildDetailCard(
                        "This Month",
                        leaveBalance.toString(),
                        successColor,
                        Icons.calendar_month_rounded),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDetailCard(
                        "Full Year",
                        annualRemaining.toString(),
                        primaryBlue,
                        Icons.date_range_rounded),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailCard(
      String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.5),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

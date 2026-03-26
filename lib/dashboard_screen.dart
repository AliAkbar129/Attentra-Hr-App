import 'package:flutter/material.dart';
import 'package:flutter_application_1/attendance_screen.dart';
import 'package:flutter_application_1/check_attendance.dart';
import 'package:flutter_application_1/request_leave_screen.dart';
import 'package:flutter_application_1/login_screen.dart';
import 'package:flutter_application_1/register_face.dart';
import 'package:flutter_application_1/accept_leave_screen.dart';
// ✅ Announcement Screen Imports included
import 'package:flutter_application_1/manager_announcement_screen.dart';
import 'package:flutter_application_1/employee_announcement_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // ✅ Added Firebase Messaging Import
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart'; // ✅ Added for local file storage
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
  int leaveBalance = 5;
  bool isLoadingStats = true;
  bool isLoadingLeave = true;

  String? profilePic; // Will hold the local path (or URL as a fallback)
  bool isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    fetchDashboardStats();
    fetchLeaveBalance();
    fetchUserProfile();

    // ✅ Initialize notification redirect listeners
    _setupNotificationListeners();
  }

  // ================================
  // ✅ NOTIFICATION REDIRECT LOGIC
  // ================================

  void _setupNotificationListeners() async {
    // 1. App is in the BACKGROUND (minimized) and user taps the notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("🔔 Notification tapped while in background!");
      _handleNotificationTap();
    });

    // 2. App is completely CLOSED (terminated) and user taps the notification
    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      print("🔔 Notification tapped from terminated state!");

      // We use addPostFrameCallback to ensure the Dashboard is fully rendered
      // before we try to push a new screen on top of it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationTap();
      });
    }
  }

  void _handleNotificationTap() {
    // Only redirect if the current logged-in user is an employee
    if (widget.role == "employee") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const EmployeeAnnouncementScreen(),
        ),
      );
    }
  }

  // ================================
  // ✅ LOCAL CACHING LOGIC
  // ================================

  Future<void> fetchUserProfile() async {
    setState(() => isLoadingProfile = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      // Use employee code in the key so different users have different caches
      String? savedLocalPath =
          prefs.getString('localProfilePic_${widget.employeeCode}');

      // 1. CHECK LOCAL STORAGE FIRST
      if (savedLocalPath != null && File(savedLocalPath).existsSync()) {
        setState(() {
          profilePic = savedLocalPath;
          isLoadingProfile = false;
        });
        return; // Exit early! No need to hit the server.
      }

      // 2. FALLBACK TO SERVER IF LOCAL FILE IS MISSING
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

        // Download the image from the server and save it locally
        final file = await _downloadAndSaveImage(serverUrl);

        // Save the new local path to SharedPreferences
        await prefs.setString(
            'localProfilePic_${widget.employeeCode}', file.path);

        setState(() {
          profilePic = file.path;
        });
      }
    } catch (e) {
      print("Profile error: $e");
    }

    setState(() => isLoadingProfile = false);
  }

  // Helper method to download image from URL and save to local device storage
  Future<File> _downloadAndSaveImage(String url) async {
    final response = await http.get(Uri.parse(url));
    final dir = await getApplicationDocumentsDirectory();
    // Using timestamp to ensure Flutter's Image cache notices the new file
    final file = File(
        '${dir.path}/profile_${widget.employeeCode}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await file.writeAsBytes(response.bodyBytes);
    return file;
  }

  void _showProfileOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.upload),
                title: const Text("Upload Picture"),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndUploadImage();
                },
              ),
            ],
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
      file.path + "_compressed.jpg",
      quality: 70,
    );

    await _uploadImage(File(compressedFile!.path));
  }

  Future<void> _uploadImage(File imageFile) async {
    try {
      print("📤 Upload started");

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(
            "https://softwareengineerz.com/attendance_api/upload_profile_pic.php"),
      );

      request.fields['employee_code'] = widget.employeeCode;
      request.files
          .add(await http.MultipartFile.fromPath('image', imageFile.path));

      print("📦 Sending request to server...");
      var response = await request.send();
      var res = await http.Response.fromStream(response);
      var data = jsonDecode(res.body);

      if (data['success'] == true) {
        print("✅ Server upload successful. Saving locally...");

        // 1. Save the compressed image to local document directory
        final dir = await getApplicationDocumentsDirectory();
        final localFile = File(
            '${dir.path}/profile_${widget.employeeCode}_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await imageFile.copy(localFile.path);

        // 2. Update SharedPreferences with the new local path
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'localProfilePic_${widget.employeeCode}', localFile.path);

        // 3. Update the UI
        setState(() {
          profilePic = localFile.path;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Profile updated locally and on server")),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: ${data['message']}")),
          );
        }
      }
    } catch (e) {
      print("🔥 EXCEPTION: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Upload crashed: $e")),
        );
      }
    }
  }

  // ================================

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

        int presentCount = 0;
        int leaveCount = 0;
        DateTime? firstPresentDate;

        for (var record in records) {
          DateTime date = DateTime.parse(record["date"]);
          DateTime dateOnly = DateTime(date.year, date.month, date.day);

          String status = record["status"];

          if (status == "present") {
            presentCount++;

            if (firstPresentDate == null ||
                dateOnly.isBefore(firstPresentDate)) {
              firstPresentDate = dateOnly;
            }
          }

          if (status == "leave") {
            leaveCount++;
          }
        }

        int absentCount = 0;

        if (firstPresentDate != null) {
          DateTime today = DateTime.now();

          int totalDays = today.difference(firstPresentDate).inDays + 1;

          absentCount = totalDays - presentCount - leaveCount;

          if (absentCount < 0) absentCount = 0;

          int percentage = ((presentCount / totalDays) * 100).round();

          setState(() {
            present = presentCount;
            leave = leaveCount;
            absent = absentCount;
            this.percentage = percentage;
          });
        }
      }
    } catch (e) {
      print("Dashboard error: $e");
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
      print("Leave balance error: $e");
    }

    setState(() => isLoadingLeave = false);
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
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
        _showNoUpdateDialog(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to check for updates.')),
      );
    }
  }

  void _showNoUpdateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('No Updates Available'),
        content: const Text('Your app is up-to-date!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showUpdateDialog(BuildContext context, String latestVersion) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update Available'),
        content: Text(
          'A new version ($latestVersion) is available. Please update.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final url = Uri.parse(
                  'https://play.google.com/store/apps/details?id=com.yourpackage.name');
              if (await canLaunchUrl(url)) {
                await launchUrl(url);
              }
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Image.asset('assets/logo.png', height: 35, color: Colors.white),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'update') {
                _checkForAppUpdate(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'update',
                child: Text('Check for Updates'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              /// ================= HEADER =================
              Container(
                padding: const EdgeInsets.only(
                    top: kToolbarHeight - 20, left: 20, right: 20, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Welcome back,',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white70,
                                ),
                              ),
                              Text(
                                widget.username,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),

                        /// PROFILE PIC
                        GestureDetector(
                          onTap: _showProfileOptions,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                                child: ClipOval(
                                  child: isLoadingProfile
                                      ? const Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : profilePic != null &&
                                              profilePic!.isNotEmpty
                                          // Safely check if the string is a URL or a Local File Path
                                          ? (profilePic!.startsWith('http')
                                              ? Image.network(profilePic!,
                                                  fit: BoxFit.cover)
                                              : Image.file(File(profilePic!),
                                                  fit: BoxFit.cover,
                                                  key: ValueKey(profilePic)))
                                          : const Icon(Icons.person,
                                              color: Colors.white),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 14,
                                  color: Color(0xFF0D47A1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    /// ✅ SHOW STATS ONLY FOR EMPLOYEE
                    if (widget.role == "employee")
                      Row(
                        children: [
                          _buildStatCard(
                            label: 'Attendance',
                            value: isLoadingStats ? "..." : "$percentage%",
                            icon: Icons.timer,
                          ),
                          const SizedBox(width: 15),
                          _buildStatCard(
                            label: 'Leave Balance',
                            value: isLoadingLeave ? "..." : "$leaveBalance",
                            icon: Icons.beach_access,
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              /// ================= BODY =================
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Quick Actions',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),

                        /// EMPLOYEE ACTIONS
                        if (widget.role == "employee") ...[
                          _buildActionChip(
                            icon: Icons.face,
                            label: 'Register Face',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RegisterFaceScreen(
                                    employeeCode: widget.employeeCode,
                                  ),
                                ),
                              );
                              fetchDashboardStats();
                              fetchLeaveBalance();
                            },
                          ),
                          _buildActionChip(
                            icon: Icons.calendar_today,
                            label: 'Mark Attendance',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AttendanceScreen(
                                    employeeCode: widget.employeeCode,
                                  ),
                                ),
                              );
                              fetchDashboardStats();
                              fetchLeaveBalance();
                            },
                          ),
                          _buildActionChip(
                            icon: Icons.list_alt,
                            label: 'Check Attendance',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CheckAttendanceScreen(
                                    employeecode: widget.employeeCode,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildActionChip(
                            icon: Icons.assignment,
                            label: 'Request Leave',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RequestLeaveScreen(
                                    employeeCode: widget.employeeCode,
                                  ),
                                ),
                              );
                              fetchLeaveBalance();
                            },
                          ),
                          // ✅ RESTORED: Employee Announcement Button
                          _buildActionChip(
                            icon: Icons.campaign_rounded,
                            label: 'View Announcements',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const EmployeeAnnouncementScreen(),
                                ),
                              );
                            },
                          ),
                        ],

                        /// MANAGER ACTION
                        if (widget.role == "manager") ...[
                          _buildActionChip(
                            icon: Icons.approval,
                            label: 'Accept Leave Requests',
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AcceptLeaveScreen(
                                    employeeCode: widget.employeeCode,
                                  ),
                                ),
                              );
                            },
                          ),
                          // ✅ RESTORED: Manager Announcement Button
                          _buildActionChip(
                            icon: Icons.add_alert_rounded,
                            label: 'Create Announcement',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ManagerAnnouncementScreen(
                                    managerId: widget.employeeCode,
                                    managerName: widget.username,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],

                        const SizedBox(height: 20),

                        /// ✅ SHOW STATISTICS ONLY FOR EMPLOYEE
                        if (widget.role == "employee")
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0D47A1).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Statistics',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                isLoadingStats
                                    ? const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: [
                                          _buildStatisticItem('Present',
                                              '$present', Icons.check_circle),
                                          _buildStatisticItem('Absent',
                                              '$absent', Icons.cancel),
                                          _buildStatisticItem('Leave', '$leave',
                                              Icons.beach_access),
                                        ],
                                      ),
                              ],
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
      ),
    );
  }

  Widget _buildStatCard(
      {required String label, required String value, required IconData icon}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 30),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D47A1).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: const Color(0xFF0D47A1)),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 16, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF0D47A1)),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

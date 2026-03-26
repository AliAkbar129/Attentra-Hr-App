import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart'; // Added Firebase Core import
import 'package:flutter_application_1/login_screen.dart';
import 'package:flutter_application_1/dashboard_screen.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // MUST initialize Firebase before any Firebase services are used!
  await Firebase.initializeApp();

  await NotificationService.initialize();

  final prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  final String employeeCode = prefs.getString('employeeCode') ?? '';
  final String username = prefs.getString('username') ?? '';
  final String role = prefs.getString('role') ?? '';

  runApp(AttendanceApp(
    isLoggedIn: isLoggedIn,
    employeeCode: employeeCode,
    username: username,
    role: role,
  ));
}

class AttendanceApp extends StatefulWidget {
  final bool isLoggedIn;
  final String employeeCode;
  final String username;
  final String role;

  const AttendanceApp({
    Key? key,
    required this.isLoggedIn,
    required this.employeeCode,
    required this.username,
    required this.role,
  }) : super(key: key);

  @override
  _AttendanceAppState createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  late Connectivity _connectivity;
  late Stream<List<ConnectivityResult>> _connectivityStream;

  @override
  void initState() {
    super.initState();

    _connectivity = Connectivity();
    _connectivityStream = _connectivity.onConnectivityChanged;

    _connectivityStream.listen((List<ConnectivityResult> event) {
      if (event.isNotEmpty) {
        ConnectivityResult result = event.first;

        if (result == ConnectivityResult.mobile ||
            result == ConnectivityResult.wifi) {
          // Device is online
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: widget.isLoggedIn
          ? DashboardScreen(
              employeeCode: widget.employeeCode,
              username: widget.username,
              role: widget.role,
            )
          : const LoginScreen(),
    );
  }
}

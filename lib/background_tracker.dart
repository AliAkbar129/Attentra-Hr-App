import 'dart:async';
import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import 'local_database.dart';

class BackgroundTracker {
  // ✅ Strict 2-Minute Grace Period (120 seconds)
  static const int gracePeriodSeconds = 120;

  // 🚧 TESTING MODE: Set to 24 so the auto-kill timer never triggers
  static const int dutyEndHour = 24;

  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'tracking_channel',
      'Live Tracking',
      description: 'This channel is used for live location tracking.',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'tracking_channel',
        initialNotificationTitle: 'AHR Tracking Active',
        initialNotificationContent: 'Monitoring location securely',
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();
    await Firebase.initializeApp();

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    final prefs = await SharedPreferences.getInstance();
    String? employeeCode = prefs.getString('current_employee_code');
    String? employeeName = prefs.getString('current_employee_name');
    if (employeeCode == null) return;

    int gpsOffSeconds = 0;

    Timer.periodic(const Duration(seconds: 30), (timer) async {
      final now = DateTime.now();
      String exactTime = now.toIso8601String();

      // ==========================================
      // ✅ 1. WORKING HOURS ENFORCER (Auto-Checkout)
      // ==========================================
      if (now.hour >= dutyEndHour) {
        await _logToSQLite(
            employeeCode, 0, 0, "AUTO_CHECKOUT_SHIFT_ENDED", exactTime);
        _pushToFirebase(employeeCode, employeeName ?? "Employee", 0, 0,
            "Shift Ended - Offline");

        // 🔓 FIX: Max out the local count so Logout button works!
        final innerPrefs = await SharedPreferences.getInstance();
        await innerPrefs.setInt('attendance_count', 2);

        await _firePermanentNotification("Shift Ended",
            "Tracking disabled for the day. Have a good evening!");
        await _syncLogInstantly(
            employeeCode, "AUTO_CHECKOUT_SHIFT_ENDED", exactTime);

        timer.cancel();
        service.stopSelf();
        return;
      }

      // ==========================================
      // 🛡️ 2. THE BLINDFOLD TRAP (Hardware + Permissions)
      // ==========================================
      bool isHardwareOn = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();
      bool isPermissionDenied = (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever);

      // If they turned off GPS OR revoked permissions mid-shift...
      if (!isHardwareOn || isPermissionDenied) {
        gpsOffSeconds += 30; // Increment violation time
        int remainingSeconds = gracePeriodSeconds - gpsOffSeconds;

        if (remainingSeconds <= 0) {
          // 🔴 TIME IS UP! MARK ABSENT!
          await _logToSQLite(
              employeeCode, 0, 0, "ABSENT_VIOLATION_GPS_OFF", exactTime);
          _pushToFirebase(employeeCode, employeeName ?? "Employee", 0, 0,
              "Absent - Location Disabled");

          // Lock their app locally and FIX LOGOUT BUG
          final innerPrefs = await SharedPreferences.getInstance();
          String today = exactTime.split('T')[0];
          await innerPrefs.setString('absent_date', today);
          await innerPrefs.setInt('attendance_count', 2); // 🔓 Fixes logout

          await _firePermanentNotification("Shift Terminated ❌",
              "You were marked absent for disabling location access.");
          await _syncLogInstantly(
              employeeCode, "ABSENT_VIOLATION_GPS_OFF", exactTime);

          timer.cancel();
          service.stopSelf();
          return;
        } else {
          // ⚠️ WARNING TICK
          await _logToSQLite(employeeCode, 0, 0, "GPS_OFF_WARNING", exactTime);
          _pushToFirebase(employeeCode, employeeName ?? "Employee", 0, 0,
              "Location OFF - Warning");

          if (service is AndroidServiceInstance) {
            service.setForegroundNotificationInfo(
              title: "⚠️ LOCATION DISABLED!",
              content:
                  "Restore location access in $remainingSeconds seconds or be marked absent!",
            );
          }
          return; // Skip coordinates check since we can't see them
        }
      }

      // 🟢 LOCATION IS RESTORED: Reset the warning timer!
      if (gpsOffSeconds > 0) {
        gpsOffSeconds = 0;
      }

      try {
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);

        // ==========================================
        // 🚨 3. THE TELEPORTER TRAP (Fake GPS)
        // ==========================================
        if (position.isMocked) {
          // They are using a fake GPS app! Treat it as a severe violation.
          await _logToSQLite(
              employeeCode,
              0,
              0,
              "ABSENT_VIOLATION_TRACKER_KILLED",
              exactTime); // Reusing the ban flag

          final innerPrefs = await SharedPreferences.getInstance();
          String today = exactTime.split('T')[0];
          await innerPrefs.setString('absent_date', today);
          await innerPrefs.setInt('attendance_count', 2); // 🔓 Fixes logout

          await _firePermanentNotification("Shift Terminated ❌",
              "System detected a Fake GPS application. Action reported.");
          await _syncLogInstantly(
              employeeCode, "ABSENT_VIOLATION_TRACKER_KILLED", exactTime);

          timer.cancel();
          service.stopSelf();
          return;
        }

        // ==========================================
        // 📍 4. STANDARD GEOFENCE CHECK
        // ==========================================
        double officeLat = 31.451178;
        double officeLng = 73.693510;
        double radius = 50;

        double distance = Geolocator.distanceBetween(
            officeLat, officeLng, position.latitude, position.longitude);
        String status =
            (distance <= radius) ? "Inside Geofence" : "Outside Geofence";

        if (status == "Outside Geofence") {
          // 🚪 THEY LEFT THE BUILDING
          await _logToSQLite(employeeCode, position.latitude,
              position.longitude, "AUTO_CHECKOUT_EXITED", exactTime);
          _pushToFirebase(employeeCode, employeeName ?? "Employee",
              position.latitude, position.longitude, "Exited Boundary");

          // 🔓 FIX: Max out the local count so Logout button works!
          final innerPrefs = await SharedPreferences.getInstance();
          await innerPrefs.setInt('attendance_count', 2);

          await _firePermanentNotification("Auto Checked-Out 🚪",
              "You exited the office boundary. Have a great day!");
          await _syncLogInstantly(
              employeeCode, "AUTO_CHECKOUT_EXITED", exactTime);

          // KILL THE TRACKER
          timer.cancel();
          service.stopSelf();
          return;
        } else {
          // 🟢 STILL INSIDE THE GEOFENCE
          await _logToSQLite(employeeCode, position.latitude,
              position.longitude, "TRACKING_PING", exactTime);
          _pushToFirebase(employeeCode, employeeName ?? "Employee",
              position.latitude, position.longitude, status);

          if (service is AndroidServiceInstance) {
            service.setForegroundNotificationInfo(
              title: "AHR Tracking Active",
              content:
                  "Last ping at ${now.hour}:${now.minute.toString().padLeft(2, '0')}",
            );
          }
        }
      } catch (e) {
        debugPrint("Error grabbing location in background: $e");
      }
    });
  }

  // ==========================================
  // 💾 VAULT LOGGING
  // ==========================================
  static Future<void> _logToSQLite(String empCode, double lat, double lng,
      String event, String timestamp) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('location_logs', {
      'employee_code': empCode,
      'latitude': lat,
      'longitude': lng,
      'timestamp': timestamp,
      'event_type': event,
      'is_synced': 0,
    });
  }

  // ==========================================
  // 🔥 FIREBASE REALTIME UPDATE
  // ==========================================
  static Future<void> _pushToFirebase(String empCode, String name, double lat,
      double lng, String status) async {
    final connectivityResult = await Connectivity().checkConnectivity();
    bool isOffline = (connectivityResult is List)
        ? connectivityResult.contains(ConnectivityResult.none)
        : connectivityResult == ConnectivityResult.none;

    if (!isOffline) {
      try {
        final ref = FirebaseDatabase.instance.ref("live_tracking/$empCode");
        await ref.set({
          "username": name,
          "latitude": lat,
          "longitude": lng,
          "status": status,
          "last_update": DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint("Firebase Push Error: $e");
      }
    }
  }

  // ==========================================
  // 🚀 DYING BREATH ACTIONS
  // ==========================================

  // 1. Shoot a permanent notification that Android can't delete
  static Future<void> _firePermanentNotification(
      String title, String body) async {
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'permanent_alerts',
      'System Alerts',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond, // Unique ID so they stack
      title,
      body,
      platformDetails,
    );
  }

  // 2. Instantly update MySQL before the service dies (if online)
  static Future<void> _syncLogInstantly(
      String empCode, String event, String timestamp) async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      bool isOffline = (connectivityResult is List)
          ? connectivityResult.contains(ConnectivityResult.none)
          : connectivityResult == ConnectivityResult.none;

      if (!isOffline) {
        final response = await http.post(
          Uri.parse(
              'https://softwareengineerz.com/attendance_api/sync_background_logs.php'),
          body: {
            'employeeCode': empCode,
            'eventType': event,
            'timestamp': timestamp,
          },
        ).timeout(const Duration(seconds: 15));

        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          // If MySQL received it, flag it as synced in SQLite so we don't upload it again later
          final db = await LocalDatabase.instance.database;
          await db.rawUpdate(
              'UPDATE location_logs SET is_synced = 1 WHERE employee_code = ? AND timestamp = ?',
              [empCode, timestamp]);
        }
      }
    } catch (e) {
      debugPrint("Instant sync failed: $e");
    }
  }
}

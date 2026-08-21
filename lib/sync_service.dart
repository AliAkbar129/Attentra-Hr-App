import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:image/image.dart' as img;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_background_service/flutter_background_service.dart'; // ✅ ADDED FOR KILL SWITCH
import 'local_database.dart';
import 'config.dart';

class SyncService {
  // ==========================================
  // 🔒 THE SYNC LOCKS
  // ==========================================
  static bool _isSyncing = false;
  static bool _isLogSyncing = false;

  // ==========================================
  // 🌐 THE ULTIMATE INTERNET CHECK
  // ==========================================
  Future<bool> hasInternet() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      bool isHardwareOffline = (connectivityResult is List)
          ? connectivityResult.contains(ConnectivityResult.none)
          : connectivityResult == ConnectivityResult.none;

      if (isHardwareOffline) return false;

      final result = await InternetAddress.lookup('softwareengineerz.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ==========================================
  // 🛡️ LOCAL STATE BRAIN (Counts & Blocks)
  // ==========================================

  // ✅ NEW: Checks if they were marked absent by the background tracker today
  Future<bool> _isMarkedAbsentToday() async {
    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    return prefs.getString('absent_date') == today;
  }

  Future<int> _getTodayAttendanceCount() async {
    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String? lastDate = prefs.getString('attendance_date');

    if (lastDate != today) {
      return 0; // It's a brand new day, count is 0
    }
    return prefs.getInt('attendance_count') ?? 0;
  }

  Future<void> _incrementAttendanceCount() async {
    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String? lastDate = prefs.getString('attendance_date');
    int count = prefs.getInt('attendance_count') ?? 0;

    if (lastDate != today) {
      await prefs.setString('attendance_date', today);
      await prefs.setInt('attendance_count', 1);
    } else {
      await prefs.setInt('attendance_count', count + 1);
    }
  }

  Future<void> _maxOutAttendanceCount() async {
    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    await prefs.setString('attendance_date', today);
    await prefs.setInt('attendance_count', 2);
  }

  // ==========================================
  // ✅ 1. THE SMART ROUTER (OFFLINE/ONLINE)
  // ==========================================
  Future<Map<String, dynamic>> handleAttendanceSubmission({
    required String employeeCode,
    required String latitude,
    required String longitude,
    required File image,
    required String username,
    required String status,
    required String gpsTimestamp,
  }) async {
    try {
      // 🛑 1. CHECK ABSENT LOCK FIRST (Stops them immediately!)
      bool isAbsent = await _isMarkedAbsentToday();
      if (isAbsent) {
        return {
          "success": false,
          "message":
              "Attendance Blocked: You were marked absent today due to policy violation."
        };
      }

      // ✅ 2. CHECK LOCAL DAILY LIMIT FIRST
      int currentCount = await _getTodayAttendanceCount();

      if (currentCount >= 2) {
        return {
          "success": false,
          "message": "Attendance already completed for today."
        };
      }

      // ✅ 3. DETERMINE CHECK-IN OR CHECK-OUT LOCALLY
      String localType = (currentCount == 0) ? "checkin" : "checkout";

      // Compress the image
      final compressedImage = await compressImage(image);
      bool isOnline = await hasInternet();

      if (!isOnline) {
        // 🔴 OFFLINE MODE: Vault it securely in SQLite
        await LocalDatabase.instance.insertOfflineAttendance({
          'employee_code': employeeCode,
          'username': username,
          'latitude': latitude,
          'longitude': longitude,
          'image_path': compressedImage.path,
          'status': status,
          'exact_timestamp': gpsTimestamp,
          'is_synced': 0,
        });

        // Update the local counter so they can't spam it
        await _incrementAttendanceCount();

        return {
          "success": true,
          "message":
              "Offline Mode: ${localType == 'checkin' ? 'Check-In' : 'Check-Out'} vaulted securely.",
          "offline": true,
          "type": localType
        };
      } else {
        // 🟢 ONLINE MODE: Send directly to server
        var result = await submitAttendanceToServer(
          employeeCode: employeeCode,
          latitude: latitude,
          longitude: longitude,
          imagePath: compressedImage.path,
          username: username,
          status: status,
          offlineTimestamp: gpsTimestamp,
        );

        // Sync Local Counter with Server Response
        if (result['success'] == true) {
          await _incrementAttendanceCount();
          result['type'] = localType;
        } else if (result['message'] != null) {
          String msg = result['message'].toString().toLowerCase();

          if (msg.contains("already completed")) {
            await _maxOutAttendanceCount();

            // ✅ THE KILL SWITCH: Shift is over, stop tracking.
            final service = FlutterBackgroundService();
            if (await service.isRunning()) service.invoke("stopService");
          }
          // ✅ NEW: Sync server's absent ban to local memory
          else if (msg.contains("marked absent") || msg.contains("blocked")) {
            final prefs = await SharedPreferences.getInstance();
            String today = DateTime.now().toIso8601String().split('T')[0];
            await prefs.setString('absent_date', today);

            // ✅ THE KILL SWITCH: Shift is invalid, stop tracking.
            final service = FlutterBackgroundService();
            if (await service.isRunning()) service.invoke("stopService");
          }
        }

        return result;
      }
    } catch (e) {
      return {"success": false, "message": "Routing error: $e"};
    }
  }

  // ==========================================
  // 📡 2. DIRECT SERVER SUBMISSION
  // ==========================================
  Future<Map<String, dynamic>> submitAttendanceToServer({
    required String employeeCode,
    required String latitude,
    required String longitude,
    required String imagePath,
    required String username,
    required String status,
    required String offlineTimestamp,
  }) async {
    try {
      final Uri url = Uri.parse(
          'https://softwareengineerz.com/attendance_api/submit_attendance.php');
      var request = http.MultipartRequest('POST', url);

      request.fields['employeeCode'] = employeeCode;
      request.fields['latitude'] = latitude;
      request.fields['longitude'] = longitude;
      request.fields['username'] = username;
      request.fields['status'] = status;
      request.fields['exact_timestamp'] = offlineTimestamp;

      var imageFile = await http.MultipartFile.fromPath(
        'image',
        imagePath,
        filename: basename(imagePath),
      );
      request.files.add(imageFile);

      var response = await request.send();
      final responseData = await response.stream.bytesToString();

      try {
        return json.decode(responseData);
      } catch (e) {
        print("PHP Error output: $responseData");
        return {"success": false, "message": "Server returned invalid data."};
      }
    } catch (e) {
      return {"success": false, "message": "Error connecting to server: $e"};
    }
  }

  // ==========================================
  // 🔄 3. BACKGROUND AUTO-SYNC (With Mutex Lock)
  // ==========================================
  Future<void> syncOfflineData() async {
    // 🛑 THE LOCK: If already syncing, instantly stop!
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      bool isOnline = await hasInternet();
      if (!isOnline) return;

      final unsyncedRecords =
          await LocalDatabase.instance.getUnsyncedAttendance();

      for (var record in unsyncedRecords) {
        File imageFile = File(record['image_path']);

        if (imageFile.existsSync()) {
          try {
            var request = http.MultipartRequest("POST",
                Uri.parse(Config.verifyFaceUrl));
            request.fields["employee_code"] = record['employee_code'];
            request.files.add(
                await http.MultipartFile.fromPath("image", imageFile.path));

            final response =
                await request.send().timeout(const Duration(seconds: 30));
            final responseData = await response.stream.bytesToString();
            final data = json.decode(responseData);

            bool isFaceVerified = (data["verified"] == true &&
                data["employee_id"] == record['employee_code']);

            if (isFaceVerified) {
              final result = await submitAttendanceToServer(
                employeeCode: record['employee_code'],
                latitude: record['latitude'],
                longitude: record['longitude'],
                imagePath: record['image_path'],
                username: record['username'],
                status: record['status'],
                offlineTimestamp: record['exact_timestamp'],
              );

              if (result['success'] == true) {
                await LocalDatabase.instance
                    .deleteOfflineAttendance(record['id']);
                if (imageFile.existsSync()) imageFile.deleteSync();
                _sendLocalNotification("Attendance Synced ☁️✅",
                    "Your offline check-in was securely verified and logged.");
              } else {
                if (result['message'] != null &&
                    !result['message']
                        .toString()
                        .contains("Error connecting to server")) {
                  await LocalDatabase.instance
                      .deleteOfflineAttendance(record['id']);
                  if (imageFile.existsSync()) imageFile.deleteSync();
                  _sendLocalNotification(
                      "Sync Dismissed ℹ️", result['message']);

                  String msg = result['message'].toString().toLowerCase();

                  // ✅ NEW: Sync server's absent ban to local memory during background sync
                  if (msg.contains("marked absent") ||
                      msg.contains("blocked")) {
                    final prefs = await SharedPreferences.getInstance();
                    String today =
                        DateTime.now().toIso8601String().split('T')[0];
                    await prefs.setString('absent_date', today);
                  }

                  // ✅ THE KILL SWITCH: If the vault sync was rejected for terminal reasons, kill the tracker.
                  if (msg.contains("marked absent") ||
                      msg.contains("blocked") ||
                      msg.contains("already completed")) {
                    final service = FlutterBackgroundService();
                    if (await service.isRunning())
                      service.invoke("stopService");
                  }
                }
              }
            } else {
              await LocalDatabase.instance
                  .deleteOfflineAttendance(record['id']);
              if (imageFile.existsSync()) imageFile.deleteSync();
              _sendLocalNotification("Sync Failed ❌",
                  "Offline attendance rejected. Face did not match records.");
            }
          } catch (e) {
            print("Sync delayed. Server unreachable: $e");
          }
        } else {
          await LocalDatabase.instance.deleteOfflineAttendance(record['id']);
        }
      }
    } finally {
      // 🔓 UNLOCK: Always release the lock when finished
      _isSyncing = false;
    }
  }

  // 🔔 Helper: Send Local Notification Banner
  Future<void> _sendLocalNotification(String title, String body) async {
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'sync_alerts',
      'Sync Alerts',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);
    await flutterLocalNotificationsPlugin.show(
        DateTime.now().millisecond, title, body, platformDetails);
  }

// ==========================================
  // 🚀 4. BACKGROUND LOG SYNC (With Mutex Lock)
  // ==========================================
  Future<void> syncBackgroundLogs() async {
    // 🛑 THE LOCK: If already syncing logs, instantly stop!
    if (_isLogSyncing) return;
    _isLogSyncing = true;

    try {
      bool isOnline = await hasInternet();
      if (!isOnline) return;

      final db = await LocalDatabase.instance.database;

      // ✅ THE FIX: Use IN (...) to catch ALL the major violation and checkout events!
      final unsyncedLogs = await db.query(
        'location_logs',
        where:
            "is_synced = 0 AND event_type IN ('AUTO_CHECKOUT_EXITED', 'ABSENT_VIOLATION_GPS_OFF', 'AUTO_CHECKOUT_SHIFT_ENDED', 'ABSENT_VIOLATION_TRACKER_KILLED')",
      );

      final Uri url = Uri.parse(
          'https://softwareengineerz.com/attendance_api/sync_background_logs.php');

      for (var log in unsyncedLogs) {
        try {
          final response = await http.post(url, body: {
            'employeeCode': log['employee_code'].toString(),
            'eventType': log['event_type'].toString(),
            'timestamp': log['timestamp'].toString(),
          });

          final responseData = json.decode(response.body);
          if (responseData['success'] == true) {
            await db.update(
              'location_logs',
              {'is_synced': 1},
              where: 'id = ?',
              whereArgs: [log['id']],
            );
          }
        } catch (e) {
          print("Failed to sync background log: $e");
        }
      }
    } finally {
      // 🔓 UNLOCK: Always release the lock when finished
      _isLogSyncing = false;
    }
  }

  // ==========================================
  // 👤 5. FETCH USERNAME
  // ==========================================
  Future<String?> fetchUsername(String employeeCode) async {
    try {
      final Uri url = Uri.parse(
          'https://softwareengineerz.com/attendance_api/get_username.php');
      final response =
          await http.post(url, body: {'employeeCode': employeeCode});

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          return responseData['username'];
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ==========================================
  // 🔑 6. LOGIN
  // ==========================================
  Future<Map<String, dynamic>> login(
      String employeeCode, String password) async {
    try {
      final Uri url =
          Uri.parse('https://softwareengineerz.com/attendance_api/login.php');
      final response = await http.post(url, body: {
        'employeeCode': employeeCode,
        'password': password,
      });

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {
          "success": false,
          "message": "Server Error: ${response.statusCode}"
        };
      }
    } catch (e) {
      return {"success": false, "message": "An error occurred: $e"};
    }
  }

  // ==========================================
  // 🖼️ 7. COMPRESS IMAGE
  // ==========================================
  Future<File> compressImage(File file) async {
    try {
      final originalImage = img.decodeImage(file.readAsBytesSync());
      if (originalImage == null) throw Exception('Failed to decode image.');

      final compressedBytes = img.encodeJpg(originalImage, quality: 80);
      final tempDir = Directory.systemTemp;
      final compressedImage = File('${tempDir.path}/${basename(file.path)}');

      await compressedImage.writeAsBytes(compressedBytes);
      return compressedImage;
    } catch (e) {
      rethrow;
    }
  }

  // ==========================================
  // 🚨 THE DEAD MAN'S SWITCH (Force-Stop Catcher)
  // ==========================================
  Future<void> enforceTrackerHealth(String employeeCode) async {
    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String? lastDate = prefs.getString('attendance_date');
    int count = prefs.getInt('attendance_count') ?? 0;

    // Condition: They checked IN (count == 1) today, but have NOT checked OUT yet.
    if (lastDate == today && count == 1) {
      final service = FlutterBackgroundService();
      bool isRunning = await service.isRunning();

      // 🚨 THEY KILLED THE TRACKER!
      if (!isRunning) {
        debugPrint("🚨 VIP ALERT: Tracker was Force-Stopped! Executing ban...");

        // 1. Permanently ban them locally for today
        await prefs.setString('absent_date', today);
        await prefs.setInt('attendance_count', 2); // Max out their limit

        // 2. Vault the severe violation to SQLite
        final db = await LocalDatabase.instance.database;
        await db.insert('location_logs', {
          'employee_code': employeeCode,
          'latitude': 0.0,
          'longitude': 0.0,
          'timestamp': DateTime.now().toIso8601String(),
          'event_type': 'ABSENT_VIOLATION_TRACKER_KILLED', // Severe Flag
          'is_synced': 0,
        });

        // 3. Fire local notification so they know they are busted
        final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
            FlutterLocalNotificationsPlugin();
        const AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
          'penalty_alerts',
          'System Alerts',
          importance: Importance.max,
          priority: Priority.high,
        );
        await flutterLocalNotificationsPlugin.show(
            999,
            "Shift Terminated ❌",
            "You were marked absent for force-closing the tracking engine.",
            const NotificationDetails(android: androidDetails));

        // 4. Instantly attempt to upload the ban to MySQL
        await syncBackgroundLogs();
      }
    }
  }
}

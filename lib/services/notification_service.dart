import 'dart:convert';
import 'dart:developer' as developer; // ✅ Added native developer logging
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../config.dart';

class NotificationService {
  /// Initializes Firebase Cloud Messaging permissions
  static Future<void> initialize() async {
    try {
      await FirebaseMessaging.instance.requestPermission();
      developer.log("FCM permission granted.", name: 'NotificationService');
    } catch (e) {
      // ✅ Captures the exact error and highlights it in the terminal
      developer.log(
        "Error requesting FCM permission",
        name: 'NotificationService',
        error: e,
      );
    }
  }

  /// Retrieves a new access token using OAuth2
  static Future<String?> getAccessToken() async {
    try {
      final String clientId = Config.clientId;
      final String clientSecret = Config.clientSecret;
      final String refreshToken = Config.refreshToken;

      final url = Uri.parse('https://oauth2.googleapis.com/token');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': clientId,
          'client_secret': clientSecret,
          'refresh_token': refreshToken,
          'grant_type': 'refresh_token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        developer.log("Access token retrieved successfully.",
            name: 'NotificationService');
        return data['access_token'];
      } else {
        // ✅ Logs the specific HTTP failure codes and body
        developer.log(
          'Failed to fetch access token. Status Code: ${response.statusCode}',
          name: 'NotificationService',
          error: response.body,
        );
        return null;
      }
    } catch (e) {
      developer.log(
        'Exception during access token request',
        name: 'NotificationService',
        error: e,
      );
      return null;
    }
  }

  /// Retrieves the FCM token of a user from Firebase Realtime Database
  static Future<String?> getUserFcmToken(String userId) async {
    try {
      final DatabaseReference userRef =
          FirebaseDatabase.instance.ref().child('users/$userId/fcmToken');
      final DataSnapshot snapshot = await userRef.get();

      if (snapshot.exists && snapshot.value != null) {
        developer.log("FCM token retrieved for user $userId.",
            name: 'NotificationService');
        return snapshot.value as String;
      } else {
        // ✅ Warning log if the user doesn't have a token saved
        developer.log("FCM token for user $userId not found in database.",
            name: 'NotificationService');
        return null;
      }
    } catch (e) {
      developer.log(
        'Database error while fetching FCM token for user $userId',
        name: 'NotificationService',
        error: e,
      );
      return null;
    }
  }

  /// Sends a notification between sender and receiver using Firebase Cloud Messaging
  static Future<void> sendNotification(String senderId, String senderName,
      String receiverId, String receiverName, String title, String body,
      {bool isRequired = false}) async {
    try {
      final accessToken = await getAccessToken();

      if (accessToken == null) {
        developer.log("Aborting notification send: Access token is null.",
            name: 'NotificationService');
        return;
      }

      final receiverFcmToken = await getUserFcmToken(receiverId);

      if (receiverFcmToken == null) {
        developer.log(
            "Aborting notification send: Receiver's FCM token is missing.",
            name: 'NotificationService');
        return;
      }

      final url = Uri.parse(
          'https://fcm.googleapis.com/v1/projects/attendancebgnu/messages:send');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'message': {
            'token': receiverFcmToken,
            'notification': {
              'title': title,
              'body': body,
            },
            'data': {
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              'sender_id': senderId,
              'sender_name': senderName,
              'receiver_id': receiverId,
              'receiver_name': receiverName,
            },
          },
        }),
      );

      if (response.statusCode == 200) {
        developer.log(
            'Notification successfully delivered from $senderId to $receiverId',
            name: 'NotificationService');
      } else {
        // ✅ Logs the exact rejection reason from Google's FCM servers
        developer.log(
          'FCM Server rejected the notification. Status Code: ${response.statusCode}',
          name: 'NotificationService',
          error: response.body,
        );
      }
    } catch (e) {
      developer.log(
        'Critical exception while sending notification',
        name: 'NotificationService',
        error: e,
      );
    }
  }
}

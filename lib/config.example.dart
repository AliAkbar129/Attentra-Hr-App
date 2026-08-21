/// Example Configuration Template
/// Duplicate this file as config.dart and fill in your private credentials.
class Config {
  // Google OAuth Credentials
  static const String clientId = 'YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com';
  static const String clientSecret = 'YOUR_GOOGLE_CLIENT_SECRET';
  static const String refreshToken = 'YOUR_GOOGLE_REFRESH_TOKEN';

  // Base URL for the AI Face Verification / Registration Server
  // - Android Emulator: 'http://10.0.2.2:5000'
  // - Physical Device on local Wi-Fi: 'http://<YOUR_LOCAL_IP>:5000'
  // - Production / Remote Server: 'https://api.yourdomain.com'
  static const String aiServerBaseUrl = 'https://api.softwareengineerz.com';

  static String get registerFaceUrl => '/register_face';
  static String get verifyFaceUrl => '/verify_face';
}

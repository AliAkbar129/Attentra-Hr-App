import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:image/image.dart' as img;

class SyncService {
  // Method to submit attendance directly to the server
  Future<Map<String, dynamic>> submitAttendance({
    required String employeeCode,
    required String latitude,
    required String longitude,
    required File image,
    required String username,
    required String status,
  }) async {
    try {
      // Compress image before upload
      final compressedImage = await compressImage(image);

      final Uri url = Uri.parse(
          'https://softwareengineerz.com/attendance_api/submit_attendance.php');

      var request = http.MultipartRequest('POST', url);

      // Send fields
      request.fields['employeeCode'] = employeeCode;
      request.fields['latitude'] = latitude;
      request.fields['longitude'] = longitude;
      request.fields['username'] = username;
      request.fields['status'] = status;

      // Send image
      var imageFile = await http.MultipartFile.fromPath(
        'image',
        compressedImage.path,
        filename: basename(compressedImage.path),
      );

      request.files.add(imageFile);

      // Send request
      var response = await request.send();

      // Convert response to string
      final responseData = await response.stream.bytesToString();

      // Convert to JSON
      final jsonResponse = json.decode(responseData);

      // Return response to UI
      return jsonResponse;
    } catch (e) {
      return {"success": false, "message": "Error during submission: $e"};
    }
  }

  // Method to fetch the username based on employee code
  Future<String?> fetchUsername(String employeeCode) async {
    try {
      final Uri url = Uri.parse(
          'https://softwareengineerz.com/attendance_api/get_username.php');
      final response =
          await http.post(url, body: {'employeeCode': employeeCode});

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          return responseData['username']; // Return the username if found
        } else {
          return null; // If employee code doesn't exist, return null
        }
      } else {
        print('Failed to fetch username. Status code: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error during fetching username: $e');
      return null;
    }
  }

  // Login method
  Future<Map<String, dynamic>> login(
      String employeeCode, String password) async {
    try {
      final Uri url =
          Uri.parse('https://softwareengineerz.com/attendance_api/login.php');
      final response = await http.post(
        url,
        body: {
          'employeeCode': employeeCode,
          'password': password,
        },
      );

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {
          "success": false,
          "message":
              "Failed to connect to the server. Status Code: ${response.statusCode}"
        };
      }
    } catch (e) {
      print("Exception occurred during login: $e");
      return {"success": false, "message": "An error occurred: $e"};
    }
  }

  // Method to compress the image
  Future<File> compressImage(File file) async {
    try {
      // Read the image file as bytes
      final originalImage = img.decodeImage(file.readAsBytesSync());

      if (originalImage == null) {
        throw Exception('Failed to decode image.');
      }

      // Compress the image (80% quality)
      final compressedBytes = img.encodeJpg(originalImage, quality: 80);

      // Get a temporary directory for saving the compressed image
      final tempDir = Directory.systemTemp;
      final compressedImage = File('${tempDir.path}/${basename(file.path)}');

      // Write the compressed image to a new file
      await compressedImage.writeAsBytes(compressedBytes);

      return compressedImage; // Return the compressed image file
    } catch (e) {
      // Handle errors (for example, invalid image format)
      print("Error during image compression: $e");
      rethrow; // Rethrow to handle it in the calling method
    }
  }
}

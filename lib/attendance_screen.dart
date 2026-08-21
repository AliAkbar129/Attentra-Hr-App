import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_application_1/blink_face_verification.dart';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'background_tracker.dart'; // ✅ Phase 2 Engine Import
import 'sync_service.dart';
import 'config.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AttendanceScreen extends StatefulWidget {
  final String employeeCode;

  const AttendanceScreen({super.key, required this.employeeCode});

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String _secureGpsTime = ""; // ✅ Holds the un-hackable time
  String _latitude = "Latitude not set";
  String _longitude = "Longitude not set";
  String _imagePath = "";
  String _username = "Loading...";
  bool _isLoading = false;
  bool _locationUploaded = false;
  int _currentStep = 0;
  bool _faceVerified = false;
  bool _isVerifying = false;
  bool _faceFailed = false;

  GoogleMapController? _mapController;
  bool _hasLocationPermission = false;

  Set<Marker> _markers = {
    const Marker(
      markerId: MarkerId("office"),
      position: LatLng(31.451178, 73.693510),
      infoWindow: InfoWindow(title: "Office Location"),
    ),
  };

  // 💎 Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color successColor = const Color(0xFF10B981); // Emerald
  final Color bgColor = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  @override
  void initState() {
    super.initState();
    fetchUsername();
    _checkExistingPermissions();
  }

  // ================= API & LOGIC =================

  Future<void> _checkExistingPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      setState(() {
        _hasLocationPermission = true;
      });
    }
  }

  Future<void> fetchUsername() async {
    try {
      final response = await http.post(
        Uri.parse(
            'https://softwareengineerz.com/attendance_api/get_username.php'),
        body: {'employeeCode': widget.employeeCode},
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          setState(() => _username = responseData['username']);
        } else {
          setState(() => _username = "Employee");
        }
      }
    } catch (e) {
      setState(() => _username = "Employee");
    }
  }

  Future<void> _checkLocationInsideFence() async {
    setState(() => _isLoading = true);
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      setState(() => _isLoading = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        setState(() => _isLoading = false);
        _showSnackBar("Location permission is required for attendance.",
            isError: true);
        return;
      }
    }

    setState(() => _hasLocationPermission = true);

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    // ✅ Grab the secure GPS timestamp and format it for your database
    _secureGpsTime = position.timestamp.toIso8601String();

    double officeLat = 31.451178;
    double officeLng = 73.693510;
    double radius = 50;

    double distance = Geolocator.distanceBetween(
      officeLat,
      officeLng,
      position.latitude,
      position.longitude,
    );

    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        17.0,
      ),
    );

    setState(() {
      _latitude = position.latitude.toString();
      _longitude = position.longitude.toString();
      _isLoading = false;

      _markers.add(
        Marker(
          markerId: const MarkerId("user"),
          position: LatLng(position.latitude, position.longitude),
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: "You are here"),
        ),
      );
    });

    if (distance <= radius) {
      setState(() {
        _locationUploaded = true;
        _currentStep = 1; // Auto-advance
      });
      _showSnackBar("Location verified successfully.", isError: false);
    } else {
      setState(() => _locationUploaded = false);
      _showSnackBar("Verification Failed: Outside allowed area.",
          isError: true);
    }
  }

  // ✅ FIXED: Completely stripped the try/catch. This now correctly throws an error if offline!
  Future<bool> verifyFace(File imageFile) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse(Config.verifyFaceUrl),
    );

    request.fields["employee_code"] = widget.employeeCode;
    request.files
        .add(await http.MultipartFile.fromPath("image", imageFile.path));

    final response = await request.send().timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception("Server Error ${response.statusCode}");
    }

    final responseData = await response.stream.bytesToString();
    final data = json.decode(responseData);

    return (data["verified"] == true &&
        data["employee_id"] == widget.employeeCode);
  }

// ✅ UPGRADED: Strict Online Boundaries (No vaulting if Wi-Fi is on)
  Future<void> _captureImage() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlinkFaceVerification(
          onCapture: (File imageFile) async {
            setState(() {
              _isVerifying = true;
              _faceFailed = false;
            });

            final compressedImage =
                await SyncService().compressImage(imageFile);

            try {
              // 📡 1. STRICT INTERNET CHECK (Using standard Connectivity)
              final connectivityResult =
                  await Connectivity().checkConnectivity();

              bool isOffline = (connectivityResult is List)
                  ? connectivityResult.contains(ConnectivityResult.none)
                  : connectivityResult == ConnectivityResult.none;

              if (isOffline) {
                // 🔴 OFFLINE: Hardware internet is OFF. Vault it.
                _showSnackBar(
                    "Offline Mode: Face vaulted securely for later sync.",
                    isError: false);
                _proceedToFinalStep(compressedImage.path);
                return;
              }

              // 🟢 ONLINE: Attempt Live Verification
              bool verified = await verifyFace(compressedImage);

              if (!verified) {
                // Server responded, and it's a fake/mismatched face
                setState(() {
                  _imagePath = compressedImage.path;
                  _faceVerified = false;
                  _isVerifying = false;
                  _faceFailed = true;
                });
                _showSnackBar("Face does not match registered employee.",
                    isError: true);
                return;
              }

              // Server responded, and it's a match!
              _showSnackBar("Biometrics verified successfully.",
                  isError: false);
              _proceedToFinalStep(compressedImage.path);
            } catch (e) {
              // ⚠️ ONLINE BUT SERVER FAILED/TIMEOUT:
              // ✅ FIXED: Do NOT vault it. Stop them right here and show an error.
              debugPrint("Face API Error: $e");
              setState(() {
                _imagePath = compressedImage.path;
                _faceVerified = false;
                _isVerifying = false;
                _faceFailed = true; // Triggers the "Match Failed / Retake" UI
              });
              _showSnackBar(
                  "Connection timeout or server error. Please try again.",
                  isError: true);
            }
          },
        ),
      ),
    );
  }

  // ✅ HELPER: Unlocks the UI and advances to the Submit button
  void _proceedToFinalStep(String path) {
    setState(() {
      _imagePath = path;
      _faceVerified = true; // THIS unlocks the "Confirm Check-In" button!
      _isVerifying = false;
      _faceFailed = false;
      _currentStep = 2; // Auto-advance to final step
    });
  }

  // ✅ UPGRADED: Relies on Smart Router and starts the Background Engine
  Future<void> _submitAttendance() async {
    setState(() => _isLoading = true);

    try {
      // The SyncService routes to SQLite if offline, or PHP if online
      final result = await SyncService().handleAttendanceSubmission(
        employeeCode: widget.employeeCode,
        latitude: _latitude,
        longitude: _longitude,
        image: File(_imagePath),
        username: _username,
        status: 'present',
        gpsTimestamp: _secureGpsTime,
      );

      _showSnackBar(result["message"], isError: !result["success"]);

      if (result["success"]) {
        // ===============================================
        // ✅ PHASE 2 ENGINE: START FOREGROUND TRACKER
        // ===============================================
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('current_employee_code', widget.employeeCode);
        await prefs.setString('current_employee_name', _username);

        final service = FlutterBackgroundService();
        bool isRunning = await service.isRunning();

        // Check the PHP response to see if they checked IN or OUT
        String type = result['type'] ?? 'checkin';

        if (type == 'checkin' && !isRunning) {
          // If they are checking IN, start the unkillable engine
          await BackgroundTracker.initializeService();
          service.startService();
        } else if (type == 'checkout' && isRunning) {
          // If they are checking OUT, kill the engine to save battery
          service.invoke("stopService");
        }
        // ===============================================

        setState(() {
          _currentStep = 0;
          _latitude = "Latitude not set";
          _longitude = "Longitude not set";
          _imagePath = "";
          _locationUploaded = false;
          _faceVerified = false;
          _faceFailed = false;
        });

        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      }
    } catch (e) {
      _showSnackBar('Submission failed: ${e.toString()}', isError: true);
    }

    setState(() => _isLoading = false);
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFEF4444) : successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  // ================= ULTRA-PREMIUM UI BUILDERS =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // 🌌 Deep Navy Header Background
          Container(
            height: 220,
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
                        "Daily Check-In",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(flex: 2), // Balances the back button
                    ],
                  ),
                ),

                // 👤 User Info Area
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withOpacity(0.3), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white.withOpacity(0.1),
                          child: const Icon(Icons.person_rounded,
                              color: Colors.white, size: 32),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Ready for work?",
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.7),
                                fontWeight: FontWeight.w500),
                          ),
                          Text(
                            _username,
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📜 The Stepper Area
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    child: Column(
                      children: [
                        _buildCustomStep(
                          stepIndex: 0,
                          title: "Verify Location",
                          isCompleted: _locationUploaded,
                          isActive: _currentStep == 0,
                          child: _buildLocationContent(),
                        ),
                        const SizedBox(height: 16),
                        _buildCustomStep(
                          stepIndex: 1,
                          title: "Biometric Scan",
                          isCompleted: _faceVerified,
                          isActive: _currentStep == 1,
                          child: _buildFaceContent(),
                        ),
                        const SizedBox(height: 16),
                        _buildCustomStep(
                          stepIndex: 2,
                          title: "Finalize",
                          isCompleted:
                              false, // Never visually "completed" until pushed away
                          isActive: _currentStep == 2,
                          child: _buildSubmitContent(),
                        ),
                        const SizedBox(height: 40),
                      ],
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

  // 🎨 Custom Smooth Stepper Widget
  Widget _buildCustomStep({
    required int stepIndex,
    required String title,
    required bool isActive,
    required bool isCompleted,
    required Widget child,
  }) {
    bool isLocked = !isActive && !isCompleted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isActive ? primaryBlue.withOpacity(0.3) : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? primaryBlue.withOpacity(0.1)
                : Colors.blueGrey.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Step Header
            InkWell(
              onTap: isCompleted || isActive
                  ? () => setState(() => _currentStep = stepIndex)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    // Status Icon / Number
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 36,
                      width: 36,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? successColor
                            : (isActive ? primaryBlue : Colors.grey.shade100),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: isCompleted
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 20)
                            : Text(
                                "${stepIndex + 1}",
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.white
                                      : Colors.grey.shade400,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: isActive || isCompleted
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isLocked ? Colors.grey.shade400 : textMain,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (isLocked)
                      Icon(Icons.lock_outline_rounded,
                          color: Colors.grey.shade300, size: 20),
                  ],
                ),
              ),
            ),
            // Step Content (Smooth Expansion)
            AnimatedSize(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: double.infinity,
                child: isActive
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: child,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🗺️ Step 1: Location View
  Widget _buildLocationContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: GoogleMap(
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
              },
              initialCameraPosition: const CameraPosition(
                target: LatLng(31.451178, 73.693510),
                zoom: 17.0,
              ),
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<OneSequenceGestureRecognizer>(
                    () => EagerGestureRecognizer()),
              },
              zoomControlsEnabled: true,
              zoomGesturesEnabled: true,
              scrollGesturesEnabled: true,
              myLocationEnabled: _hasLocationPermission,
              myLocationButtonEnabled: _hasLocationPermission,
              mapToolbarEnabled: false,
              markers: _markers,
              circles: {
                Circle(
                  circleId: const CircleId("geofence"),
                  center: const LatLng(31.451178, 73.693510),
                  radius: 50,
                  fillColor: primaryBlue.withOpacity(0.1),
                  strokeColor: primaryBlue,
                  strokeWidth: 2,
                ),
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor:
                _locationUploaded ? Colors.grey.shade100 : primaryDark,
            foregroundColor: _locationUploaded ? textMain : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          onPressed: _isLoading ? null : _checkLocationInsideFence,
          icon: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : Icon(
                  _locationUploaded
                      ? Icons.refresh_rounded
                      : Icons.my_location_rounded,
                  size: 20),
          label: Text(
            _isLoading
                ? "Scanning GPS..."
                : (_locationUploaded
                    ? "Update Location"
                    : "Verify My Location"),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // 🧑 Step 2: Face View
  Widget _buildFaceContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isVerifying)
          Container(
            height: 160,
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: primaryBlue),
                const SizedBox(height: 16),
                Text("Analyzing biometrics...",
                    style: TextStyle(
                        color: textMuted, fontWeight: FontWeight.w500)),
              ],
            ),
          )
        else if (_imagePath.isNotEmpty || _faceFailed)
          Column(
            children: [
              if (_imagePath.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _faceVerified ? successColor : Colors.redAccent,
                        width: 3),
                  ),
                  child: ClipOval(
                    child: Image.file(File(_imagePath),
                        height: 130, width: 130, fit: BoxFit.cover),
                  ),
                )
              else
                Icon(Icons.face_retouching_off_rounded,
                    color: Colors.redAccent.shade200, size: 80),
              const SizedBox(height: 16),
              Text(
                _faceVerified
                    ? "Biometric Secured"
                    : "Match Failed. Try Again.",
                style: TextStyle(
                  color: _faceVerified ? successColor : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: textMain,
                  side: BorderSide(color: Colors.grey.shade300),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _captureImage,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text("Retake Photo",
                    style: TextStyle(fontWeight: FontWeight.w600)),
              )
            ],
          )
        else
          GestureDetector(
            onTap: _captureImage,
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: primaryBlue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: primaryBlue.withOpacity(0.3),
                    style: BorderStyle.solid,
                    width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: primaryBlue.withOpacity(0.1),
                              blurRadius: 10)
                        ]),
                    child: Icon(Icons.camera_alt_rounded,
                        size: 32, color: primaryBlue),
                  ),
                  const SizedBox(height: 16),
                  Text("Tap to scan face",
                      style: TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 15)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ✅ Step 3: Submit View
  Widget _buildSubmitContent() {
    bool canSubmit = _locationUploaded && _faceVerified;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: textMuted, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "By submitting, you verify that you are on-site. If offline, data will sync automatically.",
                  style: TextStyle(fontSize: 13, color: textMuted, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: successColor,
            disabledBackgroundColor: Colors.grey.shade300,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: canSubmit ? 4 : 0,
            shadowColor: successColor.withOpacity(0.4),
          ),
          onPressed: canSubmit && !_isLoading ? _submitAttendance : null,
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text(
                  "Confirm Check-In",
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5),
                ),
        ),
      ],
    );
  }
}

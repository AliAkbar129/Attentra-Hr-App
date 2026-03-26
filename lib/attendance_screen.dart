import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/blink_face_verification.dart';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'sync_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AttendanceScreen extends StatefulWidget {
  final String employeeCode;

  const AttendanceScreen({super.key, required this.employeeCode});

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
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

  // ✅ Added Map Controller and Permission State
  GoogleMapController? _mapController;
  bool _hasLocationPermission = false;

  // ✅ Dynamic Markers Set
  Set<Marker> _markers = {
    const Marker(
      markerId: MarkerId("office"),
      position: LatLng(31.3202, 73.5128),
      infoWindow: InfoWindow(title: "Office Location"),
    ),
  };

  // Brand Colors
  final Color primaryColor = const Color(0xFF0D47A1);
  final Color successColor = const Color(0xFF10B981);
  final Color bgColor = const Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    fetchUsername();
    _checkExistingPermissions(); // ✅ Check permissions on load
  }

  // ================= API & LOGIC =================

  // ✅ Safely checks if permission was already granted in a previous session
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
          setState(() {
            _username = responseData['username'];
          });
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
            isSuccess: false);
        return;
      }
    }

    // ✅ Enable the native blue dot now that we have permission
    setState(() {
      _hasLocationPermission = true;
    });

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    double officeLat = 31.36517;
    double officeLng = 73.64815;
    double radius = 21000;

    double distance = Geolocator.distanceBetween(
      officeLat,
      officeLng,
      position.latitude,
      position.longitude,
    );

    // ✅ Animate the camera to fly over to the user's actual location!
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        15.0, // Zoom level
      ),
    );

    setState(() {
      _latitude = position.latitude.toString();
      _longitude = position.longitude.toString();
      _isLoading = false;

      // ✅ Add a blue marker for the employee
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
      _showSnackBar("Location verified. You are within the office perimeter.",
          isSuccess: true);
    } else {
      setState(() => _locationUploaded = false);
      _showSnackBar("Verification Failed: You are outside the allowed area.",
          isSuccess: false);
    }
  }

  Future<bool> verifyFace(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("https://api.softwareengineerz.com/verify_face"),
      );

      request.fields["employee_code"] = widget.employeeCode;
      request.files
          .add(await http.MultipartFile.fromPath("image", imageFile.path));

      final response = await request.send().timeout(
            const Duration(seconds: 120),
            onTimeout: () => throw Exception("Verification timeout"),
          );

      final responseData = await response.stream.bytesToString();
      final data = json.decode(responseData);

      return (data["verified"] == true &&
          data["employee_id"] == widget.employeeCode);
    } catch (e) {
      _showSnackBar("Server timeout. Please try again.", isSuccess: false);
      return false;
    }
  }

  Future<void> _captureImage() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlinkFaceVerification(
          onCapture: (File imageFile) async {
            setState(() {
              _isVerifying = true;
              _faceFailed = false; // reset failure state
            });

            final compressedImage =
                await SyncService().compressImage(imageFile);
            bool verified = await verifyFace(compressedImage);

            if (!verified) {
              setState(() {
                _imagePath = compressedImage.path; // keep last attempt
                _faceVerified = false;
                _isVerifying = false;
                _faceFailed = true; // mark as failed
              });
              _showSnackBar("Face does not match registered employee.",
                  isSuccess: false);
              return;
            }

            setState(() {
              _imagePath = compressedImage.path;
              _faceVerified = true;
              _isVerifying = false;
              _faceFailed = false;
              _currentStep = 2; // Auto-advance
            });
            _showSnackBar("Face verified successfully.", isSuccess: true);
          },
        ),
      ),
    );
  }

  Future<void> _submitAttendance() async {
    setState(() => _isLoading = true);

    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult != ConnectivityResult.none) {
      try {
        final result = await SyncService().submitAttendance(
          employeeCode: widget.employeeCode,
          latitude: _latitude,
          longitude: _longitude,
          image: File(_imagePath),
          username: _username,
          status: 'present',
        );

        _showSnackBar(result["message"], isSuccess: true);

        // Reset after success
        setState(() {
          _currentStep = 0;
          _latitude = "Latitude not set";
          _longitude = "Longitude not set";
          _imagePath = "";
          _locationUploaded = false;
          _faceVerified = false;
          _faceFailed = false;
        });
      } catch (e) {
        _showSnackBar('Submission failed: ${e.toString()}', isSuccess: false);
      }
    } else {
      _showSnackBar('No internet connection!', isSuccess: false);
    }

    setState(() => _isLoading = false);
  }

  void _showSnackBar(String message, {required bool isSuccess}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor: isSuccess ? successColor : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ================= UI BUILDERS =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Mark Attendance",
          style: TextStyle(
              color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header section
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: primaryColor.withOpacity(0.1),
                    child: Icon(Icons.person_outline,
                        color: primaryColor, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Good Morning,",
                        style: TextStyle(
                            fontSize: 14, color: Colors.grey.shade600),
                      ),
                      Text(
                        _username,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),

              Text(
                "Verification Steps",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800),
              ),
              const SizedBox(height: 16),

              // Steps
              _buildStepCard(
                stepNumber: 1,
                title: "Location Check",
                isActive: _currentStep == 0,
                isCompleted: _locationUploaded,
                child: _buildLocationContent(),
              ),
              const SizedBox(height: 16),

              _buildStepCard(
                stepNumber: 2,
                title: "Face Verification",
                isActive: _currentStep == 1,
                isCompleted: _faceVerified,
                child: _buildFaceContent(),
              ),
              const SizedBox(height: 16),

              _buildStepCard(
                stepNumber: 3,
                title: "Confirm & Submit",
                isActive: _currentStep == 2,
                isCompleted: false,
                child: _buildSubmitContent(),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepCard({
    required int stepNumber,
    required String title,
    required bool isActive,
    required bool isCompleted,
    required Widget child,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? primaryColor.withOpacity(0.5) : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isActive || isCompleted,
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCompleted
                  ? successColor
                  : (isActive ? primaryColor : Colors.grey.shade200),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : Text(
                      "$stepNumber",
                      style: TextStyle(
                        color: isActive ? Colors.white : Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
              color: isActive || isCompleted
                  ? Colors.black87
                  : Colors.grey.shade400,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: child,
            )
          ],
        ),
      ),
    );
  }

  // Step 1: Location
  Widget _buildLocationContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            // ✅ Increased height so the user has more room to interact with the map
            height: 250,
            child: GoogleMap(
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
              },
              initialCameraPosition: const CameraPosition(
                target: LatLng(31.36517, 73.64815), // Starts centered on office
                zoom: 12.0, // Zoomed out a bit to show a wider area initially
              ),
              // ✅ Re-enabled all interaction controls
              zoomControlsEnabled: true,
              zoomGesturesEnabled: true,
              scrollGesturesEnabled: true,
              // ✅ Enabled native current location features
              myLocationEnabled: _hasLocationPermission,
              myLocationButtonEnabled: _hasLocationPermission,
              mapToolbarEnabled: false,
              markers: _markers, // ✅ Uses dynamic markers now
              circles: {
                Circle(
                  circleId: const CircleId("geofence"),
                  center: const LatLng(31.36517, 73.64815),
                  radius: 21000,
                  fillColor: primaryColor.withOpacity(0.15),
                  strokeColor: primaryColor,
                  strokeWidth: 2,
                ),
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_locationUploaded)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: _isLoading && _currentStep == 0
                ? null
                : _checkLocationInsideFence,
            icon: _isLoading && _currentStep == 0
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.my_location, size: 20),
            label: Text(_isLoading && _currentStep == 0
                ? "Verifying..."
                : "Verify My Location"),
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: successColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: successColor.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: successColor, size: 20),
                const SizedBox(width: 8),
                Text("Location Verified",
                    style: TextStyle(
                        color: successColor, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
      ],
    );
  }

  // Step 2: Face
  Widget _buildFaceContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isVerifying)
          Container(
            height: 120,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: primaryColor),
                const SizedBox(height: 16),
                Text("Analyzing biometrics...",
                    style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          )
        else if (_imagePath.isNotEmpty || _faceFailed)
          Column(
            children: [
              if (_imagePath.isNotEmpty)
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _faceVerified ? successColor : Colors.red,
                        width: 3),
                  ),
                  child: ClipOval(
                    child: Image.file(File(_imagePath),
                        height: 120, width: 120, fit: BoxFit.cover),
                  ),
                )
              else
                Icon(Icons.face, color: Colors.grey.shade400, size: 60),
              const SizedBox(height: 12),
              Text(
                _faceVerified
                    ? "Face Verified"
                    : "Face not matched. Please try again.",
                style: TextStyle(
                  color: _faceVerified ? successColor : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _captureImage,
                icon: const Icon(Icons.refresh),
                label: const Text("Retry Capture"),
              )
            ],
          )
        else
          GestureDetector(
            onTap: _currentStep == 1 ? _captureImage : null,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: _currentStep == 1 ? Colors.white : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _currentStep == 1
                      ? primaryColor.withOpacity(0.5)
                      : Colors.grey.shade200,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.face_retouching_natural,
                    size: 40,
                    color:
                        _currentStep == 1 ? primaryColor : Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Tap to capture face",
                    style: TextStyle(
                      color: _currentStep == 1
                          ? primaryColor
                          : Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // Step 3: Submit
  Widget _buildSubmitContent() {
    bool canSubmit = _locationUploaded && _faceVerified;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "By submitting, you confirm that your identity and location are accurate for today's attendance log.",
          style:
              TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: canSubmit ? 4 : 0,
            shadowColor: primaryColor.withOpacity(0.4),
          ),
          onPressed: canSubmit && !_isLoading ? _submitAttendance : null,
          child: _isLoading && _currentStep == 2
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : const Text(
                  "Submit Attendance",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5),
                ),
        ),
      ],
    );
  }
}

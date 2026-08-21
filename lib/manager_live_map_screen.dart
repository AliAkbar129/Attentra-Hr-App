import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class ManagerLiveMapScreen extends StatefulWidget {
  const ManagerLiveMapScreen({super.key});

  @override
  State<ManagerLiveMapScreen> createState() => _ManagerLiveMapScreenState();
}

class _ManagerLiveMapScreenState extends State<ManagerLiveMapScreen> {
  GoogleMapController? _mapController;
  final DatabaseReference _dbRef =
      FirebaseDatabase.instance.ref("live_tracking");

  Map<String, Marker> _markers = {};
  List<Map<String, dynamic>> _activeEmployees = [];

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540);
  final Color primaryBlue = const Color(0xFF0F62FE);
  final Color insideColor = const Color(0xFF10B981); // Emerald
  final Color outsideColor = const Color(0xFFF43F5E); // Rose Red
  final Color textMain = const Color(0xFF0F172A);

  // 🏢 Office Location
  final LatLng officeLocation = const LatLng(31.451178, 73.693510);

  // 🗺️ Minimalist Enterprise Map Style
  final String _mapStyle = '''
  [
    {
      "featureType": "poi",
      "elementType": "labels",
      "stylers": [
        { "visibility": "off" }
      ]
    },
    {
      "featureType": "transit",
      "elementType": "labels.icon",
      "stylers": [
        { "visibility": "off" }
      ]
    }
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _startFirebaseListener();
  }

  // ==========================================
  // 🎨 THE MAGIC: DYNAMIC CUSTOM MARKERS
  // ==========================================
  Future<BitmapDescriptor> _createCustomMarker(
      String name, Color bgColor) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 160.0;

    // 1. Draw Shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(
        const Offset(size / 2, size / 2.5), size / 3.5, shadowPaint);

    // 2. Draw Outer White Ring
    final Paint borderPaint = Paint()..color = Colors.white;
    canvas.drawCircle(
        const Offset(size / 2, size / 2.5), size / 3.2, borderPaint);

    // 3. Draw Colored Inner Circle
    final Paint paint = Paint()..color = bgColor;
    canvas.drawCircle(const Offset(size / 2, size / 2.5), size / 3.6, paint);

    // 4. Draw Initials
    String initials =
        name.isNotEmpty ? name.substring(0, 1).toUpperCase() : "?";
    TextPainter textPainter = TextPainter(textDirection: ui.TextDirection.ltr);
    textPainter.text = TextSpan(
      text: initials,
      style: const TextStyle(
          fontSize: 42.0, fontWeight: FontWeight.w900, color: Colors.white),
    );
    textPainter.layout();
    textPainter.paint(
        canvas,
        Offset(size / 2 - textPainter.width / 2,
            size / 2.5 - textPainter.height / 2));

    // 5. Draw Name Label Background
    String firstName = name.split(" ").first;
    final Rect labelRect = Rect.fromLTWH(0, size - 45, size, 45);
    final RRect rRect =
        RRect.fromRectAndRadius(labelRect, const Radius.circular(14));
    canvas.drawRRect(rRect, Paint()..color = Colors.white);

    // 6. Draw Name Label Text
    TextPainter labelPainter = TextPainter(
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
    );
    labelPainter.text = TextSpan(
      text: firstName,
      style: const TextStyle(
          fontSize: 22.0, fontWeight: FontWeight.w800, color: Colors.black87),
    );
    labelPainter.layout(maxWidth: size - 10);
    labelPainter.paint(
        canvas,
        Offset(size / 2 - labelPainter.width / 2,
            size - 45 + (45 - labelPainter.height) / 2));

    // Convert to Bitmap
    final ui.Image img = await pictureRecorder
        .endRecording()
        .toImage(size.toInt(), size.toInt());
    final ByteData? data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  // ==========================================
  // 📡 FIREBASE LISTENER
  // ==========================================
  void _startFirebaseListener() {
    _dbRef.onValue.listen((DatabaseEvent event) async {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);

        Map<String, Marker> newMarkers = {};
        List<Map<String, dynamic>> activeList = [];

        for (var entry in data.entries) {
          String employeeCode = entry.key;
          var empData = entry.value;

          double lat = (empData['latitude'] ?? 0).toDouble();
          double lng = (empData['longitude'] ?? 0).toDouble();
          String username = empData['username'] ?? "Employee";
          String status = empData['status'] ?? "Unknown";
          String lastUpdate = empData['last_update'] ?? "";

          bool isActive = false;
          if (lastUpdate.isNotEmpty) {
            DateTime lastTime = DateTime.parse(lastUpdate);
            // Must have pinged in the last 5 minutes
            if (DateTime.now().difference(lastTime).inMinutes < 5 && lat != 0) {
              isActive = true;
            }
          }

          if (isActive) {
            Color markerColor =
                status.contains("Inside") ? insideColor : outsideColor;

            BitmapDescriptor customIcon =
                await _createCustomMarker(username, markerColor);

            newMarkers[employeeCode] = Marker(
              markerId: MarkerId(employeeCode),
              position: LatLng(lat, lng),
              icon: customIcon,
              zIndex: status.contains("Outside") ? 2.0 : 1.0,
            );

            activeList.add({
              "code": employeeCode,
              "name": username,
              "status": status,
              "lat": lat,
              "lng": lng,
              "time": DateFormat('h:mm a').format(
                  DateTime.parse(lastUpdate)), // ✅ Passes time correctly
              "color": markerColor,
            });
          }
        }

        if (mounted) {
          setState(() {
            _markers = newMarkers;
            _activeEmployees = activeList;
          });
        }
      }
    });
  }

  void _recenterFleet() {
    if (_markers.isEmpty || _mapController == null) {
      _mapController
          ?.animateCamera(CameraUpdate.newLatLngZoom(officeLocation, 16.0));
      return;
    }

    double minLat = _markers.values.first.position.latitude;
    double maxLat = _markers.values.first.position.latitude;
    double minLng = _markers.values.first.position.longitude;
    double maxLng = _markers.values.first.position.longitude;

    for (final marker in _markers.values) {
      if (marker.position.latitude < minLat) minLat = marker.position.latitude;
      if (marker.position.latitude > maxLat) maxLat = marker.position.latitude;
      if (marker.position.longitude < minLng)
        minLng = marker.position.longitude;
      if (marker.position.longitude > maxLng)
        maxLng = marker.position.longitude;
    }

    if (officeLocation.latitude < minLat) minLat = officeLocation.latitude;
    if (officeLocation.latitude > maxLat) maxLat = officeLocation.latitude;
    if (officeLocation.longitude < minLng) minLng = officeLocation.longitude;
    if (officeLocation.longitude > maxLng) maxLng = officeLocation.longitude;

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        80.0,
      ),
    );
  }

  void _flyToEmployee(double lat, double lng) {
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: LatLng(lat, lng), zoom: 19.0, tilt: 50.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 🗺️ THE MAP
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: officeLocation,
              zoom: 16.0,
            ),
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
              _mapController?.setMapStyle(_mapStyle);
            },
            markers: Set<Marker>.of(_markers.values),
            circles: {
              Circle(
                circleId: const CircleId("office_geofence"),
                center: officeLocation,
                radius: 100,
                fillColor: primaryBlue.withOpacity(0.1),
                strokeColor: primaryBlue,
                strokeWidth: 2,
              )
            },
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
          ),

          // 🌟 Top Glassmorphism App Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            right: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.4)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: primaryDark,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 18),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          "Live Fleet",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                  color: Colors.green, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "${_activeEmployees.length}",
                              style: TextStyle(
                                  color: primaryBlue,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🎯 Floating Action Button
          Positioned(
            bottom: 160,
            right: 20,
            child: Container(
              decoration: BoxDecoration(boxShadow: [
                BoxShadow(
                  color: primaryDark.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                )
              ]),
              child: FloatingActionButton(
                backgroundColor: primaryDark,
                onPressed: _recenterFleet,
                elevation: 0,
                child: const Icon(Icons.center_focus_strong_rounded,
                    color: Colors.white),
              ),
            ),
          ),

          // 🚙 The New Ultra-Premium Swipeable Fleet Dashboard
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 110, // Gives cards nice breathing room
              child: _activeEmployees.isEmpty
                  ? Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20)
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.location_off_rounded,
                                color: Colors.grey.shade400),
                            const SizedBox(width: 8),
                            Text("No active employees to track",
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _activeEmployees.length,
                      itemBuilder: (context, index) {
                        final emp = _activeEmployees[index];
                        return _buildPremiumFleetCard(emp);
                      },
                    ),
            ),
          )
        ],
      ),
    );
  }

  // 🃏 The 1-of-1 Top Level SaaS Card
  Widget _buildPremiumFleetCard(Map<String, dynamic> emp) {
    Color statusColor = emp['color'];
    bool isOutside = emp['status'].contains("Outside");

    return GestureDetector(
      onTap: () => _flyToEmployee(emp['lat'], emp['lng']),
      child: Container(
        width: 290, // Wider for the time text
        margin: const EdgeInsets.only(
            right: 16, bottom: 8), // Allows shadow to breathe
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: statusColor.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                shape: BoxShape.circle,
                border:
                    Border.all(color: statusColor.withOpacity(0.3), width: 2),
              ),
              child: Center(
                child: Text(
                  emp['name'].toString().substring(0, 1).toUpperCase(),
                  style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 22),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Details & Time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          emp['name'],
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: textMain,
                              letterSpacing: -0.3),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(Icons.my_location_rounded,
                          size: 16, color: Colors.grey.shade400),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Status Badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOutside
                              ? Icons.warning_rounded
                              : Icons.radar_rounded,
                          size: 12,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isOutside ? "Out of Bounds" : "In Office",
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),

                  // ✅ Time Row
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 4),
                      Text(
                        "Last ping: ${emp['time']}", // ✅ Time added here!
                        style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

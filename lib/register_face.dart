import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class RegisterFaceScreen extends StatefulWidget {
  final String employeeCode;

  const RegisterFaceScreen({super.key, required this.employeeCode});

  @override
  State<RegisterFaceScreen> createState() => _RegisterFaceScreenState();
}

class _RegisterFaceScreenState extends State<RegisterFaceScreen>
    with SingleTickerProviderStateMixin {
  CameraController? controller;

  bool isUploading = false;
  bool isProcessing = false;
  bool isCapturing = false;
  bool flash = false;
  bool faceDetected = false;

  // Review States
  bool isReviewing = false;
  XFile? pendingImage;

  int step = 0;
  int countdown = 0;

  List<XFile> images = [];

  final instructions = [
    "Look Straight Ahead",
    "Slowly Turn Head LEFT",
    "Slowly Turn Head RIGHT",
    "Tilt Head DOWN",
    "Tilt Head UP"
  ];

  final FaceDetector faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: true,
      enableClassification: true,
    ),
  );

  late AnimationController _pulseController;

  // Brand Colors for Light Enterprise Theme
  final Color primaryBlue = const Color(0xFF0D47A1);
  final Color successGreen = const Color(0xFF10B981);
  final Color warningRed = const Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    initCamera();
  }

  Future<void> initCamera() async {
    final cameras = await availableCameras();
    final front =
        cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front);

    // RESTORED: Medium resolution for low-light stability and frame speed
    controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await controller!.initialize();
    startImageStream();

    if (mounted) setState(() {});
  }

  void startImageStream() {
    controller!.startImageStream((CameraImage image) async {
      if (isProcessing || isCapturing || isReviewing || step >= 5) return;
      isProcessing = true;

      try {
        final bytes = image.planes.fold<Uint8List>(Uint8List(0),
            (prev, plane) => Uint8List.fromList(prev + plane.bytes));

        final inputImage = InputImage.fromBytes(
          bytes: bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: InputImageRotation.rotation270deg,
            format: InputImageFormat.nv21,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );

        final faces = await faceDetector.processImage(inputImage);

        if (faces.isEmpty) {
          faceDetected = false;
          if (mounted) setState(() {});
          isProcessing = false;
          return;
        }

        final face = faces.first;
        final faceCenterX = face.boundingBox.center.dx;
        final imageCenterX = image.width / 2;

        // RESTORED: Original tolerance level (0.2) to match your perfect old logic
        if ((faceCenterX - imageCenterX).abs() > image.width * 0.2) {
          faceDetected = false;
          if (mounted) setState(() {});
          isProcessing = false;
          return;
        }

        // RESTORED: Original Yaw and Pitch logic
        double yaw = -(face.headEulerAngleY ?? 0);
        double pitch = face.headEulerAngleX ?? 0;

        bool valid = false;
        if (step == 0 && yaw.abs() < 5 && pitch.abs() < 5) valid = true;
        if (step == 1 && yaw < -15) valid = true;
        if (step == 2 && yaw > 15) valid = true;
        if (step == 3 && pitch < -15) valid = true;
        if (step == 4 && pitch > 15) valid = true;

        faceDetected = valid;
        if (mounted) setState(() {});

        if (valid && !isCapturing) {
          isProcessing = false;
          await startCountdownCapture();
        }
      } catch (_) {}

      isProcessing = false;
    });
  }

  Future<void> startCountdownCapture() async {
    if (isCapturing || isReviewing) return;
    isCapturing = true;

    for (int i = 3; i > 0; i--) {
      if (!faceDetected) {
        if (mounted) setState(() => countdown = 0);
        isCapturing = false;
        return;
      }

      if (!mounted) return;
      setState(() => countdown = i);
      await Future.delayed(const Duration(seconds: 1));
    }

    if (!faceDetected) {
      isCapturing = false;
      return;
    }

    if (mounted) setState(() => countdown = 0);
    await captureImage();
  }

  Future<void> captureImage() async {
    if (!faceDetected) {
      isCapturing = false;
      return;
    }

    try {
      final image = await controller!.takePicture();

      setState(() => flash = true);
      await Future.delayed(const Duration(milliseconds: 100));

      if (mounted) {
        setState(() {
          flash = false;
          pendingImage = image;
          isReviewing = true;
          isCapturing = false;
        });
      }
    } catch (_) {
      isCapturing = false;
    }
  }

  void acceptCapture() {
    if (pendingImage != null) {
      images.add(pendingImage!);
    }
    setState(() {
      step++;
      isReviewing = false;
      pendingImage = null;
      faceDetected = false;
    });
  }

  void rejectCapture() {
    setState(() {
      isReviewing = false;
      pendingImage = null;
      faceDetected = false;
      countdown = 0;
    });
  }

  Future<void> uploadFaces() async {
    setState(() => isUploading = true);

    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("https://api.softwareengineerz.com/register_face"),
      );

      request.fields["employee_code"] = widget.employeeCode;

      for (var img in images) {
        request.files
            .add(await http.MultipartFile.fromPath("images", img.path));
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: const Text("Biometrics registered successfully"),
                backgroundColor: successGreen),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("Registration failed: $responseBody"),
                backgroundColor: warningRed),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Connection Error: $e"),
              backgroundColor: warningRed),
        );
      }
    }

    setState(() => isUploading = false);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    controller?.dispose();
    faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null || !controller!.value.isInitialized) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: primaryBlue)),
      );
    }

    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Transform.scale(
            scale: 1.0,
            child: Center(
              child: isReviewing && pendingImage != null
                  ? Image.file(
                      File(pendingImage!.path),
                      width: size.width,
                      height: size.height,
                      fit: BoxFit.cover,
                    )
                  : CameraPreview(controller!),
            ),
          ),
          CustomPaint(
            painter: LightOverlayPainter(),
            child: SizedBox(width: size.width, height: size.height),
          ),
          if (!isReviewing)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return CustomPaint(
                  painter: SmartRingPainter(
                    step: step,
                    faceDetected: faceDetected,
                    isCapturing: isCapturing,
                    pulseValue: _pulseController.value,
                    primaryColor: primaryBlue,
                  ),
                  child: SizedBox(width: size.width, height: size.height),
                );
              },
            ),
          if (!isReviewing)
            Positioned(
              top: size.height * 0.38 - 40,
              left: 0,
              right: 0,
              child: Center(
                child: countdown > 0
                    ? Text(
                        "$countdown",
                        style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      )
                    : (!faceDetected && step < 5)
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4))
                                ]),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.face, color: warningRed, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  "Center Your Face",
                                  style: TextStyle(
                                      color: warningRed,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
              ),
            ),
          if (flash) Container(color: Colors.white),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 10))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isReviewing) ...[
                    const Text(
                      "Review Image",
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Is your face clear and centered?",
                      style:
                          TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(
                                  color: Colors.grey.shade300, width: 1.5),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: rejectCapture,
                            child: Text("Retake",
                                style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: primaryBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            onPressed: acceptCapture,
                            child: const Text("Looks Good",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ] else if (step < 5) ...[
                    Text(
                      "STEP ${step + 1} OF 5",
                      style: TextStyle(
                          color: primaryBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      instructions[step],
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Align your face within the scanning ring.",
                      style:
                          TextStyle(color: Colors.grey.shade500, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: successGreen.withOpacity(0.1),
                          shape: BoxShape.circle),
                      child: Icon(Icons.check_circle,
                          color: successGreen, size: 48),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Scan Complete",
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Your biometric profile is ready.",
                      style:
                          TextStyle(color: Colors.grey.shade500, fontSize: 14),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        onPressed: isUploading ? null : uploadFaces,
                        child: isUploading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text("Submit Registration",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// THE LIGHT OVERLAY PAINTER
class LightOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.38);
    final radius = size.width * 0.45;

    final paint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// THE SMART RING PAINTER
class SmartRingPainter extends CustomPainter {
  final int step;
  final bool faceDetected;
  final bool isCapturing;
  final double pulseValue;
  final Color primaryColor;

  SmartRingPainter({
    required this.step,
    required this.faceDetected,
    required this.isCapturing,
    required this.pulseValue,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.38);
    final radius = size.width * 0.45;

    final basePaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, basePaint);

    Color activeColor;
    if (isCapturing) {
      activeColor = const Color(0xFF10B981);
    } else if (faceDetected) {
      activeColor = primaryColor;
    } else {
      activeColor = Colors.transparent;
    }

    final progressPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    double sweepAngle = (step / 5) * 2 * pi;
    if (step > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }

    if (faceDetected) {
      final bracketRadius = radius + 12 + (pulseValue * 4);
      final bracketPaint = Paint()
        ..color = activeColor
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      const double bracketSweep = pi / 6;

      for (int i = 0; i < 4; i++) {
        final startAngle = (i * pi / 2) + (pi / 4) - (bracketSweep / 2);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: bracketRadius),
          startAngle,
          bracketSweep,
          false,
          bracketPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant SmartRingPainter oldDelegate) {
    return oldDelegate.step != step ||
        oldDelegate.faceDetected != faceDetected ||
        oldDelegate.isCapturing != isCapturing ||
        oldDelegate.pulseValue != pulseValue;
  }
}

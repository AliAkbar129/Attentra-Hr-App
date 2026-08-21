import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

// ✅ The specific tasks we want to randomize
enum LivenessChallenge { blink, lookLeft, lookRight, lookStraight }

class BlinkFaceVerification extends StatefulWidget {
  final Function(File imageFile) onCapture;

  const BlinkFaceVerification({super.key, required this.onCapture});

  @override
  State<BlinkFaceVerification> createState() => _BlinkFaceVerificationState();
}

class _BlinkFaceVerificationState extends State<BlinkFaceVerification> {
  CameraController? _cameraController;
  FaceDetector? _faceDetector;

  bool _isDetecting = false;
  bool _isCapturing = false;
  bool _isTransitioning = false;

  List<Face> _faces = [];

  // ✅ Randomized Challenge Engine
  List<LivenessChallenge> _challengeSequence = [];
  int _currentChallengeIndex = 0;

  // Liveness States
  int _blinkCount = 0;
  bool _eyesClosed = false;

  // Your original UI State variables
  String _statusText = "Align your face inside the camera";
  Color _bracketColor = Colors.white;
  int _currentStep = 0; // Maps perfectly to your 5-dot progress bar

  @override
  void initState() {
    super.initState();
    _setupRandomChallenges();
    _initializeCamera();
  }

  // ✅ THE ANTI-SPOOFING SHUFFLER
  void _setupRandomChallenges() {
    List<LivenessChallenge> randomMissions = [
      LivenessChallenge.blink,
      LivenessChallenge.lookLeft,
      LivenessChallenge.lookRight,
    ];

    // Shuffle the first 3 steps
    randomMissions.shuffle();

    // Always append 'lookStraight' at the end for the perfect photo
    _challengeSequence = [...randomMissions, LivenessChallenge.lookStraight];

    _setInitialPrompt();
  }

  void _setInitialPrompt() {
    _updatePromptText(_challengeSequence[_currentChallengeIndex]);
  }

  void _updatePromptText(LivenessChallenge challenge) {
    switch (challenge) {
      case LivenessChallenge.blink:
        _statusText = _blinkCount == 0
            ? "Slowly blink your eyes twice"
            : "Good. Blink again. ($_blinkCount/2)";
        break;
      case LivenessChallenge.lookLeft:
        _statusText = "Slowly turn your head LEFT";
        break;
      case LivenessChallenge.lookRight:
        _statusText = "Slowly turn your head RIGHT";
        break;
      case LivenessChallenge.lookStraight:
        _statusText = "Perfect. Look STRAIGHT ahead";
        break;
    }
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController!.initialize();

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: true,
        enableLandmarks: true,
        enableClassification: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );

    _cameraController!.startImageStream(_processCameraImage);
    if (mounted) setState(() {});
  }

  Future<void> _advanceToNextChallenge() async {
    _isTransitioning = true;

    if (mounted) {
      setState(() {
        _bracketColor = Colors.greenAccent;
      });
    }

    await Future.delayed(const Duration(milliseconds: 600));

    _currentChallengeIndex++;

    if (_currentChallengeIndex < _challengeSequence.length) {
      if (mounted) {
        setState(() {
          _bracketColor = Colors.blueAccent;
          _updatePromptText(_challengeSequence[_currentChallengeIndex]);
        });
      }
    }

    _isTransitioning = false;
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting || _isTransitioning || _isCapturing) return;
    _isDetecting = true;

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final rotation = InputImageRotationValue.fromRawValue(
              _cameraController!.description.sensorOrientation) ??
          InputImageRotation.rotation0deg;

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );

      final faces = await _faceDetector!.processImage(inputImage);

      if (mounted) {
        setState(() {
          _faces = faces;
        });
      }

      if (faces.isEmpty) {
        if (mounted) {
          setState(() {
            _statusText = "Position your face in the frame";
            _bracketColor = Colors.redAccent;

            // Reset everything if they drop out of frame to prevent cheating
            _blinkCount = 0;
            _currentStep = 0;
            _eyesClosed = false;
            _currentChallengeIndex = 0;
          });
        }
        _isDetecting = false;
        return;
      }

      final face = faces.first;

      // When face returns to frame, reshuffle and restart the logic
      if (_bracketColor == Colors.redAccent) {
        _setupRandomChallenges();
        if (mounted) {
          setState(() {
            _bracketColor = Colors.blueAccent;
          });
        }
      }

      LivenessChallenge currentChallenge =
          _challengeSequence[_currentChallengeIndex];

      double headY = face.headEulerAngleY ?? 0;
      if (_cameraController!.description.lensDirection ==
          CameraLensDirection.front) {
        headY = -headY;
      }

      // ✅ Evaluate only the current randomized challenge
      switch (currentChallenge) {
        case LivenessChallenge.blink:
          final leftEye = face.leftEyeOpenProbability ?? 1.0;
          final rightEye = face.rightEyeOpenProbability ?? 1.0;

          bool eyesClosed = leftEye < 0.4 && rightEye < 0.4;
          bool eyesOpen = leftEye > 0.7 && rightEye > 0.7;

          if (eyesClosed && !_eyesClosed) {
            _eyesClosed = true;
          }

          if (_eyesClosed && eyesOpen) {
            _blinkCount++;
            _eyesClosed = false;
            _currentStep++; // Fill a progress dot

            if (_blinkCount >= 2) {
              await _advanceToNextChallenge();
            } else {
              if (mounted) {
                setState(() => _updatePromptText(currentChallenge));
              }
            }
          }
          break;

        case LivenessChallenge.lookLeft:
          if (headY < -15) {
            _currentStep++; // Fill a progress dot
            if (mounted) setState(() => _statusText = "Great! Now wait...");
            await _advanceToNextChallenge();
          }
          break;

        case LivenessChallenge.lookRight:
          if (headY > 15) {
            _currentStep++; // Fill a progress dot
            if (mounted) setState(() => _statusText = "Perfect! Now wait...");
            await _advanceToNextChallenge();
          }
          break;

        case LivenessChallenge.lookStraight:
          if (headY > -5 && headY < 5) {
            _currentStep++; // Fill the final progress dot
            if (mounted) {
              setState(() {
                _statusText = "Verification Complete";
                _bracketColor = Colors.green;
              });
            }

            await Future.delayed(const Duration(milliseconds: 700));

            if (!_isCapturing) {
              _isCapturing = true;
              _captureImage();
            }
          }
          break;
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    _isDetecting = false;
  }

  Future<void> _captureImage() async {
    await _cameraController!.stopImageStream();
    final file = await _cameraController!.takePicture();

    if (mounted) {
      Navigator.pop(context);
    }
    widget.onCapture(File(file.path));
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  // ================= YOUR EXACT ORIGINAL UI =================
  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body:
            Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Liveness Check",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        centerTitle: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Transform.scale(
            scale: 1.0,
            child: Center(
              child: CameraPreview(_cameraController!),
            ),
          ),
          if (_faces.isNotEmpty)
            Positioned.fill(
              child: CustomPaint(
                painter: ModernFaceScannerPainter(
                  face: _faces.first,
                  imageSize: Size(
                    _cameraController!.value.previewSize!.height,
                    _cameraController!.value.previewSize!.width,
                  ),
                  isFrontCamera: true,
                  color: _bracketColor,
                ),
              ),
            ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                  radius: 0.8,
                  stops: const [0.5, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                      begin: const Offset(0, 0.2),
                                      end: Offset.zero)
                                  .animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          _statusText,
                          key: ValueKey<String>(_statusText),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: List.generate(5, (index) {
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 6,
                              decoration: BoxDecoration(
                                color: index < _currentStep
                                    ? Colors.greenAccent
                                    : Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// THE PREMIUM SMART BRACKET PAINTER (Untouched)
class ModernFaceScannerPainter extends CustomPainter {
  final Face face;
  final Size imageSize;
  final bool isFrontCamera;
  final Color color;

  ModernFaceScannerPainter({
    required this.face,
    required this.imageSize,
    this.isFrontCamera = true,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / imageSize.width;
    final scaleY = size.height / imageSize.height;

    final Rect boundingBox = face.boundingBox;

    double left = boundingBox.left * scaleX;
    double right = boundingBox.right * scaleX;
    double top = boundingBox.top * scaleY;
    double bottom = boundingBox.bottom * scaleY;

    if (isFrontCamera) {
      final temp = left;
      left = size.width - right;
      right = size.width - temp;
    }

    final scaledRect = Rect.fromLTRB(left, top, right, bottom);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double cornerLength = scaledRect.width * 0.2;

    canvas.drawPath(
        Path()
          ..moveTo(scaledRect.left, scaledRect.top + cornerLength)
          ..lineTo(scaledRect.left, scaledRect.top)
          ..lineTo(scaledRect.left + cornerLength, scaledRect.top),
        paint);
    canvas.drawPath(
        Path()
          ..moveTo(scaledRect.right - cornerLength, scaledRect.top)
          ..lineTo(scaledRect.right, scaledRect.top)
          ..lineTo(scaledRect.right, scaledRect.top + cornerLength),
        paint);
    canvas.drawPath(
        Path()
          ..moveTo(scaledRect.left, scaledRect.bottom - cornerLength)
          ..lineTo(scaledRect.left, scaledRect.bottom)
          ..lineTo(scaledRect.left + cornerLength, scaledRect.bottom),
        paint);
    canvas.drawPath(
        Path()
          ..moveTo(scaledRect.right - cornerLength, scaledRect.bottom)
          ..lineTo(scaledRect.right, scaledRect.bottom)
          ..lineTo(scaledRect.right, scaledRect.bottom - cornerLength),
        paint);
  }

  @override
  bool shouldRepaint(covariant ModernFaceScannerPainter oldDelegate) {
    return oldDelegate.face.boundingBox != face.boundingBox ||
        oldDelegate.color != color;
  }
}

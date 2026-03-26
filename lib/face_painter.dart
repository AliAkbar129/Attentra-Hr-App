import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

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

    // Get the face bounding box and scale it to screen coordinates
    final Rect boundingBox = face.boundingBox;

    double left = boundingBox.left * scaleX;
    double right = boundingBox.right * scaleX;
    double top = boundingBox.top * scaleY;
    double bottom = boundingBox.bottom * scaleY;

    // Mirror horizontally if front camera
    if (isFrontCamera) {
      final temp = left;
      left = size.width - right;
      right = size.width - temp;
    }

    final scaledRect = Rect.fromLTRB(left, top, right, bottom);

    // Styling for the high-tech brackets
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double cornerLength = scaledRect.width * 0.2; // 20% of the box width

    // Draw Top-Left Corner
    canvas.drawPath(
      Path()
        ..moveTo(scaledRect.left, scaledRect.top + cornerLength)
        ..lineTo(scaledRect.left, scaledRect.top)
        ..lineTo(scaledRect.left + cornerLength, scaledRect.top),
      paint,
    );

    // Draw Top-Right Corner
    canvas.drawPath(
      Path()
        ..moveTo(scaledRect.right - cornerLength, scaledRect.top)
        ..lineTo(scaledRect.right, scaledRect.top)
        ..lineTo(scaledRect.right, scaledRect.top + cornerLength),
      paint,
    );

    // Draw Bottom-Left Corner
    canvas.drawPath(
      Path()
        ..moveTo(scaledRect.left, scaledRect.bottom - cornerLength)
        ..lineTo(scaledRect.left, scaledRect.bottom)
        ..lineTo(scaledRect.left + cornerLength, scaledRect.bottom),
      paint,
    );

    // Draw Bottom-Right Corner
    canvas.drawPath(
      Path()
        ..moveTo(scaledRect.right - cornerLength, scaledRect.bottom)
        ..lineTo(scaledRect.right, scaledRect.bottom)
        ..lineTo(scaledRect.right, scaledRect.bottom - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant ModernFaceScannerPainter oldDelegate) {
    // Repaint if the face moves or if the color state changes
    return oldDelegate.face.boundingBox != face.boundingBox ||
        oldDelegate.color != color;
  }
}

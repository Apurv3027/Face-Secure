import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FacePainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection lensDirection;

  FacePainter({
    required this.faces,
    required this.imageSize,
    required this.rotation,
    required this.lensDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.greenAccent;

    for (final Face face in faces) {
      final double left = _translateX(face.boundingBox.left, size, imageSize, rotation, lensDirection);
      final double top = _translateY(face.boundingBox.top, size, imageSize, rotation, lensDirection);
      final double right = _translateX(face.boundingBox.right, size, imageSize, rotation, lensDirection);
      final double bottom = _translateY(face.boundingBox.bottom, size, imageSize, rotation, lensDirection);

      // Create a rounded rectangle for the face box
      final RRect faceRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(8.0),
      );

      canvas.drawRRect(faceRect, paint);
    }
  }

  double _translateX(
    double x,
    Size size,
    Size imageSize,
    InputImageRotation rotation,
    CameraLensDirection lensDirection,
  ) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        // When rotated 90/270 deg, width and height are swapped for coordinate mapping
        if (lensDirection == CameraLensDirection.front) {
          // Front camera: Mirror coordinates
          return size.width - (x * size.width / imageSize.height);
        } else {
          return x * size.width / imageSize.height;
        }
      default:
        if (lensDirection == CameraLensDirection.front) {
          return size.width - (x * size.width / imageSize.width);
        } else {
          return x * size.width / imageSize.width;
        }
    }
  }

  double _translateY(
    double y,
    Size size,
    Size imageSize,
    InputImageRotation rotation,
    CameraLensDirection lensDirection,
  ) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return y * size.height / imageSize.width;
      default:
        return y * size.height / imageSize.height;
    }
  }

  @override
  bool shouldRepaint(FacePainter oldDelegate) {
    return oldDelegate.faces != faces ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.rotation != rotation ||
        oldDelegate.lensDirection != lensDirection;
  }
}

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectorService {
  FaceDetector? _faceDetector;
  FaceDetector? get faceDetector => _faceDetector;

  /// Initializes the ML Kit Face Detector with classification and tracking enabled
  void initialize() {
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, // Critical for blink and smile liveness detection
        enableTracking: true,       // Helps track the same face across frames
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
  }

  /// Detects faces from an initialized [InputImage]
  Future<List<Face>> detectFaces(InputImage inputImage) async {
    if (_faceDetector == null) {
      throw StateError("FaceDetectorService is not initialized. Call initialize() first.");
    }
    return await _faceDetector!.processImage(inputImage);
  }

  /// Converts a [CameraImage] from the camera stream to ML Kit's [InputImage] format
  InputImage? getInputImageFromCameraImage({
    required CameraImage cameraImage,
    required int sensorOrientation,
    required CameraLensDirection lensDirection,
  }) {
    try {
      // 1. Combine all image planes into a single Uint8List
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in cameraImage.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final Uint8List bytes = allBytes.done().buffer.asUint8List();

      // 2. Parse sensor rotation to ML Kit's rotation format
      final InputImageRotation rotation = InputImageRotationValue.fromRawValue(sensorOrientation)
          ?? InputImageRotation.rotation0deg;

      // 3. Parse camera image format to ML Kit's format
      final InputImageFormat format = InputImageFormatValue.fromRawValue(cameraImage.format.raw)
          ?? InputImageFormat.yuv420;

      if (cameraImage.planes.isEmpty) return null;
      final Plane plane = cameraImage.planes.first;

      // 4. Create the InputImage from raw bytes and metadata
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(cameraImage.width.toDouble(), cameraImage.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    } catch (e) {
      debugPrint("Error converting CameraImage to InputImage: $e");
      return null;
    }
  }

  /// Closes the face detector resources
  void dispose() {
    _faceDetector?.close();
    _faceDetector = null;
  }
}

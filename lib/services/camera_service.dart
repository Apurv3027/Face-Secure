import 'dart:io';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraService {
  CameraController? _cameraController;
  CameraController? get cameraController => _cameraController;

  CameraDescription? _cameraDescription;
  CameraDescription? get cameraDescription => _cameraDescription;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Initializes the camera controller using the front camera by default
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Check camera permission using permission_handler
    final PermissionStatus status = await Permission.camera.request();
    if (!status.isGranted) {
      throw CameraException("permission_denied", "Camera permission was denied");
    }

    final List<CameraDescription> cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException("no_cameras", "No cameras found on this device");
    }

    // Default to the front-facing camera for face detection & recognition
    _cameraDescription = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      _cameraDescription!,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );

    await _cameraController!.initialize();
    _isInitialized = true;
  }

  /// Toggle between front and back camera
  Future<void> toggleCamera() async {
    if (_cameraController == null) return;
    
    final List<CameraDescription> cameras = await availableCameras();
    if (cameras.length < 2) return;

    final CameraLensDirection currentDirection = _cameraController!.description.lensDirection;
    final CameraDescription newCamera = cameras.firstWhere(
      (camera) => camera.lensDirection != currentDirection,
      orElse: () => cameras.first,
    );

    await dispose();
    
    _cameraDescription = newCamera;
    _cameraController = CameraController(
      _cameraDescription!,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );

    await _cameraController!.initialize();
    _isInitialized = true;
  }

  /// Safely disposes camera resources
  Future<void> dispose() async {
    if (_cameraController != null) {
      if (_cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
      }
      await _cameraController!.dispose();
      _cameraController = null;
    }
    _isInitialized = false;
  }
}

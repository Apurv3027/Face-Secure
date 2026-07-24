import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../services/camera_service.dart';
import '../services/face_detector_service.dart';
import 'face_painter.dart';

class CameraView extends StatefulWidget {
  final Function(List<Face> faces, CameraImage image, int sensorOrientation) onFacesDetected;
  final String? instructionPrompt;
  final bool showControlButtons;

  const CameraView({
    super.key,
    required this.onFacesDetected,
    this.instructionPrompt,
    this.showControlButtons = true,
  });

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final FaceDetectorService _faceDetectorService = FaceDetectorService();
  
  List<Face> _faces = [];
  bool _isDetecting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _faceDetectorService.initialize();
    _initializeCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraService.cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      _cameraService.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      await _cameraService.initialize();
      if (!mounted) return;
      setState(() {
        _errorMessage = null;
      });
      _startStreaming();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    }
  }

  void _startStreaming() {
    final controller = _cameraService.cameraController;
    if (controller == null) return;

    controller.startImageStream((CameraImage image) async {
      if (_isDetecting) return;
      _isDetecting = true;

      try {
        final int sensorOrientation = _cameraService.cameraDescription!.sensorOrientation;
        final CameraLensDirection lensDirection = _cameraService.cameraDescription!.lensDirection;

        final InputImage? inputImage = _faceDetectorService.getInputImageFromCameraImage(
          cameraImage: image,
          sensorOrientation: sensorOrientation,
          lensDirection: lensDirection,
        );

        if (inputImage != null) {
          final List<Face> faces = await _faceDetectorService.detectFaces(inputImage);
          if (mounted) {
            setState(() {
              _faces = faces;
            });
            widget.onFacesDetected(faces, image, sensorOrientation);
          }
        }
      } catch (e) {
        debugPrint("Error during real-time image detection: $e");
      } finally {
        _isDetecting = false;
      }
    });
  }

  Future<void> _toggleCamera() async {
    setState(() {
      _isDetecting = true;
      _faces = [];
    });
    try {
      await _cameraService.toggleCamera();
      _startStreaming();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isDetecting = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.dispose();
    _faceDetectorService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 60),
              const SizedBox(height: 16),
              Text(
                "Camera Error",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _initializeCamera,
                child: const Text("Retry Connection"),
              )
            ],
          ),
        ),
      );
    }

    if (!_cameraService.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final Size size = MediaQuery.of(context).size;
    final CameraController controller = _cameraService.cameraController!;

    // Scale preview stream to fit screen aspect ratio
    double scale = size.width / (size.height * controller.value.aspectRatio);
    if (scale < 1) scale = 1 / scale;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Live camera feed
        Transform.scale(
          scale: scale,
          alignment: Alignment.center,
          child: CameraPreview(controller),
        ),

        // Face bounding boxes overlay
        if (_faces.isNotEmpty && _cameraService.cameraDescription != null)
          Positioned.fill(
            child: CustomPaint(
              painter: FacePainter(
                faces: _faces,
                imageSize: Size(
                  controller.value.previewSize?.height ?? 720,
                  controller.value.previewSize?.width ?? 1280,
                ),
                rotation: InputImageRotationValue.fromRawValue(
                      _cameraService.cameraDescription!.sensorOrientation) ??
                    InputImageRotation.rotation0deg,
                lensDirection: _cameraService.cameraDescription!.lensDirection,
              ),
            ),
          ),

        // Top instructions card
        if (widget.instructionPrompt != null)
          Positioned(
            top: 60,
            left: 24,
            right: 24,
            child: SafeArea(
              child: Card(
                color: Colors.black.withOpacity(0.7),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                  child: Text(
                    widget.instructionPrompt!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Bottom control buttons
        if (widget.showControlButtons)
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: FloatingActionButton(
                heroTag: 'toggle_cam',
                backgroundColor: Colors.white.withOpacity(0.85),
                onPressed: _toggleCamera,
                child: const Icon(Icons.flip_camera_ios, color: Colors.black87),
              ),
            ),
          ),
      ],
    );
  }
}

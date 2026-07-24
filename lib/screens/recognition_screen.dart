import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_face.dart';
import '../services/database_service.dart';
import '../services/face_recognition_service.dart';
import '../services/image_service.dart';
import '../services/liveness_service.dart';
import '../widgets/camera_view.dart';
import '../utils/constants.dart';

class RecognitionScreen extends StatefulWidget {
  const RecognitionScreen({super.key});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen> {
  final LivenessService _livenessService = LivenessService();
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  final DatabaseService _databaseService = DatabaseService();

  List<UserFace> _registeredUsers = [];
  bool _isProcessing = false;
  bool _servicesInitialized = false;
  double _matchingThreshold = AppConstants.recognitionThreshold;
  String _livenessPrompt = "Align your face in the frame";

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      // 1. Initialize Face Recognition (loads TFLite model)
      await _recognitionService.initialize();
      
      // 2. Retrieve all registered face profiles from Firestore (cache them for instant matching)
      _registeredUsers = await _databaseService.getUsers();
      
      // 3. Load dynamic recognition thresholds from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      _matchingThreshold = prefs.getDouble('recognition_threshold') ?? AppConstants.recognitionThreshold;
      
      _livenessService.reset();

      if (mounted) {
        setState(() {
          _servicesInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Initialization Failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onFacesDetected(List<Face> faces, CameraImage cameraImage, int sensorOrientation) async {
    // Skip if processing or if no faces detected
    if (_isProcessing || !_servicesInitialized || faces.isEmpty) return;

    final Face face = faces.first;

    // Run liveness checks
    final bool livenessPassed = _livenessService.processFace(face);

    if (mounted) {
      setState(() {
        _livenessPrompt = _livenessService.promptMessage;
      });
    }

    if (livenessPassed) {
      setState(() {
        _isProcessing = true;
        _livenessPrompt = "Authenticating profile...";
      });

      // Liveness passed, execute face verification
      await _authenticateFace(face, cameraImage, sensorOrientation);
    }
  }

  Future<void> _authenticateFace(
    Face face,
    CameraImage cameraImage,
    int sensorOrientation,
  ) async {
    File? cropFile;
    try {
      // 1. Crop face from stream
      cropFile = await ImageService.cropAndProcessFace(
        cameraImage: cameraImage,
        face: face,
        sensorOrientation: sensorOrientation,
        isFrontCamera: true,
      );

      if (cropFile == null) {
        throw Exception("Could not process face image.");
      }

      // 2. Generate embedding vector
      final List<double> liveEmbedding = await _recognitionService.generateEmbedding(cropFile);

      // 3. Match embedding with registered users
      final RecognitionResult result = _recognitionService.matchFace(
        liveEmbedding: liveEmbedding,
        registeredUsers: _registeredUsers,
        threshold: _matchingThreshold,
      );

      // Delete temporary crop file
      if (await cropFile.exists()) await cropFile.delete();

      if (!mounted) return;

      if (result.isMatch && result.matchedUser != null) {
        // MATCH FOUND: Show success dialog and pop screen
        final double matchPercentage = (1.0 - result.distance / 2.0) * 100;
        await _showResultDialog(
          title: "Authentication Successful",
          message: "Welcome back, ${result.matchedUser!.name}!\n\nMatch Confidence: ${matchPercentage.toStringAsFixed(1)}%",
          isSuccess: true,
          user: result.matchedUser,
        );
        if (mounted) {
          Navigator.of(context).pop(result.matchedUser);
        }
      } else {
        // MATCH NOT FOUND
        await _showResultDialog(
          title: "Access Denied",
          message: "Face not recognized. The biometrics do not match any registered profiles.\n\nClosest Distance: ${result.distance.toStringAsFixed(3)} (Threshold: ${_matchingThreshold.toStringAsFixed(2)})",
          isSuccess: false,
        );
        _resetLiveness();
      }
    } catch (e) {
      debugPrint("Authentication error: $e");
      if (cropFile != null && await cropFile.exists()) {
        await cropFile.delete();
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Authentication process error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
      _resetLiveness();
    }
  }

  void _resetLiveness() {
    _livenessService.reset();
    if (mounted) {
      setState(() {
        _isProcessing = false;
        _livenessPrompt = "Align your face in the frame";
      });
    }
  }

  Future<void> _showResultDialog({
    required String title,
    required String message,
    required bool isSuccess,
    UserFace? user,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                isSuccess ? Icons.check_circle : Icons.cancel,
                color: isSuccess ? Colors.green : Colors.red,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSuccess && user?.imageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Image.network(
                    user!.imageUrl!,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 80),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
            ],
          ),
          actions: <Widget>[
            ElevatedButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_servicesInitialized) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text("Initializing biometrics profiles..."),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Face Login"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Live camera view feed
          CameraView(
            onFacesDetected: _onFacesDetected,
            instructionPrompt: _livenessPrompt,
            showControlButtons: false,
          ),

          // Scanning indicator or overlay
          if (_isProcessing)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      "Verifying biometrics...",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

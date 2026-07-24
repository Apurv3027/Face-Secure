import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../services/database_service.dart';
import '../services/face_recognition_service.dart';
import '../services/image_service.dart';
import '../services/liveness_service.dart';
import '../widgets/camera_view.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final LivenessService _livenessService = LivenessService();
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  final DatabaseService _databaseService = DatabaseService();

  bool _isProcessing = false;
  bool _servicesInitialized = false;
  String _livenessPrompt = "Align your face in the frame";

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      await _recognitionService.initialize();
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
            content: Text("Error initializing model: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onFacesDetected(List<Face> faces, CameraImage cameraImage, int sensorOrientation) async {
    // If already processing, services not initialized, or no face detected, skip frame
    if (_isProcessing || !_servicesInitialized || faces.isEmpty) return;

    // We focus on the primary/first detected face
    final Face face = faces.first;

    // Check liveness progress
    final bool livenessPassed = _livenessService.processFace(face);

    if (mounted) {
      setState(() {
        _livenessPrompt = _livenessService.promptMessage;
      });
    }

    if (livenessPassed) {
      setState(() {
        _isProcessing = true;
        _livenessPrompt = "Liveness Verified! Generating Embedding...";
      });

      // Liveness verified, execute facial registration workflow
      await _processFaceRegistration(face, cameraImage, sensorOrientation);
    }
  }

  Future<void> _processFaceRegistration(
    Face face,
    CameraImage cameraImage,
    int sensorOrientation,
  ) async {
    File? cropFile;
    try {
      // 1. Crop face from raw CameraImage
      cropFile = await ImageService.cropAndProcessFace(
        cameraImage: cameraImage,
        face: face,
        sensorOrientation: sensorOrientation,
        isFrontCamera: true, // We assume registration is using front camera
      );

      if (cropFile == null) {
        throw Exception("Could not process image crop.");
      }

      // 2. Run model inference to generate face embedding vector (192 values)
      final List<double> embedding = await _recognitionService.generateEmbedding(cropFile);

      // 3. Ask user for name via modal input dialog
      if (!mounted) return;
      final String? userName = await _promptNameDialog();

      if (userName == null || userName.trim().isEmpty) {
        // User cancelled name input, delete temporary crop file and restart liveness
        if (await cropFile.exists()) await cropFile.delete();
        _resetLiveness();
        return;
      }

      // 4. Upload photo to Supabase and details to Firebase Firestore
      setState(() {
        _livenessPrompt = "Saving registration profile...";
      });

      await _databaseService.registerUser(
        name: userName.trim(),
        embedding: embedding,
        imageFile: cropFile,
      );

      // Delete local temporary crop file to save device space
      if (await cropFile.exists()) await cropFile.delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Face Registered Successfully for '${userName.trim()}'!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(); // Go back to Home Dashboard
      }
    } catch (e) {
      debugPrint("Registration workflow failed: $e");
      
      // Cleanup temp crop file
      if (cropFile != null && await cropFile.exists()) {
        await cropFile.delete();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Biometric Registration Failed: $e"),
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

  Future<String?> _promptNameDialog() async {
    final TextEditingController textController = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.face, color: Colors.blue),
              SizedBox(width: 8),
              Text("Face Registered"),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Enter your name to complete registration:"),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  labelText: "Full Name",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                textCapitalization: TextCapitalization.words,
                autofocus: true,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(null),
            ),
            ElevatedButton(
              child: const Text('Save Profile'),
              onPressed: () => Navigator.of(dialogContext).pop(textController.text),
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
              Text("Loading biometrics components..."),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Face Registration"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Live Camera overlay stream
          CameraView(
            onFacesDetected: _onFacesDetected,
            instructionPrompt: _livenessPrompt,
            showControlButtons: false,
          ),

          // Loading overlay during processing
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
                      "Processing biometric templates...",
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

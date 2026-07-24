import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/user_face.dart';
import '../utils/constants.dart';
import '../utils/math_utils.dart';

class RecognitionResult {
  final UserFace? matchedUser;
  final double distance;
  final bool isMatch;

  RecognitionResult({
    required this.matchedUser,
    required this.distance,
    required this.isMatch,
  });
}

class FaceRecognitionService {
  Interpreter? _interpreter;
  bool _isModelLoaded = false;
  bool get isModelLoaded => _isModelLoaded;

  /// Loads the MobileFaceNet TensorFlow Lite model from assets
  Future<void> initialize() async {
    if (_isModelLoaded) return;
    try {
      // Configure options for GPU delegate (optional but good for mobile speed)
      final options = InterpreterOptions();
      
      // Load interpreter from asset file
      _interpreter = await Interpreter.fromAsset(
        'assets/models/mobilefacenet.tflite',
        options: options,
      );
      
      _isModelLoaded = true;
      debugPrint("MobileFaceNet TFLite model loaded successfully.");
    } catch (e) {
      debugPrint("Failed to load MobileFaceNet TFLite model: $e");
      rethrow;
    }
  }

  /// Generates a 192-dimensional face embedding from a cropped face image file
  Future<List<double>> generateEmbedding(File faceCropFile) async {
    if (!_isModelLoaded || _interpreter == null) {
      throw StateError("FaceRecognitionService is not initialized. Call initialize() first.");
    }

    try {
      // 1. Load the image and decode bytes
      final Uint8List imageBytes = await faceCropFile.readAsBytes();
      final img.Image? decodedImage = img.decodeImage(imageBytes);
      
      if (decodedImage == null) {
        throw Exception("Could not decode image from crop file.");
      }

      // 2. Preprocess pixels into a 4D float array input: [1, 112, 112, 3]
      // MobileFaceNet expects RGB channels normalized using: (pixel - 127.5) / 128.0
      var input = List.generate(
        1,
        (index) => List.generate(
          AppConstants.modelInputSize,
          (y) => List.generate(
            AppConstants.modelInputSize,
            (x) => List.filled(3, 0.0),
          ),
        ),
      );

      for (int y = 0; y < AppConstants.modelInputSize; y++) {
        for (int x = 0; x < AppConstants.modelInputSize; x++) {
          final pixel = decodedImage.getPixel(x, y);
          input[0][y][x][0] = (pixel.r - 127.5) / 128.0; // Red
          input[0][y][x][1] = (pixel.g - 127.5) / 128.0; // Green
          input[0][y][x][2] = (pixel.b - 127.5) / 128.0; // Blue
        }
      }

      // 3. Prepare the output buffer with shape [1, 192]
      var output = List.generate(1, (index) => List.filled(192, 0.0));

      // 4. Run model inference
      _interpreter!.run(input, output);

      // 5. Extract output vector and apply L2 normalization
      List<double> rawEmbedding = List<double>.from(output[0]);
      return _l2Normalize(rawEmbedding);
    } catch (e) {
      debugPrint("Error running inference for face embedding: $e");
      rethrow;
    }
  }

  /// Matches a live face embedding against a list of registered user face embeddings
  RecognitionResult matchFace({
    required List<double> liveEmbedding,
    required List<UserFace> registeredUsers,
    double threshold = AppConstants.recognitionThreshold,
  }) {
    if (registeredUsers.isEmpty) {
      return RecognitionResult(matchedUser: null, distance: double.maxFinite, isMatch: false);
    }

    UserFace? bestMatch;
    double minDistance = double.maxFinite;

    for (final user in registeredUsers) {
      final double distance = MathUtils.euclideanDistance(liveEmbedding, user.embedding);
      if (distance < minDistance) {
        minDistance = distance;
        bestMatch = user;
      }
    }

    final bool isMatch = minDistance <= threshold;
    return RecognitionResult(
      matchedUser: isMatch ? bestMatch : null,
      distance: minDistance,
      isMatch: isMatch,
    );
  }

  /// Helper to perform L2 Normalization on the output embedding vector
  List<double> _l2Normalize(List<double> vector) {
    double sum = 0.0;
    for (final double val in vector) {
      sum += val * val;
    }
    final double magnitude = sqrt(sum);
    if (magnitude == 0.0) return vector;
    return vector.map((val) => val / magnitude).toList();
  }

  /// Closes interpreter resources
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isModelLoaded = false;
  }
}

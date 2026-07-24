import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../utils/constants.dart';

enum LivenessStep {
  detectFace,
  blink,
  smile,
  success,
  failed
}

class LivenessService {
  LivenessStep _currentStep = LivenessStep.detectFace;
  LivenessStep get currentStep => _currentStep;

  bool _blinkInitiated = false;

  /// Resets the liveness detection state machine
  void reset() {
    _currentStep = LivenessStep.detectFace;
    _blinkInitiated = false;
  }

  /// Processes a detected [Face] and advances the liveness state machine.
  /// Returns true if the entire checklist has been completed successfully.
  bool processFace(Face face) {
    if (_currentStep == LivenessStep.success) return true;

    final double? leftOpen = face.leftEyeOpenProbability;
    final double? rightOpen = face.rightEyeOpenProbability;
    final double? smile = face.smilingProbability;

    switch (_currentStep) {
      case LivenessStep.detectFace:
        // Ensure standard facial properties are detected before triggering sequence
        if (leftOpen != null && rightOpen != null && smile != null) {
          _currentStep = LivenessStep.blink;
        }
        break;

      case LivenessStep.blink:
        if (leftOpen != null && rightOpen != null) {
          // Step 1: Detect eyes closing
          if (!_blinkInitiated &&
              leftOpen < AppConstants.blinkEyeOpenThreshold &&
              rightOpen < AppConstants.blinkEyeOpenThreshold) {
            _blinkInitiated = true;
          }
          // Step 2: Detect eyes opening again to complete the blink
          if (_blinkInitiated &&
              leftOpen > 0.6 &&
              rightOpen > 0.6) {
            _currentStep = LivenessStep.smile;
          }
        }
        break;

      case LivenessStep.smile:
        if (smile != null) {
          // Detect smile probability exceeding target threshold
          if (smile > AppConstants.smileProbabilityThreshold) {
            _currentStep = LivenessStep.success;
          }
        }
        break;

      case LivenessStep.success:
        return true;
      case LivenessStep.failed:
        break;
    }

    return _currentStep == LivenessStep.success;
  }

  /// User instructions to show on the camera view overlays
  String get promptMessage {
    switch (_currentStep) {
      case LivenessStep.detectFace:
        return "Align your face in the frame";
      case LivenessStep.blink:
        if (_blinkInitiated) {
          return "Now, open your eyes";
        }
        return "Blink your eyes";
      case LivenessStep.smile:
        return "Now, smile for the camera!";
      case LivenessStep.success:
        return "Liveness check passed!";
      case LivenessStep.failed:
        return "Liveness check failed.";
    }
  }
}

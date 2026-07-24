import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../utils/constants.dart';

class ImageService {
  /// Converts a [CameraImage] to [img.Image] and crops the detected [Face] from it.
  /// Rotates the crop to face upright, resizes it to modelInputSize, and saves it to a file.
  static Future<File?> cropAndProcessFace({
    required CameraImage cameraImage,
    required Face face,
    required int sensorOrientation,
    required bool isFrontCamera,
  }) async {
    try {
      // 1. Convert CameraImage to img.Image
      img.Image? fullImage = convertCameraImage(cameraImage);
      if (fullImage == null) return null;

      // 2. Extract bounding box coordinates
      final Rect boundingBox = face.boundingBox;
      
      // Clamp crop boundaries to avoid out of bounds exceptions
      int x = boundingBox.left.toInt().clamp(0, fullImage.width);
      int y = boundingBox.top.toInt().clamp(0, fullImage.height);
      int w = boundingBox.width.toInt().clamp(1, fullImage.width - x);
      int h = boundingBox.height.toInt().clamp(1, fullImage.height - y);

      // 3. Crop face from full image
      img.Image faceCrop = img.copyCrop(fullImage, x: x, y: y, width: w, height: h);

      // 4. Rotate face crop based on camera sensor orientation
      // For front camera, we might need to mirror/flip or adjust rotation
      if (sensorOrientation == 90) {
        faceCrop = img.copyRotate(faceCrop, angle: 90);
      } else if (sensorOrientation == 270) {
        faceCrop = img.copyRotate(faceCrop, angle: 270);
      } else if (sensorOrientation == 180) {
        faceCrop = img.copyRotate(faceCrop, angle: 180);
      }

      // If front camera, horizontal flip is needed to mirror it correctly
      if (isFrontCamera) {
        faceCrop = img.copyFlip(faceCrop, direction: img.FlipDirection.horizontal);
      }

      // 5. Resize to MobileFaceNet input size (112x112)
      final img.Image resizedFace = img.copyResize(
        faceCrop,
        width: AppConstants.modelInputSize,
        height: AppConstants.modelInputSize,
      );

      // 6. Save processed face image to a temporary file
      final Directory tempDir = await getTemporaryDirectory();
      final String tempPath = '${tempDir.path}/face_crop_${DateTime.now().millisecondsSinceEpoch}.png';
      
      final File file = File(tempPath);
      await file.writeAsBytes(img.encodePng(resizedFace));
      
      return file;
    } catch (e) {
      debugPrint("Error processing face crop: $e");
      return null;
    }
  }

  /// Converts a [CameraImage] into an [img.Image] from the 'image' package.
  static img.Image? convertCameraImage(CameraImage cameraImage) {
    try {
      if (cameraImage.format.group == ImageFormatGroup.yuv420) {
        return _convertYUV420(cameraImage);
      } else if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
        return _convertBGRA8888(cameraImage);
      }
    } catch (e) {
      debugPrint("Error converting camera image: $e");
    }
    return null;
  }

  /// Converts iOS BGRA8888 CameraImage to img.Image
  static img.Image _convertBGRA8888(CameraImage image) {
    return img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: image.planes[0].bytes.buffer,
      order: img.ChannelOrder.bgra,
    );
  }

  /// Converts Android YUV420 CameraImage to img.Image
  static img.Image _convertYUV420(CameraImage image) {
    final int width = image.width;
    final int height = image.height;
    final img.Image imgBuffer = img.Image(width: width, height: height);

    final int uvRowStride = image.planes[1].bytesPerRow;
    final int? uvPixelStride = image.planes[1].bytesPerPixel;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int uvIndex =
            (uvPixelStride ?? 1) * (x / 2).floor() + uvRowStride * (y / 2).floor();
        final int yIndex = y * image.planes[0].bytesPerRow + x;

        final int yp = image.planes[0].bytes[yIndex];
        final int up = image.planes[1].bytes[uvIndex];
        final int vp = image.planes[2].bytes[uvIndex];

        // Standard YUV to RGB conversion formula
        int r = (yp + 1.402 * (vp - 128)).round();
        int g = (yp - 0.344136 * (up - 128) - 0.714136 * (vp - 128)).round();
        int b = (yp + 1.772 * (up - 128)).round();

        r = r.clamp(0, 255);
        g = g.clamp(0, 255);
        b = b.clamp(0, 255);

        imgBuffer.setPixelRgb(x, y, r, g, b);
      }
    }
    return imgBuffer;
  }
}

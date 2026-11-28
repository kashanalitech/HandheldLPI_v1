import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class ImageCropUtil {
  /// Calculates the normalized relative [Rect] (0.0 to 1.0) of [overlayBox]
  /// with respect to [previewBox].
  static Rect? calculateRelativeRect({
    required RenderBox previewBox,
    required RenderBox overlayBox,
  }) {
    if (!previewBox.hasSize || !overlayBox.hasSize) return null;

    final previewSize = previewBox.size;
    if (previewSize.width <= 0 || previewSize.height <= 0) return null;

    final previewOffset = previewBox.localToGlobal(Offset.zero);
    final overlayOffset = overlayBox.localToGlobal(Offset.zero);
    final overlaySize = overlayBox.size;

    final double relativeLeft =
        (overlayOffset.dx - previewOffset.dx) / previewSize.width;
    final double relativeTop =
        (overlayOffset.dy - previewOffset.dy) / previewSize.height;
    final double relativeWidth = overlaySize.width / previewSize.width;
    final double relativeHeight = overlaySize.height / previewSize.height;

    final clampedLeft = relativeLeft.clamp(0.0, 1.0);
    final clampedTop = relativeTop.clamp(0.0, 1.0);
    final clampedWidth = relativeWidth.clamp(0.0, 1.0 - clampedLeft);
    final clampedHeight = relativeHeight.clamp(0.0, 1.0 - clampedTop);

    return Rect.fromLTWH(clampedLeft, clampedTop, clampedWidth, clampedHeight);
  }

  /// Crops [imageFile] using normalized [relativeRect] coordinates (values from 0.0 to 1.0).
  ///
  /// Optionally accepts [previewSize] to adjust for potential aspect ratio differences
  /// between the camera sensor capture and the preview display.
  ///
  /// Saves the cropped image and returns the resulting [File].
  static Future<File?> cropImageByRelativeRect({
    required File imageFile,
    required Rect relativeRect,
    Size? previewSize,
    String? outputPath,
  }) async {
    try {
      final fileBytes = await imageFile.readAsBytes();
      var decoded = img.decodeImage(fileBytes);
      if (decoded == null) {
        debugPrint('[Crop Error] Failed to decode image at ${imageFile.path}');
        return null;
      }

      // Bake EXIF orientation so pixel dimensions match visual orientation
      decoded = img.bakeOrientation(decoded);

      final imgWidth = decoded.width;
      final imgHeight = decoded.height;

      double scaleX = 1.0;
      double scaleY = 1.0;
      double offsetX = 0.0;
      double offsetY = 0.0;

      // Adjust for aspect ratio difference between preview and captured photo if previewSize given
      if (previewSize != null &&
          previewSize.width > 0 &&
          previewSize.height > 0) {
        final previewAspect = previewSize.width / previewSize.height;
        final imgAspect = imgWidth / imgHeight;

        if ((previewAspect - imgAspect).abs() > 0.01) {
          if (imgAspect > previewAspect) {
            // Captured image is wider than preview: horizontal edges cropped in preview
            final visibleWidth = imgHeight * previewAspect;
            offsetX = (imgWidth - visibleWidth) / 2.0;
            scaleX = visibleWidth / imgWidth;
          } else {
            // Captured image is taller than preview: vertical edges cropped in preview
            final visibleHeight = imgWidth / previewAspect;
            offsetY = (imgHeight - visibleHeight) / 2.0;
            scaleY = visibleHeight / imgHeight;
          }
        }
      }

      int cropX = (offsetX + relativeRect.left * (imgWidth * scaleX)).round();
      int cropY = (offsetY + relativeRect.top * (imgHeight * scaleY)).round();
      int cropW = (relativeRect.width * (imgWidth * scaleX)).round();
      int cropH = (relativeRect.height * (imgHeight * scaleY)).round();

      // Ensure crop box stays strictly within image dimensions
      cropX = cropX.clamp(0, imgWidth - 1);
      cropY = cropY.clamp(0, imgHeight - 1);
      if (cropX + cropW > imgWidth) {
        cropW = imgWidth - cropX;
      }
      if (cropY + cropH > imgHeight) {
        cropH = imgHeight - cropY;
      }

      if (cropW <= 0 || cropH <= 0) {
        debugPrint(
            '[Crop Error] Invalid crop dimensions calculated: ${cropW}x$cropH');
        return null;
      }

      final cropped = img.copyCrop(
        decoded,
        x: cropX,
        y: cropY,
        width: cropW,
        height: cropH,
      );

      final destinationPath = outputPath ??
          '${imageFile.path.replaceAll(RegExp(r'\.[^\.]+$'), '')}_cropped.jpg';

      final croppedFile = File(destinationPath);
      await croppedFile.writeAsBytes(img.encodeJpg(cropped, quality: 80));

      debugPrint(
          '[Crop Success] Cropped image saved at: ${croppedFile.path}, size: ${croppedFile.lengthSync()} bytes');

      return croppedFile;
    } catch (e, stackTrace) {
      debugPrint('[Crop Error] Error cropping image: $e\n$stackTrace');
      return null;
    }
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:hlpi/core/utils/image_crop_util.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ImageCropUtil', () {
    test('crops image accurately according to relative coordinates', () async {
      final tempDir = Directory.systemTemp.createTempSync('crop_test_');
      final testImagePath = '${tempDir.path}/test_source.jpg';

      // Create a 1000x1000 test image
      final testImage = img.Image(width: 1000, height: 1000);
      img.fill(testImage, color: img.ColorRgb8(255, 255, 255));
      await File(testImagePath).writeAsBytes(img.encodeJpg(testImage));

      // Define relative rect (x: 200, y: 300, width: 400, height: 200)
      const relativeRect = Rect.fromLTWH(0.2, 0.3, 0.4, 0.2);

      final croppedFile = await ImageCropUtil.cropImageByRelativeRect(
        imageFile: File(testImagePath),
        relativeRect: relativeRect,
      );

      expect(croppedFile, isNotNull);
      expect(croppedFile!.existsSync(), isTrue);
      expect(croppedFile.lengthSync(), greaterThan(0));

      final croppedDecoded =
          img.decodeImage(await croppedFile.readAsBytes());
      expect(croppedDecoded, isNotNull);
      expect(croppedDecoded!.width, equals(400));
      expect(croppedDecoded.height, equals(200));

      // Clean up
      tempDir.deleteSync(recursive: true);
    });

    test('clamps relative coordinates within valid image bounds', () async {
      final tempDir = Directory.systemTemp.createTempSync('crop_clamp_test_');
      final testImagePath = '${tempDir.path}/clamp_source.jpg';

      final testImage = img.Image(width: 500, height: 500);
      img.fill(testImage, color: img.ColorRgb8(0, 0, 0));
      await File(testImagePath).writeAsBytes(img.encodeJpg(testImage));

      // Overshooting coordinates
      const relativeRect = Rect.fromLTWH(0.8, 0.8, 0.5, 0.5);

      final croppedFile = await ImageCropUtil.cropImageByRelativeRect(
        imageFile: File(testImagePath),
        relativeRect: relativeRect,
      );

      expect(croppedFile, isNotNull);
      expect(croppedFile!.existsSync(), isTrue);

      final croppedDecoded =
          img.decodeImage(await croppedFile.readAsBytes());
      expect(croppedDecoded, isNotNull);
      expect(croppedDecoded!.width, equals(100)); // 500 - 400
      expect(croppedDecoded.height, equals(100));

      // Clean up
      tempDir.deleteSync(recursive: true);
    });
  });
}

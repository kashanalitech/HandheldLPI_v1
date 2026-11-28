import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hlpi/core/config/api_config.dart';
import 'package:hlpi/data/networking/plate_recognizer_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlateRecognizerService', () {
    late Directory tempDir;
    late File testFile;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('plate_rec_test_');
      testFile = File('${tempDir.path}/test_plate.jpg');
      testFile.writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test('successfully parses uppercase plate and region code', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, equals('POST'));
        expect(request.url.toString(), equals(ApiConfig.plateRecognizerUrl));
        expect(
          request.headers['Authorization'],
          equals('Token ${ApiConfig.plateRecognizerToken}'),
        );

        final responsePayload = {
          "processing_time": 45.2,
          "results": [
            {
              "box": {"ymin": 10, "xmin": 20, "ymax": 100, "xmax": 200},
              "plate": "7xyz890",
              "region": {"code": "us-ca", "score": 0.95},
              "score": 0.92,
            }
          ]
        };

        return http.Response(jsonEncode(responsePayload), 200);
      });

      final service = PlateRecognizerService(client: mockClient);
      final result = await service.recognizePlate(testFile);

      expect(result, isNotNull);
      expect(result!.plate, equals('7XYZ890'));
      expect(result.state, equals('US-CA'));
      expect(result.score, equals(0.92));
    });

    test('handles empty results array gracefully', () async {
      final mockClient = MockClient((request) async {
        final responsePayload = {
          "processing_time": 30.0,
          "results": []
        };
        return http.Response(jsonEncode(responsePayload), 200);
      });

      final service = PlateRecognizerService(client: mockClient);
      final result = await service.recognizePlate(testFile);

      expect(result, isNull);
    });

    test('handles API HTTP errors gracefully', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Unauthorized', 401);
      });

      final service = PlateRecognizerService(client: mockClient);
      final result = await service.recognizePlate(testFile);

      expect(result, isNull);
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/config/api_config.dart';

class PlateRecognizerResult {
  final String plate;
  final String? state;
  final double? score;
  final Map<String, dynamic>? rawResponse;

  PlateRecognizerResult({
    required this.plate,
    this.state,
    this.score,
    this.rawResponse,
  });

  @override
  String toString() =>
      'PlateRecognizerResult(plate: $plate, state: $state, score: $score)';
}

class PlateRecognizerService {
  final http.Client _client;

  PlateRecognizerService({http.Client? client})
      : _client = client ?? http.Client();

  /// Sends a multipart HTTP POST request to Plate Recognizer Snapshot Cloud service
  /// using in-memory compressed image bytes directly.
  ///
  /// Headers:
  /// - Authorization: Token ${ApiConfig.plateRecognizerToken}
  ///
  /// Multipart Body:
  /// - upload: The compressed image bytes
  /// - config: JSON string `{"mode":"fast", "mmc":false, "direction":false}`
  Future<PlateRecognizerResult?> recognizePlateBytes(
    Uint8List imageBytes, {
    String filename = 'plate.jpg',
  }) async {
    try {
      if (imageBytes.isEmpty) {
        debugPrint('[PlateRecognizerService] Image bytes are empty.');
        return null;
      }

      final uri = Uri.parse(ApiConfig.plateRecognizerUrl);
      final request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] =
          'Token ${ApiConfig.plateRecognizerToken}';

      request.fields['config'] = jsonEncode({
        "mode": "fast",
        "mmc": false,
        "direction": false,
      });

      request.files.add(http.MultipartFile.fromBytes(
        'upload',
        imageBytes,
        filename: filename,
        contentType: MediaType('image', 'jpeg'),
      ));

      final streamedResponse = await _client.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decodedJson = jsonDecode(response.body);
        if (decodedJson is! Map<String, dynamic>) {
          debugPrint(
              '[PlateRecognizerService] Unexpected response format: ${response.body}');
          return null;
        }

        final results = decodedJson['results'] as List<dynamic>?;
        if (results == null || results.isEmpty) {
          debugPrint('[API Result] Plate: , State: null');
          return null;
        }

        final firstResult = results[0] as Map<String, dynamic>;
        final String rawPlate = (firstResult['plate'] ?? '').toString();
        final String plate = rawPlate.toUpperCase().trim();

        String? state;
        final region = firstResult['region'];
        if (region is Map<String, dynamic>) {
          final rawCode = region['code']?.toString() ?? '';
          if (rawCode.isNotEmpty) {
            state = rawCode.toUpperCase();
          }
        } else if (region is String && region.isNotEmpty) {
          state = region.toUpperCase();
        }

        final double? score = firstResult['score'] != null
            ? (firstResult['score'] as num).toDouble()
            : null;

        debugPrint('[API Result] Plate: $plate, State: $state');

        return PlateRecognizerResult(
          plate: plate,
          state: state,
          score: score,
          rawResponse: decodedJson,
        );
      } else {
        debugPrint(
            '[PlateRecognizerService] HTTP ${response.statusCode} error: ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint('[PlateRecognizerService] Error: $e\n$stackTrace');
      return null;
    }
  }

  /// Sends a multipart HTTP POST request to Plate Recognizer Snapshot Cloud service using a File.
  Future<PlateRecognizerResult?> recognizePlate(File imageFile) async {
    try {
      if (!imageFile.existsSync()) {
        debugPrint(
            '[PlateRecognizerService] File does not exist: ${imageFile.path}');
        return null;
      }
      final bytes = await imageFile.readAsBytes();
      final filename = imageFile.uri.pathSegments.isNotEmpty
          ? imageFile.uri.pathSegments.last
          : 'upload.jpg';
      return await recognizePlateBytes(bytes, filename: filename);
    } catch (e, stackTrace) {
      debugPrint('[PlateRecognizerService] Error reading file: $e\n$stackTrace');
      return null;
    }
  }
}

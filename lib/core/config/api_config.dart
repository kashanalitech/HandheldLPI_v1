import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static String get baseUrl {
    final url = dotenv.isInitialized
        ? (dotenv.env['BASE_URL'] ?? 'https://api.izcloud.com')
        : 'https://api.izcloud.com';
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static String get plateRecognizerToken =>
      dotenv.isInitialized ? (dotenv.env['PLATE_RECOGNIZER_TOKEN'] ?? '') : '';

  static String get loginUrl => '$baseUrl/api/TokenAuth/Authenticate';

  static String get facilitiesListUrl => '$baseUrl/facilities/list';

  static String get facilityConfigUrl => '$baseUrl/facilities/config';

  static String get scanUploadUrl => '$baseUrl/inexapi/scan/upload';

  static String get plateRecognizerUrl =>
      dotenv.isInitialized
          ? (dotenv.env['PLATE_RECOGNIZER_URL'] ??
              'https://api.platerecognizer.com/v1/plate-reader/')
          : 'https://api.platerecognizer.com/v1/plate-reader/';
}

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hlpi/core/config/api_config.dart';

void main() {
  group('ApiConfig Tests', () {
    test('dynamically reads values from dotenv when initialized', () async {
      dotenv.testLoad(fileInput: '''
BASE_URL=https://api.izcloud.com
PLATE_RECOGNIZER_TOKEN=ae1147afa178966ea6ebdf5b2f1b4366aa361a5
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');

      expect(ApiConfig.baseUrl, equals('https://api.izcloud.com'));
      expect(
        ApiConfig.plateRecognizerToken,
        equals('ae1147afa178966ea6ebdf5b2f1b4366aa361a5'),
      );
      expect(
        ApiConfig.loginUrl,
        equals('https://api.izcloud.com/api/TokenAuth/Authenticate'),
      );
      expect(
        ApiConfig.facilitiesListUrl,
        equals('https://api.izcloud.com/facilities/list'),
      );
      expect(
        ApiConfig.facilityConfigUrl,
        equals('https://api.izcloud.com/facilities/config'),
      );
      expect(
        ApiConfig.scanUploadUrl,
        equals('https://api.izcloud.com/scan/upload'),
      );
      expect(
        ApiConfig.plateRecognizerUrl,
        equals('https://api.platerecognizer.com/v1/plate-reader/'),
      );
    });

    test('dynamically updates endpoints when BASE_URL or token changes', () async {
      dotenv.testLoad(fileInput: '''
BASE_URL=https://custom-staging.izcloud.com
PLATE_RECOGNIZER_TOKEN=custom_token_12345
''');

      expect(ApiConfig.baseUrl, equals('https://custom-staging.izcloud.com'));
      expect(ApiConfig.plateRecognizerToken, equals('custom_token_12345'));
      expect(
        ApiConfig.loginUrl,
        equals('https://custom-staging.izcloud.com/api/TokenAuth/Authenticate'),
      );
      expect(
        ApiConfig.facilitiesListUrl,
        equals('https://custom-staging.izcloud.com/facilities/list'),
      );
      expect(
        ApiConfig.facilityConfigUrl,
        equals('https://custom-staging.izcloud.com/facilities/config'),
      );
      expect(
        ApiConfig.scanUploadUrl,
        equals('https://custom-staging.izcloud.com/scan/upload'),
      );
      expect(
        ApiConfig.plateRecognizerUrl,
        equals('https://api.platerecognizer.com/v1/plate-reader/'),
      );
    });

    test('handles trailing slashes in BASE_URL properly', () async {
      dotenv.testLoad(fileInput: '''
BASE_URL=https://api.izcloud.com/
''');

      expect(ApiConfig.baseUrl, equals('https://api.izcloud.com'));
      expect(
        ApiConfig.loginUrl,
        equals('https://api.izcloud.com/api/TokenAuth/Authenticate'),
      );
      expect(
        ApiConfig.facilitiesListUrl,
        equals('https://api.izcloud.com/facilities/list'),
      );
    });
  });
}

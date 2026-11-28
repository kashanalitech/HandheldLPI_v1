import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hlpi/core/config/api_config.dart';
import 'package:hlpi/data/database/shared_preference/UserPreference.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockHttpAdapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions options) handler;

  MockHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.testLoad(fileInput: '''
BASE_URL=https://sia.iz-cloud.com:39443
PLATE_RECOGNIZER_TOKEN=ae1147afa178966ea6ebdf5b2f1b4366aa361a5
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiService Login and Authentication Tests', () {
    test('login sends POST request to ApiConfig.loginUrl and stores Bearer token', () async {
      RequestOptions? capturedOptions;
      String? debugPrintMessage;

      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        debugPrintMessage = message;
      };

      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        capturedOptions = options;
        final responseData = {
          "result": {
            "accessToken": "mock_access_token_abc_123",
            "encryptedAccessToken": "enc_123",
            "expireInSeconds": 86400,
            "userId": 42
          },
          "success": true
        };
        return ResponseBody.fromString(
          jsonEncode(responseData),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);

      final token = await apiService.login('testuser@izcloud.com', 'secretPassword');

      expect(token, equals('mock_access_token_abc_123'));
      expect(capturedOptions, isNotNull);
      expect(capturedOptions!.uri.toString(), equals(ApiConfig.loginUrl));
      expect(capturedOptions!.method, equals('POST'));

      // Check that token was stored in SharedPreferences / UserPreference
      final savedToken = await UserPreference.getString(UserPreference.keyToken);
      expect(savedToken, equals('mock_access_token_abc_123'));

      final isLogged = await UserPreference.getBool(UserPreference.keyIsLoggedIn);
      expect(isLogged, isTrue);

      // Verify debugPrint message
      expect(
        debugPrintMessage,
        equals('--- IZCloud Authentication Successful. Token Saved. ---'),
      );

      debugPrint = originalDebugPrint;
    });

    test('authenticate delegates to login', () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return ResponseBody.fromString(
          jsonEncode({
            "result": {"accessToken": "token_from_authenticate"}
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);
      final token = await apiService.authenticate('user@izcloud.com', 'password', 14);

      expect(token, equals('token_from_authenticate'));
      final savedToken = await UserPreference.getString(UserPreference.keyToken);
      expect(savedToken, equals('token_from_authenticate'));
    });

    test('interceptor automatically adds Authorization: Bearer <token> and Content-Type: application/json to outgoing requests', () async {
      // Pre-save token into UserPreference
      await UserPreference.saveString(
        UserPreference.keyToken,
        'saved_bearer_token_xyz',
      );

      RequestOptions? interceptedOptions;
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        interceptedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({"data": "ok"}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);

      await apiService.client.get('https://api.izcloud.com/facilities/list');

      expect(interceptedOptions, isNotNull);
      expect(
        interceptedOptions!.headers['Authorization'],
        equals('Bearer saved_bearer_token_xyz'),
      );
      expect(
        interceptedOptions!.headers['Content-Type'],
        equals('application/json'),
      );
    });

    test('getAuthenticatedHeaders helper returns Authorization and Content-Type', () async {
      await UserPreference.saveString(
        UserPreference.keyToken,
        'helper_test_token',
      );

      final apiService = ApiService();
      final headers = await apiService.getAuthenticatedHeaders();

      expect(headers['Authorization'], equals('Bearer helper_test_token'));
      expect(headers['Content-Type'], equals('application/json'));
    });
  });
}

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import '../database/shared_preference/UserPreference.dart';
import '../models/parking_config_model.dart';
import 'BaseApiServices.dart';

class ApiService extends BaseApiServices {
  final Dio _dio = Dio();

  // final String baseUrl = 'http://demo.iz-cloud.com:8753';
  // final String baseUrl = 'http://mobile.test.iz-cloud.com:40301';
  // final String baseUrl = 'https://sia.iz-cloud.com:39443';
  static String baseUrl = "";

  ApiService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          print("⏩ DIO REQUEST → ${options.method} ${options.uri}");
          print("Headers: ${options.headers}");
          print("Data: ${options.data}");
          return handler.next(options);
        },
        onResponse: (response, handler) {
          print("✅ DIO RESPONSE ← ${response.statusCode} ${response.requestOptions.uri}");
          print("Response Data: ${response.data}");
          return handler.next(response);
        },
        onError: (error, handler) {
          print("❌ DIO ERROR ← ${error.response?.statusCode}");
          print("Error Data: ${error.response?.data}");
          return handler.next(error);
        },
      ),
    );
  }

  @override
  Future<String> authenticate(String email, String password, int tenantId) async {
    final url = '$baseUrl/api/TokenAuth/Authenticate';
    final data = {
      "userNameOrEmailAddress": email,
      "password": password,
    };

    final headers = {
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
      "Abp.TenantId": tenantId.toString(),
    };

    try {
      final response = await _dio.post(
        url,
        data: jsonEncode(data),
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        return response.data['result']['accessToken'];
      } else {
        throw Exception('Failed to authenticate');
      }
    } catch (e) {
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData != null && responseData is Map<String, dynamic>) {
          final errorMessage =
              responseData['error']?['message'] ?? 'Unknown error occurred';
          throw Exception('$errorMessage');
        }
        if(responseData==null){
          throw Exception('Server not connecting - Please check your server or enter correct BASE URL');
        }
      }
      throw Exception('Error occurred while authenticating: ${e.toString()}');
    }
  }

  @override
  Future<List<ParkingConfigModel>> fetchParkingConfig() async {
    final url = '$baseUrl/inexapi/facilities/config';
    String? token = await UserPreference.getString(UserPreference.keyToken);

    final headers = {
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
      "Authorization": "Bearer $token",
    };

    try {
      final response = await _dio.get(
        url,
        options: Options(headers: headers, responseType: ResponseType.plain),
      );

      if (response.statusCode == 200) {
        String rawJson = response.data.toString();

        // Step 1: Remove malformed parts (e.g., stray commas between JSON objects)
        rawJson = rawJson.replaceAll(RegExp(r'},\s*,\s*{'), '},{');

        // Step 2: Remove any leading/trailing commas or null entries
        rawJson = rawJson.replaceAll(RegExp(r',\s*null\s*,?'), '');
        rawJson = rawJson.replaceAll(RegExp(r'\[\s*,\s*'), '[');
        rawJson = rawJson.replaceAll(RegExp(r',\s*\]'), ']');

        // Step 3: Parse safely
        final List<dynamic> data = jsonDecode(rawJson);

        // Filter out null/empty items
        final validItems = data.whereType<Map<String, dynamic>>().toList();

        return validItems.map((json) => ParkingConfigModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load parking config');
      }
    } catch (e) {
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData != null && responseData is Map<String, dynamic>) {
          var errorMessage = responseData['error']?['message'] ?? 'Unknown error occurred';
          if (responseData['error']?['code'] == 401) {
            errorMessage = "logout";
          }
          throw Exception(errorMessage);
        }
      } else if (e is FormatException) {
        print('Format exception: ${e.message}');
        throw Exception('Data format error. Please contact admin.');
      }

      throw Exception('Error loading parking config: ${e.toString()}');
    }
  }


  @override
  Future<List<ParkingConfigModel>> fetchParkingConfigModel(String id) async {
    // final url = 'http://demo.iz-cloud.com:8753/facilities/config?facility_id=${id}';
    final url = '$baseUrl/inexapi/facilities/config?facility_id=${id}';
    String? token = await UserPreference.getString(UserPreference.keyToken);

    final headers = {
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
      "Authorization": "Bearer $token",
      // "Abp.TenantId": '-1',
    };

    try {
      final response = await _dio.get(
        url,
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        // Ensure the data is cast as List<dynamic>
        var data = response.data as List<dynamic>;

        // Map each dynamic object to ParkingConfigModel
        return data
            .map((json) =>
                ParkingConfigModel.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load parking config');
      }
    } catch (e) {
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData != null && responseData is Map<String, dynamic>) {
          var errorMessage =
              responseData['error']?['message'] ?? 'Unknown error occurred';

          if(responseData['error']?['code']==401){
            errorMessage = "logout";
          }
          print('$errorMessage');
          throw Exception('$errorMessage');
        }
      }
      throw Exception('Error loading parking config: ${e.toString()}');
    }
  }

  @override
  Future<http.Response> saveScanData(Map<String, dynamic> scanData) async {
    final url = Uri.parse('$baseUrl/inexapi/scan/upload');
    String? token = await UserPreference.getString(UserPreference.keyToken);
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
    };

    try {
      print("⏩ HTTP REQUEST → POST $url");
      print("Headers: $headers");
      print("Body: ${jsonEncode(scanData)}");

      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(scanData),
      );

      print("✅ HTTP RESPONSE ← ${response.statusCode}");
      print("Response Body: ${response.body}");

      return response;
    } catch (e) {
      print("❌ HTTP ERROR: $e");
      rethrow;
    }
  }

  @override
  Future getApi(String url) {
    throw UnimplementedError();
  }

  @override
  Future postApi(data, String url) {
    throw UnimplementedError();
  }
}

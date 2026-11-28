import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../core/config/api_config.dart';
import '../database/shared_preference/UserPreference.dart';
import '../models/parking_config_model.dart';
import 'BaseApiServices.dart';

class ApiService extends BaseApiServices {
  final Dio _dio;

  // final String baseUrl = 'http://demo.iz-cloud.com:8753';
  // final String baseUrl = 'http://mobile.test.iz-cloud.com:40301';
  // final String baseUrl = 'https://sia.iz-cloud.com:39443';
  static String _baseUrl = "";
  static String get baseUrl {
    if (_baseUrl.isEmpty || _baseUrl.contains('api.izcloud.com')) {
      return ApiConfig.baseUrl.isNotEmpty &&
              !ApiConfig.baseUrl.contains('api.izcloud.com')
          ? ApiConfig.baseUrl
          // : "http://mobile.test.iz-cloud.com:40301";
          : "https://devinventory.iz-cloud.com:39443";
    }
    return _baseUrl;
  }
  static set baseUrl(String value) {
    var v = value.trim();
    while (v.endsWith('/')) {
      v = v.substring(0, v.length - 1);
    }
    _baseUrl = v;
  }

  ApiService({Dio? dio}) : _dio = dio ?? Dio() {
    _dio.interceptors.add(createAuthInterceptor());
  }

  Dio get client => _dio;

  /// HTTP client interceptor that automatically adds Authorization: Bearer <token>
  /// and Content-Type: application/json to every API request header.
  InterceptorsWrapper createAuthInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Automatically add Content-Type: application/json if not already provided
        final hasContentType = options.headers.keys
            .any((key) => key.toLowerCase() == 'content-type');
        if (!hasContentType) {
          options.headers['Content-Type'] = 'application/json';
        }

        final hasAccept = options.headers.keys
            .any((key) => key.toLowerCase() == 'accept');
        if (!hasAccept) {
          options.headers['Accept'] = 'application/json';
        }

        // Automatically add Authorization: Bearer <token> if not already provided
        // and if not targeting the authentication/login endpoint
        final isAuthEndpoint =
            options.path.contains('/api/TokenAuth/Authenticate');
        final hasAuthHeader = options.headers.keys
            .any((key) => key.toLowerCase() == 'authorization');

        if (!isAuthEndpoint && !hasAuthHeader) {
          final token =
              await UserPreference.getString(UserPreference.keyToken);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }

        debugPrint("⏩ DIO REQUEST → ${options.method} ${options.uri}");
        debugPrint("Headers: ${options.headers}");
        debugPrint("Data: ${options.data}");
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint("✅ DIO RESPONSE ← ${response.statusCode} ${response.requestOptions.uri}");
        // debugPrint("Response Data: ${response.data}");
        return handler.next(response);
      },
      onError: (error, handler) {
        debugPrint("❌ DIO ERROR ← ${error.response?.statusCode}");
        debugPrint("Error Data: ${error.response?.data}");
        return handler.next(error);
      },
    );
  }

  /// HTTP client wrapper method that automatically generates headers containing
  /// Authorization: Bearer <token> and Content-Type: application/json.
  Future<Map<String, String>> getAuthenticatedHeaders([
    Map<String, String>? extraHeaders,
  ]) async {
    String? token = await UserPreference.getString(UserPreference.keyToken);
    if (token == null || token.isEmpty) {
      token = await UserPreference.getString('accessToken');
    }
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }
    return headers;
  }

  /// HTTP client wrapper method to execute authenticated requests using Dio.
  Future<Response<T>> authenticatedRequest<T>(
    String url, {
    String method = 'GET',
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final opt = options ?? Options();
    opt.method = method;
    return _dio.request<T>(
      url,
      data: data,
      queryParameters: queryParameters,
      options: opt,
      cancelToken: cancelToken,
    );
  }

  @override
  Future<String> login(String email, String password, {int? tenantId}) async {
    final effectiveBase = baseUrl.isNotEmpty ? baseUrl : ApiConfig.baseUrl;
    final cleanBase = effectiveBase.endsWith('/')
        ? effectiveBase.substring(0, effectiveBase.length - 1)
        : effectiveBase;
    final url = cleanBase.isNotEmpty
        ? '$cleanBase/api/TokenAuth/Authenticate'
        : ApiConfig.loginUrl;
    final savedTenant =
        await UserPreference.getString(UserPreference.keyTenantId);
    final effectiveTenantId = tenantId ??
        ((savedTenant != null && savedTenant.isNotEmpty)
            ? (int.tryParse(savedTenant) ?? 14)
            : 14);

    final data = {
      "userNameOrEmailAddress": email.trim(),
      "password": password,
    };

    final headers = {
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
      "Content-Type": "application/json",
      if (effectiveTenantId > 0) "Abp.TenantId": effectiveTenantId.toString(),
    };

    try {
      final response = await _dio.post(
        url,
        data: jsonEncode(data),
        options: Options(
          headers: headers,
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

      dynamic resData = response.data;
      if (resData is String) {
        try {
          resData = jsonDecode(resData);
        } catch (_) {}
      }

      if (response.statusCode == 200) {
        if (resData is Map<String, dynamic>) {
          String? token;
          if (resData['result'] is Map<String, dynamic>) {
            final resultMap = resData['result'] as Map<String, dynamic>;
            token = resultMap['accessToken']?.toString() ??
                resultMap['token']?.toString() ??
                resultMap['bearerToken']?.toString();
          } else if (resData['result'] is String) {
            token = resData['result'].toString();
          }
          token ??= resData['accessToken']?.toString() ??
              resData['token']?.toString() ??
              resData['bearerToken']?.toString();

          if (token != null && token.isNotEmpty) {
            // Store Bearer token securely in SharedPreferences via UserPreference
            await UserPreference.saveString(UserPreference.keyToken, token);
            await UserPreference.saveString(
                UserPreference.keyUsername, email.trim());
            await UserPreference.saveBool(UserPreference.keyIsLoggedIn, true);

            debugPrint('--- IZCloud Authentication Successful. Token Saved. ---');
            return token;
          }

          if (resData['error'] != null) {
            final errorMsg = resData['error']?['details'] ??
                resData['error']?['message'] ??
                'Authentication failed';
            throw Exception(errorMsg.toString());
          }
        }
        throw Exception('Token was not found in server response.');
      } else {
        throw Exception('Failed to authenticate (HTTP ${response.statusCode})');
      }
    } catch (e) {
      if (e is DioException) {
        dynamic responseData = e.response?.data;
        if (responseData is String) {
          try {
            responseData = jsonDecode(responseData);
          } catch (_) {}
        }
        if (responseData != null && responseData is Map<String, dynamic>) {
          final errorMessage = responseData['error']?['details'] ??
              responseData['error']?['message'] ??
              responseData['message'];
          if (errorMessage != null && errorMessage.toString().isNotEmpty) {
            throw Exception(errorMessage.toString());
          }
        }
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          throw Exception(
              'Connection timed out. Please check your network and server URL.');
        }
        if (e.type == DioExceptionType.connectionError || e.response == null) {
          throw Exception(
              'Server not connecting - Please check your server or enter correct BASE URL');
        }
      }
      rethrow;
    }
  }

  @override
  Future<String> authenticate(
      String email, String password, int tenantId) async {
    return login(email, password, tenantId: tenantId);
  }


  @override
  Future<List<ParkingConfigModel>> fetchParkingConfig() async {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final url = '$cleanBase/inexapi/facilities/list';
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
        String rawJson = response.data.toString().trim();

        // Step 1: Remove malformed parts (e.g., stray commas between JSON objects)
        rawJson = rawJson.replaceAll(RegExp(r'},\s*,\s*{'), '},{');

        // Step 2: Remove any leading/trailing commas or null entries
        rawJson = rawJson.replaceAll(RegExp(r',\s*null\s*,?'), '');
        rawJson = rawJson.replaceAll(RegExp(r'\[\s*,\s*'), '[');
        rawJson = rawJson.replaceAll(RegExp(r',\s*\]'), ']');

        // Step 3: Parse safely
        final dynamic decoded = jsonDecode(rawJson);

        List<dynamic> itemsList = [];
        if (decoded is List) {
          itemsList = decoded;
        } else if (decoded is Map<String, dynamic>) {
          if (decoded['result'] is List) {
            itemsList = decoded['result'] as List<dynamic>;
          } else if (decoded['data'] is List) {
            itemsList = decoded['data'] as List<dynamic>;
          } else if (decoded['facilities'] is List) {
            itemsList = decoded['facilities'] as List<dynamic>;
          } else {
            itemsList = [decoded];
          }
        }

        // Filter out null/empty items and parse
        final validItems = itemsList
            .where((item) => item is Map)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        final facilities = validItems.map((json) {
          final f = ParkingConfigModel.fromJson(json);
          // If facility has no nested lots, treat facility itself as the active lot
          if (f.lots.isEmpty && f.facility_id != null && f.facility_id!.isNotEmpty) {
            return ParkingConfigModel(
              facility_id: f.facility_id,
              facility_name: f.facility_name,
              facility_desc: f.facility_desc,
              lots: [
                ParkingLot(
                  lot_id: f.facility_id,
                  lot_name: f.facility_name ?? 'Lot',
                ),
              ],
            );
          }
          return f;
        }).toList();

        debugPrint('✅ [ApiService] Loaded ${facilities.length} real facilities/lots from API:');
        for (var f in facilities) {
          debugPrint('   🏢 Facility: "${f.facility_name}" (ID: ${f.facility_id}) with ${f.lots.length} lots:');
          for (var l in f.lots) {
            debugPrint('      🅿️ Lot: "${l.lot_name}" (ID: ${l.lot_id})');
          }
        }
        return facilities;
      } else {
        throw Exception('Failed to load parking config: HTTP ${response.statusCode}');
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
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final url = '$cleanBase/inexapi/facilities/config?facility_id=$id';
    String? token = await UserPreference.getString(UserPreference.keyToken);

    final headers = {
      "Accept": "application/json",
      "Accept-Charset": "utf-8",
      "Authorization": "Bearer $token",
    };

    try {
      final response = await _dio.get(
        url,
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        dynamic responseData = response.data;
        if (responseData is String) {
          try {
            responseData = jsonDecode(responseData);
          } catch (_) {}
        }

        List<dynamic> itemsList = [];
        if (responseData is List) {
          itemsList = responseData;
        } else if (responseData is Map<String, dynamic>) {
          if (responseData['result'] is List) {
            itemsList = responseData['result'] as List<dynamic>;
          } else if (responseData['data'] is List) {
            itemsList = responseData['data'] as List<dynamic>;
          } else {
            itemsList = [responseData];
          }
        }

        final validItems = itemsList.whereType<Map<String, dynamic>>().toList();
        return validItems.map((json) {
          final f = ParkingConfigModel.fromJson(json);
          if (f.lots.isEmpty && f.facility_id != null && f.facility_id!.isNotEmpty) {
            return ParkingConfigModel(
              facility_id: f.facility_id,
              facility_name: f.facility_name,
              facility_desc: f.facility_desc,
              lots: [
                ParkingLot(
                  lot_id: f.facility_id,
                  lot_name: f.facility_name ?? 'Lot',
                ),
              ],
            );
          }
          return f;
        }).toList();
      } else {
        throw Exception('Failed to load parking config: HTTP ${response.statusCode}');
      }
    } catch (e) {
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData != null && responseData is Map<String, dynamic>) {
          var errorMessage =
              responseData['error']?['message'] ?? 'Unknown error occurred';

          if (responseData['error']?['code'] == 401) {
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
    final headers = await getAuthenticatedHeaders({
      "Accept-Charset": "utf-8",
    });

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

  /// Encodes an image file to base64 asynchronously using a worker isolate to prevent UI thread stutter
  static Future<String?> encodeImageToBase64Async(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) return null;
    try {
      final file = File(filePath);
      if (!file.existsSync()) return null;
      return await compute(_encodeImageFileToBase64, filePath);
    } catch (e) {
      debugPrint('[ApiService] Isolate base64 encode fallback: $e');
      try {
        final file = File(filePath);
        if (file.existsSync()) {
          final bytes = await file.readAsBytes();
          return base64Encode(bytes);
        }
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<dynamic> uploadScanRecord({
    required String plateNumber,
    required String state,
    required String lotId,
    String? lotName,
    String? facilityId,
    double? latitude,
    double? longitude,
    String? timestamp,
    String? imagePath,
    String? vehicleImagePath,
  }) async {
    final nowIso = timestamp ?? DateTime.now().toUtc().toIso8601String();
    final effectiveFacilityId = (facilityId != null && facilityId.isNotEmpty)
        ? facilityId
        : lotId;
    final effectiveLotName = (lotName != null && lotName.isNotEmpty) ? lotName : lotId;

    final base64Cropped = await encodeImageToBase64Async(imagePath);
    final base64Vehicle = await encodeImageToBase64Async(vehicleImagePath);

    final scanGuid = const Uuid().v4();
    final vehicleGuid = const Uuid().v4();

    // Prepare complete record payload matching IZCloud backend schema
    final payload = {
      "scan_guid": scanGuid,
      "start_timestamp": nowIso,
      "end_timestamp": nowIso,
      "facility_id": effectiveFacilityId,
      "lot_id": lotId,
      "lot_name": effectiveLotName,
      "scan_finished": false,
      "vehicles_data": [
        {
          "guid": vehicleGuid,
          "timestamp": nowIso,
          "plate_number": plateNumber,
          "plate_state": state,
          "latitude": latitude,
          "longitude": longitude,
          "cropped_image": base64Cropped,
          "vehicle_image": base64Vehicle,
        }
      ],
    };

    String? token = await UserPreference.getString(UserPreference.keyToken);
    final headers = {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };

    final primaryUrl = ApiConfig.scanUploadUrl;
    dynamic responseData;
    int? statusCode;

    try {
      debugPrint('⏩ [ApiService] Uploading scan record to: $primaryUrl');
      final response = await _dio.post(
        primaryUrl,
        data: payload,
        options: Options(
          headers: headers,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      statusCode = response.statusCode;
      responseData = response.data;

      // Handle server redirect (302) or 404 or HTML response by trying inexapi/scan/upload fallback
      final isHtml = responseData is String &&
          (responseData.contains('<html') || responseData.contains('<head'));
      if (statusCode == 302 || statusCode == 404 || isHtml) {
        final cleanBase = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl;
        final fallbackUrl = '$cleanBase/inexapi/scan/upload';
        debugPrint('⏩ [ApiService] Retrying scan upload at fallback URL: $fallbackUrl');

        final fallbackRes = await _dio.post(
          fallbackUrl,
          data: payload,
          options: Options(
            headers: headers,
            validateStatus: (status) => status != null && status < 500,
          ),
        );
        statusCode = fallbackRes.statusCode;
        responseData = fallbackRes.data;
      }
    } catch (e) {
      debugPrint('⚠️ [ApiService] Primary endpoint failed ($e), trying inexapi fallback...');
      final cleanBase = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;
      final fallbackUrl = '$cleanBase/inexapi/scan/upload';

      final fallbackRes = await _dio.post(
        fallbackUrl,
        data: payload,
        options: Options(
          headers: headers,
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      statusCode = fallbackRes.statusCode;
      responseData = fallbackRes.data;
    }


    if (statusCode == 200 || statusCode == 201) {
      debugPrint('--- SCAN DATA UPLOADED TO IZCLOUD: $plateNumber ---');
      return responseData;
    } else {
      final isFinalHtml = responseData is String &&
          (responseData.contains('<html') || responseData.contains('<head'));
      if (isFinalHtml) {
        debugPrint('⚠️ [ApiService] HTML response received instead of JSON for scan upload.');
        throw Exception('Failed to upload scan: Server returned HTML error page (HTTP $statusCode).');
      }
      throw Exception('Failed to upload scan: HTTP $statusCode - $responseData');
    }
  }

  Future<List<Map<String, dynamic>>> fetchScansForLot(String facilityId, {String? lotName}) async {
    final   cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;

    final headers = await getAuthenticatedHeaders();

    final url = '$cleanBase/inexapi/scan/list';
    List<dynamic> rawList = [];

    try {
      final lotNameDisplay = lotName != null && lotName.isNotEmpty ? lotName : 'Unknown';
      debugPrint('⏩ [ApiService] Fetching scans for lot: $lotNameDisplay (ID: $facilityId) from $url');
      final response = await _dio.get(
        url,
        queryParameters: {
          'facility_id': facilityId,
          'lot_id': facilityId,
        },
        options: Options(
          headers: headers,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode == 200) {
        final dynamic data = response.data;
        
        // Return early if HTML response
        if (data is String && (data.contains('<html') || data.contains('<head'))) {
           debugPrint('⚠️ [ApiService] HTML response received instead of JSON for lot $facilityId');
        } else {
          dynamic decoded = data;
          if (decoded is String) {
            try {
              decoded = jsonDecode(decoded);
            } catch (_) {}
          }

          if (decoded is List) {
            rawList = decoded;
          } else if (decoded is Map<String, dynamic>) {
            if (decoded['result'] is List) {
              rawList = decoded['result'] as List<dynamic>;
            } else if (decoded['result'] is Map &&
                (decoded['result'] as Map)['items'] is List) {
              rawList = (decoded['result'] as Map)['items'] as List<dynamic>;
            } else if (decoded['data'] is List) {
              rawList = decoded['data'] as List<dynamic>;
            } else if (decoded['data'] is Map &&
                (decoded['data'] as Map)['items'] is List) {
              rawList = (decoded['data'] as Map)['items'] as List<dynamic>;
            } else if (decoded['items'] is List) {
              rawList = decoded['items'] as List<dynamic>;
            } else if (decoded['scans'] is List) {
              rawList = decoded['scans'] as List<dynamic>;
            } else if (decoded['vehicles'] is List) {
              rawList = decoded['vehicles'] as List<dynamic>;
            } else if (decoded['vehicles_data'] is List) {
              rawList = decoded['vehicles_data'] as List<dynamic>;
            } else if (decoded.containsKey('plateNumber') ||
                decoded.containsKey('plate_number')) {
              rawList = [decoded];
            }
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ [ApiService] Error fetching scans from $url: $e');
    }

    // Flatten any nested ScanObjects with vehicles_data
    final List<Map<String, dynamic>> records = [];
    for (final item in rawList) {
      if (item is Map) {
        final mapItem = Map<String, dynamic>.from(item);
        if (mapItem['vehicles_data'] is List &&
            (mapItem['vehicles_data'] as List).isNotEmpty) {
          final vList = mapItem['vehicles_data'] as List;
          for (final v in vList) {
            if (v is Map) {
              final vMap = Map<String, dynamic>.from(v);
              vMap['facilityId'] ??=
                  mapItem['facility_id'] ?? mapItem['facilityId'];
              vMap['lotId'] ??= mapItem['lot_id'] ?? mapItem['lotId'];
              vMap['timeStamp'] ??=
                  mapItem['start_timestamp'] ?? mapItem['timestamp'];
              records.add(vMap);
            }
          }
        } else if (mapItem['vehicles'] is List &&
            (mapItem['vehicles'] as List).isNotEmpty) {
          final vList = mapItem['vehicles'] as List;
          for (final v in vList) {
            if (v is Map) {
              records.add(Map<String, dynamic>.from(v));
            }
          }
        } else {
          records.add(mapItem);
        }
      }
    }

    return records;
  }

  @override
  Future<dynamic> getApi(String url) async {
    try {
      final response = await _dio.get(url);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<dynamic> postApi(dynamic data, String url) async {
    try {
      final response = await _dio.post(url, data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }
}

/// Top-level worker function executed inside background isolate via compute()
String? _encodeImageFileToBase64(String filePath) {
  try {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final bytes = file.readAsBytesSync();
    return base64Encode(bytes);
  } catch (_) {
    return null;
  }
}




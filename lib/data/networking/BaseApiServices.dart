  import 'package:http/http.dart' as http;

import '../models/parking_config_model.dart';

abstract class BaseApiServices {
  Future<dynamic> getApi(String url);

  Future<dynamic> postApi(dynamic data, String url);

  Future<dynamic> authenticate(String email, String password, int tenantId);
  Future<String> login(String email, String password, {int? tenantId});
  Future<List<ParkingConfigModel>> fetchParkingConfig();

  Future<List<ParkingConfigModel>> fetchParkingConfigModel(String id);

  Future<http.Response> saveScanData(Map<String, dynamic> scanData);

// Future<dynamic> getPutApiResponse(String url, dynamic data);

// Future<dynamic> getDeleteApiResponse(String url);
// Future<dynamic> getGetApiResponse(String url);
// Future<dynamic> getPostApiResponse(String url, dynamic data);

// Future<dynamic> getPostApiMultiPartResponse(String url, List<XFile> files);
}

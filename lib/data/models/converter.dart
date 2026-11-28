import 'dart:convert';
import 'package:floor/floor.dart';
import 'scan_object.dart';
import 'parking_config_model.dart';

class LotListConverter extends TypeConverter<List<ParkingLot>, String> {
  @override
  String encode(List<ParkingLot>? lots) {
    return jsonEncode(lots);
  }

  @override
  List<ParkingLot> decode(String? string) {
    if (string == null) {
      return [];
    }
    List<dynamic> jsonList = jsonDecode(string);
    return jsonList
        .map((json) => ParkingLot.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}

class VehiclesDataConverter extends TypeConverter<List<VehicleData>, String> {
  @override
  List<VehicleData> decode(String databaseValue) {
    final List<dynamic> decodedJson = jsonDecode(databaseValue);
    return decodedJson
        .map((e) => VehicleData.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  String encode(List<VehicleData> value) {
    final List<Map<String, dynamic>> encodedJson =
        value.map((e) => e.toJson()).toList();
    return jsonEncode(encodedJson);
  }
}

class LicensePlateCoordinatesConverter
    extends TypeConverter<LicensePlateCoordinates?, String?> {
  @override
  LicensePlateCoordinates? decode(String? databaseValue) {
    if (databaseValue == null) return null;
    final Map<String, dynamic> decodedJson = jsonDecode(databaseValue);
    return LicensePlateCoordinates.fromJson(decodedJson);
  }

  @override
  String? encode(LicensePlateCoordinates? value) {
    return value == null ? null : jsonEncode(value.toJson());
  }
}

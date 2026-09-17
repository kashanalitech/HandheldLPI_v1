import 'dart:convert';
import 'package:floor/floor.dart';
import 'scan_object.dart';
import 'parking_config_model.dart';

class LevelListConverter extends TypeConverter<List<Level>, String> {
  @override
  String encode(List<Level>? levels) {
    return jsonEncode(levels);
  }

  @override
  List<Level> decode(String? string) {
    if (string == null) {
      return [];
    }
    List<dynamic> jsonList = jsonDecode(string);
    return jsonList.map((json) => Level.fromJson(json as Map<String, dynamic>)).toList();
  }
}

class AreaListConverter extends TypeConverter<List<Area>, String> {
  @override
  String encode(List<Area>? areas) {
    return jsonEncode(areas);
  }

  @override
  List<Area> decode(String? string) {
    if (string == null) {
      return [];
    }
    List<dynamic> jsonList = jsonDecode(string);
    return jsonList.map((json) => Area.fromJson(json as Map<String, dynamic>)).toList();
  }
}

class RowListConverter extends TypeConverter<List<RowData>, String> {
  @override
  String encode(List<RowData>? rows) {
    return jsonEncode(rows);
  }

  @override
  List<RowData> decode(String? string) {
    if (string == null) {
      return [];
    }
    List<dynamic> jsonList = jsonDecode(string);
    return jsonList.map((json) => RowData.fromJson(json as Map<String, dynamic>)).toList();
  }
}

class SideConverter extends TypeConverter<Side?, String> {
  @override
  String encode(Side? Side) {
    return jsonEncode(Side?.toJson());
  }

  @override
  Side? decode(String? string) {
    if (string == null) {
      return null;
    }
    return Side.fromJson(jsonDecode(string) as Map<String, dynamic>);
  }
}

class VehiclesDataConverter extends TypeConverter<List<VehicleData>, String> {
  @override
  List<VehicleData> decode(String databaseValue) {
    final List<dynamic> decodedJson = jsonDecode(databaseValue);
    return decodedJson.map((e) => VehicleData.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  String encode(List<VehicleData> value) {
    final List<Map<String, dynamic>> encodedJson = value.map((e) => e.toJson()).toList();
    return jsonEncode(encodedJson);
  }
}
class LicensePlateCoordinatesConverter extends TypeConverter<LicensePlateCoordinates?, String?> {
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

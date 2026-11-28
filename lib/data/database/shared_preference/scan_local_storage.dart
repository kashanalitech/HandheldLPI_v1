import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/scan_object.dart';

class ScanLocalStorage {
  static const String _prefix = 'hlpi_saved_scans_';

  static String _buildKey(String user, String facilityId) {
    final cleanUser = user.trim().toLowerCase();
    final cleanFacility = facilityId.trim();
    if (cleanUser.isEmpty) {
      return '${_prefix}all_$cleanFacility';
    }
    return '${_prefix}${cleanUser}_$cleanFacility';
  }

  /// Persists a vehicle record for the given facility and user.
  static Future<void> saveVehicle({
    required String facilityId,
    required String user,
    required VehicleData vehicle,
  }) async {
    if (facilityId.isEmpty) return;
    try {
      final sp = await SharedPreferences.getInstance();

      final keys = {
        _buildKey(user, facilityId),
        _buildKey('', facilityId),
      };

      for (final key in keys) {
        final existingJson = sp.getString(key);
        List<dynamic> list = [];
        if (existingJson != null && existingJson.isNotEmpty) {
          try {
            final decoded = jsonDecode(existingJson);
            if (decoded is List) {
              list = decoded;
            }
          } catch (_) {}
        }

        // Check if vehicle already exists (by id or plate + timestamp)
        final existingIndex = list.indexWhere((item) {
          if (item is Map) {
            if (vehicle.id != null &&
                vehicle.id!.isNotEmpty &&
                item['id'] == vehicle.id) {
              return true;
            }
            if (item['plateNumber'] == vehicle.plateNumber &&
                item['timeStamp'] == vehicle.timeStamp) {
              return true;
            }
          }
          return false;
        });

        if (existingIndex >= 0) {
          list[existingIndex] = vehicle.toJson();
        } else {
          list.insert(0, vehicle.toJson());
        }

        await sp.setString(key, jsonEncode(list));
      }
    } catch (e) {
      debugPrint('⚠️ [ScanLocalStorage] Error saving vehicle: $e');
    }
  }

  /// Retrieves persisted vehicles for the given facility and user.
  static Future<List<VehicleData>> getVehicles({
    required String facilityId,
    required String user,
  }) async {
    if (facilityId.isEmpty) return [];
    try {
      final sp = await SharedPreferences.getInstance();
      final userKey = _buildKey(user, facilityId);
      final generalKey = _buildKey('', facilityId);

      String? rawJson = sp.getString(userKey);
      if (rawJson == null || rawJson.isEmpty) {
        rawJson = sp.getString(generalKey);
      }

      if (rawJson == null || rawJson.isEmpty) return [];

      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map((json) => VehicleData.fromJson(json))
            .where((v) => v.plateNumber != null && v.plateNumber!.isNotEmpty)
            .toList();
      }
    } catch (e) {
      debugPrint('⚠️ [ScanLocalStorage] Error reading vehicles: $e');
    }
    return [];
  }

  /// Deletes a vehicle record from local storage.
  static Future<void> deleteVehicle({
    required String facilityId,
    required String user,
    required VehicleData vehicle,
  }) async {
    if (facilityId.isEmpty) return;
    try {
      final sp = await SharedPreferences.getInstance();
      final keys = {
        _buildKey(user, facilityId),
        _buildKey('', facilityId),
      };

      for (final key in keys) {
        final existingJson = sp.getString(key);
        if (existingJson == null || existingJson.isEmpty) continue;

        final decoded = jsonDecode(existingJson);
        if (decoded is List) {
          decoded.removeWhere((item) {
            if (item is Map) {
              if (vehicle.id != null &&
                  vehicle.id!.isNotEmpty &&
                  item['id'] == vehicle.id) {
                return true;
              }
              if (item['plateNumber'] == vehicle.plateNumber &&
                  item['timeStamp'] == vehicle.timeStamp) {
                return true;
              }
            }
            return false;
          });
          await sp.setString(key, jsonEncode(decoded));
        }
      }
    } catch (e) {
      debugPrint('⚠️ [ScanLocalStorage] Error deleting vehicle: $e');
    }
  }
}

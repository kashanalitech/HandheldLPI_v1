import 'package:shared_preferences/shared_preferences.dart';

import '../../networking/api_service.dart';

class UserPreference {
  // Define keys as constants
  static const String keyUsername = "username";
  static const String keyToken = "token";
  static const String keyIsLoggedIn = "is_logged_in";
  static const String keyBaseUrl = "key_base_url";
  static const String keyTenantId = "key_tenant_id";

  // Save a string value
  static Future<bool> saveString(String key, String value) async {
    try {
      SharedPreferences sp = await SharedPreferences.getInstance();
      await sp.setString(key, value);
      return true;
    } catch (e) {
      print('Error saving string data: $e');
      return false;
    }
  }

  // Retrieve a string value
  static Future<String?> getString(String key) async {
    try {
      SharedPreferences sp = await SharedPreferences.getInstance();
      return sp.getString(key);
    } catch (e) {
      print('Error retrieving string data: $e');
      return "";
    }
  }

  // Save a string value
  static Future<bool> saveBool(String key, bool value) async {
    try {
      SharedPreferences sp = await SharedPreferences.getInstance();
      await sp.setBool(key, value);
      return true;
    } catch (e) {
      print('Error saving bool data: $e');
      return false;
    }
  }

  // Retrieve a string value
  static Future<bool?> getBool(String key) async {
    try {
      SharedPreferences sp = await SharedPreferences.getInstance();
      return sp.getBool(key);
    } catch (e) {
      print('Error retrieving bool data: $e');
      return false;
    }
  }

  // Clear user auth session data while preserving persistent configurations and scans
  static Future<bool> clearData() async {
    try {
      SharedPreferences sp = await SharedPreferences.getInstance();
      await sp.remove(keyToken);
      await sp.remove('accessToken');
      await sp.setBool(keyIsLoggedIn, false);
      return true;
    } catch (e) {
      print('Error clearing data: $e');
      return false;
    }
  }
}

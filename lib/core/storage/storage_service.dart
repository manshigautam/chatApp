import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  late final SharedPreferences _sharedPrefs;

  Future<void> init() async {
    _sharedPrefs = await SharedPreferences.getInstance();
  }

  // --- Secure Storage (JWT Token) ---
  Future<void> saveToken(String token) async {
    try {
      await _secureStorage.write(key: 'jwt_token', value: token);
    } catch (_) {
      // Fallback
      await _sharedPrefs.setString('jwt_token', token);
    }
  }

  Future<String?> getToken() async {
    try {
      return await _secureStorage.read(key: 'jwt_token');
    } catch (_) {
      return _sharedPrefs.getString('jwt_token');
    }
  }

  Future<void> deleteToken() async {
    try {
      await _secureStorage.delete(key: 'jwt_token');
    } catch (_) {}
    await _sharedPrefs.remove('jwt_token');
  }

  // --- Refresh Token ---
  Future<void> saveRefreshToken(String token) async {
    try {
      await _secureStorage.write(key: 'refresh_token', value: token);
    } catch (_) {
      await _sharedPrefs.setString('refresh_token', token);
    }
  }

  Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: 'refresh_token');
    } catch (_) {
      return _sharedPrefs.getString('refresh_token');
    }
  }

  Future<void> deleteRefreshToken() async {
    try {
      await _secureStorage.delete(key: 'refresh_token');
    } catch (_) {}
    await _sharedPrefs.remove('refresh_token');
  }

  // --- User Metadata ---
  Future<void> saveUser(Map<String, dynamic> userMap) async {
    final userJson = jsonEncode(userMap);
    await _sharedPrefs.setString('user_data', userJson);
  }

  Future<Map<String, dynamic>?> getUser() async {
    final userJson = _sharedPrefs.getString('user_data');
    if (userJson != null) {
      try {
        return jsonDecode(userJson) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<void> deleteUser() async {
    await _sharedPrefs.remove('user_data');
  }

  // --- Clear All ---
  Future<void> clearAll() async {
    await deleteToken();
    await deleteRefreshToken();
    await deleteUser();
  }
}

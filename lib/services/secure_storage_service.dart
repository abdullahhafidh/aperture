import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static final SecureStorageService _instance = SecureStorageService._internal();
  factory SecureStorageService() => _instance;
  SecureStorageService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> saveAuthKey(int apiId, String authKey) async {
    await _storage.write(key: 'auth_key_$apiId', value: authKey);
  }

  Future<String?> getAuthKey(int apiId) async {
    return await _storage.read(key: 'auth_key_$apiId');
  }

  Future<void> deleteAuthKey(int apiId) async {
    await _storage.delete(key: 'auth_key_$apiId');
  }
}


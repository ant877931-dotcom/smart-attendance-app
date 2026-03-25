import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gotrue/gotrue.dart';

class SecureStorageAdapter implements GotrueAsyncStorage {
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> getItem({required String key}) {
    return _storage.read(key: key);
  }

  @override
  Future<void> removeItem({required String key}) {
    return _storage.delete(key: key);
  }

  @override
  Future<void> setItem({required String key, required String value}) {
    return _storage.write(key: key, value: value);
  }
}

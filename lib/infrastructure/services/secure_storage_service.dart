import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacena credenciales cifradas con el Keystore de Android / Keychain de iOS.
///
/// Los tokens de sesión NO deben vivir en SharedPreferences (texto plano,
/// OWASP Mobile M9). Este servicio es la única vía para leerlos y escribirlos.
///
/// Desde flutter_secure_storage 10 el cifrado es el comportamiento por defecto
/// (Jetpack Security quedó deprecado por Google), así que no se pasa
/// `encryptedSharedPreferences`.
class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  static Future<String?> read(String key) => _storage.read(key: key);

  static Future<void> delete(String key) => _storage.delete(key: key);

  static Future<void> deleteAll() => _storage.deleteAll();
}

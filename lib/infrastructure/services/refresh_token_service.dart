import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:stockalert_app/infrastructure/models/authdb/sesion_response.dart';
import 'package:stockalert_app/infrastructure/providers/dio_provider.dart';
import 'package:stockalert_app/infrastructure/services/key_value_storage_service.dart';
import 'package:stockalert_app/infrastructure/services/secure_storage_service.dart';

/// Gestiona el ciclo de vida del access token y del refresh token.
///
/// Los tokens viven cifrados (Keystore/Keychain) y se mantienen además en
/// memoria, porque el [AuthInterceptor] necesita leerlos de forma síncrona
/// mientras construye cada petición.
class RefreshTokenService {
  static const String _accessKey = 'auth_token';
  static const String _refreshKey = 'refresh_token';

  static RefreshTokenService? _instance;
  late Dio dio;

  Function()? onTokenExpired;
  Function(String)? onTokenRefreshed;

  String? _accessToken;
  String? _refreshToken;

  RefreshTokenService._() {
    dio = Dio(
      BaseOptions(
        baseUrl: DioProvider.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        contentType: Headers.jsonContentType,
      ),
    );
  }

  static RefreshTokenService get instance {
    _instance ??= RefreshTokenService._();
    return _instance!;
  }

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  /// Carga los tokens desde el almacenamiento cifrado (llamar una vez al
  /// arrancar) y migra los que pudieran haber quedado en SharedPreferences.
  Future<void> cargarDesdeAlmacenamiento() async {
    _accessToken = await SecureStorageService.read(_accessKey);
    _refreshToken = await SecureStorageService.read(_refreshKey);

    await _migrarDesdeSharedPreferences();
  }

  Future<void> guardarTokens({required String access, String? refresh}) async {
    _accessToken = access;
    if (refresh != null) _refreshToken = refresh;

    await SecureStorageService.write(_accessKey, access);
    if (refresh != null) {
      await SecureStorageService.write(_refreshKey, refresh);
    }
  }

  Future<void> limpiarTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await SecureStorageService.delete(_accessKey);
    await SecureStorageService.delete(_refreshKey);
  }

  Future<String?> refreshAccessToken() async {
    final token = _refreshToken;
    if (token == null) {
      onTokenExpired?.call();
      return null;
    }

    try {
      final response = await dio.post(
        '/auth/refresh',
        data: {'refresh_token': token},
      );

      final sesion = SesionResponse.fromJson(response.data);

      await guardarTokens(access: sesion.token, refresh: sesion.refreshToken);
      // El usuario no es sensible: se queda en SharedPreferences para poder
      // restaurar la sesión sin red.
      await KeyValueStorageService.setValue(
        'auth_usuario',
        jsonEncode(sesion.usuario.toJson()),
      );

      onTokenRefreshed?.call(sesion.token);
      return sesion.token;
    } catch (_) {
      onTokenExpired?.call();
      return null;
    }
  }

  /// Mueve credenciales en texto plano de versiones anteriores al almacén
  /// cifrado y borra el original, sin cerrar la sesión del usuario.
  Future<void> _migrarDesdeSharedPreferences() async {
    final legacyAccess = KeyValueStorageService.getString(_accessKey);
    final legacyRefresh = KeyValueStorageService.getString(_refreshKey);
    if (legacyAccess == null && legacyRefresh == null) return;

    _accessToken ??= legacyAccess;
    _refreshToken ??= legacyRefresh;

    if (_accessToken != null) {
      await SecureStorageService.write(_accessKey, _accessToken!);
      await KeyValueStorageService.remove(_accessKey);
    }
    if (_refreshToken != null) {
      await SecureStorageService.write(_refreshKey, _refreshToken!);
      await KeyValueStorageService.remove(_refreshKey);
    }
  }
}

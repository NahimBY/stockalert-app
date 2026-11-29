import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stockalert_app/infrastructure/services/key_value_storage_service.dart';
import 'package:stockalert_app/infrastructure/services/refresh_token_service.dart';
import 'package:stockalert_app/infrastructure/services/session_service.dart';

String _jwt({required Duration offset}) {
  final exp = DateTime.now().add(offset).millisecondsSinceEpoch ~/ 1000;
  final header = base64Url.encode(utf8.encode('{"alg":"none"}'));
  final payload = base64Url.encode(utf8.encode('{"exp":$exp,"sub":"1"}'));
  return '$header.$payload.sig';
}

const _usuarioJson = {
  'id_usuario': 7,
  'nombre': 'Mishu',
  'correo': 'm@x.com',
  'rol': 'admin',
  'estado': true,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Simula el Keystore/Keychain en memoria para no tocar el dispositivo.
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await KeyValueStorageService.init();
  });

  test('sin token no restaura sesion', () async {
    expect(await SessionService.restore(), isNull);
  });

  test('token vigente restaura el usuario desde SharedPreferences', () async {
    final auth = RefreshTokenService.instance;
    await auth.guardarTokens(access: _jwt(offset: const Duration(hours: 1)));
    await KeyValueStorageService.setValue(
      'auth_usuario',
      jsonEncode(_usuarioJson),
    );

    final usuario = await SessionService.restore();
    expect(usuario, isNotNull);
    expect(usuario!.nombre, 'Mishu');
    expect(usuario.id, 7);
  });

  test('migra tokens de SharedPreferences al almacen cifrado', () async {
    // Estado de una versión anterior: tokens en texto plano.
    await KeyValueStorageService.setValue(
      'auth_token',
      _jwt(offset: const Duration(hours: 1)),
    );
    await KeyValueStorageService.setValue('refresh_token', 'refresh-viejo');
    await KeyValueStorageService.setValue(
      'auth_usuario',
      jsonEncode(_usuarioJson),
    );

    final usuario = await SessionService.restore();

    expect(usuario, isNotNull);
    // Los tokens ya no deben quedar en SharedPreferences.
    expect(KeyValueStorageService.getString('auth_token'), isNull);
    expect(KeyValueStorageService.getString('refresh_token'), isNull);
    // Y sí en el servicio en memoria (respaldado por secure storage).
    expect(RefreshTokenService.instance.accessToken, isNotNull);
    expect(RefreshTokenService.instance.refreshToken, 'refresh-viejo');
  });

  test('token expirado sin refresh limpia la sesion', () async {
    final auth = RefreshTokenService.instance;
    await auth.guardarTokens(access: _jwt(offset: -const Duration(hours: 1)));
    await KeyValueStorageService.setValue(
      'auth_usuario',
      jsonEncode(_usuarioJson),
    );

    expect(await SessionService.restore(), isNull);
    expect(RefreshTokenService.instance.accessToken, isNull);
    expect(KeyValueStorageService.getString('auth_usuario'), isNull);
  });

  test('token corrupto no lanza excepcion', () async {
    final auth = RefreshTokenService.instance;
    await auth.guardarTokens(access: 'no-es-un-jwt', refresh: 'r');

    expect(await SessionService.restore(), isNull);
  });

  test('limpiar borra tokens y usuario', () async {
    final auth = RefreshTokenService.instance;
    await auth.guardarTokens(access: 'a', refresh: 'r');
    await KeyValueStorageService.setValue('auth_usuario', '{}');

    await SessionService.limpiar();

    expect(auth.accessToken, isNull);
    expect(auth.refreshToken, isNull);
    expect(KeyValueStorageService.getString('auth_usuario'), isNull);
  });
}

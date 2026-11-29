import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stockalert_app/domain/entities/sesion.dart';
import 'package:stockalert_app/domain/entities/usuario.dart';
import 'package:stockalert_app/domain/repositories/auth_repository.dart';
import 'package:stockalert_app/infrastructure/errors/api_error.dart';
import 'package:stockalert_app/infrastructure/services/key_value_storage_service.dart';
import 'package:stockalert_app/presentation/screens/auth/cubit/login/auth_cubit.dart';
import 'package:stockalert_app/presentation/screens/auth/cubit/login/auth_state.dart';

const _usuario = Usuario(
  id: 1,
  nombre: 'Joselito',
  correo: 'example@gmail.com',
  rol: 'admin',
);

class _Repo implements AuthRepository {
  bool falla = false;

  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    if (falla) throw ApiException('Credenciales incorrectas');
    return const Sesion(token: 'tok', expiraEn: 900, usuario: _usuario);
  }

  @override
  Future<Sesion> registrarNegocio({
    required String empresa,
    required String nombre,
    required String correo,
    required String contrasena,
  }) async => throw UnimplementedError();

  @override
  Future<Sesion> renovarSesion(String refreshToken) async =>
      throw UnimplementedError();

  @override
  Future<void> cerrarSesion(String? refreshToken) async {}

  @override
  Future<Usuario> usuarioActual() async => _usuario;

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await KeyValueStorageService.init();
  });

  test('login exitoso emite AuthSuccess', () async {
    final cubit = AuthCubit(_Repo());
    cubit.correoController.text = 'example@gmail.com';
    cubit.contrasenaController.text = '@Hola123';

    await cubit.iniciarSesion();

    final state = cubit.state;
    expect(state, isA<AuthSuccess>());
    expect((state as AuthSuccess).usuario.nombre, 'Joselito');
  });

  test('error de API emite AuthError con el mensaje del servidor', () async {
    final cubit = AuthCubit(_Repo()..falla = true);
    cubit.correoController.text = 'x@y.com';
    cubit.contrasenaController.text = 'mal';

    await cubit.iniciarSesion();

    expect(cubit.state, isA<AuthError>());
    expect((cubit.state as AuthError).message, 'Credenciales incorrectas');
  });

  test('limpiarError vuelve a AuthInitial', () async {
    final cubit = AuthCubit(_Repo()..falla = true);
    cubit.correoController.text = 'x@y.com';
    cubit.contrasenaController.text = 'mal';
    await cubit.iniciarSesion();
    expect(cubit.state, isA<AuthError>());

    cubit.limpiarError();

    expect(cubit.state, isA<AuthInitial>());
  });

  test('togglePasswordVisibility alterna el obscure', () async {
    final cubit = AuthCubit(_Repo());
    expect(cubit.state.obscurePassword, isTrue);

    cubit.togglePasswordVisibility();
    expect(cubit.state.obscurePassword, isFalse);
  });

  test('cerrarSesion limpia y vuelve a AuthInitial', () async {
    final cubit = AuthCubit(_Repo(), usuarioRestaurado: _usuario);
    cubit.correoController.text = 'algo';
    expect(cubit.state, isA<AuthSuccess>());

    await cubit.cerrarSesion();

    expect(cubit.state, isA<AuthInitial>());
    expect(cubit.correoController.text, isEmpty);
  });

  test('usuario restaurado arranca en AuthSuccess', () {
    final cubit = AuthCubit(_Repo(), usuarioRestaurado: _usuario);
    expect(cubit.state, isA<AuthSuccess>());
  });

  test('actualizarUsuario refresca los datos', () async {
    final cubit = AuthCubit(_Repo(), usuarioRestaurado: _usuario);
    await cubit.actualizarUsuario();

    expect(cubit.state, isA<AuthSuccess>());
    expect((cubit.state as AuthSuccess).usuario.correo, 'example@gmail.com');
  });
}

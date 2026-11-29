import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stockalert_app/domain/entities/dashboard.dart';
import 'package:stockalert_app/domain/entities/sesion.dart';
import 'package:stockalert_app/domain/entities/usuario.dart';
import 'package:stockalert_app/domain/repositories/auth_repository.dart';
import 'package:stockalert_app/domain/repositories/dashboard_repository.dart';
import 'package:stockalert_app/infrastructure/services/key_value_storage_service.dart';
import 'package:stockalert_app/presentation/screens/auth/cubit/login/auth_cubit.dart';
import 'package:stockalert_app/presentation/screens/home/cubit/dashboard_cubit.dart';
import 'package:stockalert_app/presentation/screens/home/home_screen.dart';

const _usuario = Usuario(
  id: 1,
  nombre: 'Mishu',
  correo: 'm@x.com',
  rol: 'admin',
);

const _dashboard = Dashboard(
  meses: 6,
  periodo: PeriodoDashboard(),
  stockBajo: StockBajoDashboard(productos: 4, total: 93),
  unidadesVendidas: UnidadesVendidasDashboard(actual: 14412, variacion: -0.028),
  categoriaTop: CategoriaTopDashboard(
    categoria: 'Papelería',
    unidades: 4507,
    participacion: 0.313,
  ),
  porMes: [
    MesDashboard(mes: '2026-01', entradas: 10, salidas: 5),
    MesDashboard(mes: '2026-02', entradas: 12, salidas: 9),
  ],
  porCategoria: [CategoriaDashboard(categoria: 'Papelería', unidades: 4507)],
  porReponer: [
    ProductoPorReponer(
      id: 1,
      nombre: 'Hojas blancas',
      stockActual: 5,
      stockMinimo: 10,
      faltante: 5,
    ),
  ],
);

class _AuthRepo implements AuthRepository {
  @override
  Future<Usuario> usuarioActual() async => _usuario;
  @override
  Future<void> cerrarSesion(String? refreshToken) async {}
  @override
  Future<Sesion> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async => throw UnimplementedError();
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
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async => throw UnimplementedError();
}

class _DashRepo implements DashboardRepository {
  @override
  Future<Dashboard> obtener({int meses = 6}) async => _dashboard;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await KeyValueStorageService.init();
  });

  // Regresión: `SafeArea(child: Expanded(...))` lanzaba
  // "BoxParentData is not a subtype of FlexParentData" y en release el
  // Dashboard mostraba el recuadro gris de ErrorWidget.
  testWidgets('HomeScreen monta el Dashboard sin excepciones', (tester) async {
    final auth = AuthCubit(_AuthRepo(), usuarioRestaurado: _usuario);
    final dash = DashboardCubit(_DashRepo())..cargar();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: auth),
          BlocProvider.value(value: dash),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('14,412'), findsOneWidget);
    expect(find.text('Papelería'), findsWidgets);
    expect(find.text('Faltan 5'), findsOneWidget);
  });

  testWidgets('muestra el avatar del usuario', (tester) async {
    final auth = AuthCubit(_AuthRepo(), usuarioRestaurado: _usuario);
    final dash = DashboardCubit(_DashRepo())..cargar();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: auth),
          BlocProvider.value(value: dash),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('M'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockalert_app/domain/entities/pagina.dart';
import 'package:stockalert_app/domain/entities/producto.dart';
import 'package:stockalert_app/domain/repositories/categorias_repository.dart';
import 'package:stockalert_app/domain/repositories/productos_repository.dart';
import 'package:stockalert_app/presentation/screens/productos/cubit/productos_cubit.dart';
import 'package:stockalert_app/presentation/screens/productos/cubit/productos_state.dart';
import 'package:stockalert_app/presentation/screens/productos/widgets/productos_body.dart';

Producto _prod(
  int id, {
  required String nombre,
  int stock = 10,
  int minimo = 5,
  String estado = 'ok',
  String categoria = 'Abarrotes',
}) => Producto(
  id: id,
  nombre: nombre,
  stockActual: stock,
  stockMinimo: minimo,
  precio: 77.5,
  estado: true,
  estadoStock: estado,
  categoria: categoria,
);

class _Repo implements ProductosRepository {
  int llamadas = 0;
  String? ultimoEstado;
  bool falla = false;
  List<Producto> datos = [
    _prod(1, nombre: 'Hojas blancas', stock: 5, minimo: 10, estado: 'bajo'),
    _prod(2, nombre: 'Refresco de cola'),
  ];

  @override
  Future<Pagina<Producto>> listar({
    String? q,
    String? estado,
    String? categoria,
    String activo = 'true',
    int page = 1,
    int limit = 20,
  }) async {
    llamadas++;
    ultimoEstado = estado;
    if (falla) throw Exception('boom');
    return Pagina<Producto>(
      data: datos,
      page: page,
      limit: limit,
      total: 93,
      totalPages: 5,
    );
  }

  @override
  Future<Producto> crear({
    required String nombre,
    String? descripcion,
    String? categoria,
    required double precio,
    required int stockMinimo,
    int stockInicial = 0,
  }) async => throw UnimplementedError();

  @override
  Future<Producto> obtener(int id) async => throw UnimplementedError();

  @override
  Future<Producto> editar(
    int id, {
    String? nombre,
    String? descripcion,
    String? categoria,
    double? precio,
    int? stockMinimo,
    bool? estado,
  }) async => throw UnimplementedError();

  @override
  Future<void> desactivar(int id) async => throw UnimplementedError();
}

class _Cat implements CategoriasRepository {
  @override
  Future<List<String>> listar() async => ['Abarrotes', 'Limpieza'];
}

Widget _app(ProductosCubit cubit) => BlocProvider.value(
  value: cubit,
  child: const MaterialApp(home: Scaffold(body: ProductosBody())),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renderiza tarjetas con badge de estado y paginacion', (
    tester,
  ) async {
    final cubit = ProductosCubit(_Repo(), _Cat())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text('Hojas blancas'), findsOneWidget);
    expect(find.text('Bajo mínimo'), findsOneWidget);
    expect(find.text('En orden'), findsOneWidget);
    expect(find.text(r'$77.50'), findsWidgets);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('el buscador filtra tras el debounce', (tester) async {
    final repo = _Repo();
    final cubit = ProductosCubit(repo, _Cat())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    final antes = repo.llamadas;
    await tester.enterText(find.byType(TextField), 'hojas');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repo.llamadas, greaterThan(antes));
    expect(cubit.q, 'hojas');
    expect(cubit.page, 1);
  });

  testWidgets('el sheet de filtros aplica estado', (tester) async {
    final repo = _Repo();
    final cubit = ProductosCubit(repo, _Cat())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Estado del stock'), findsOneWidget);
    expect(find.text('Categoría'), findsOneWidget);

    await tester.tap(find.text('Agotado'));
    await tester.pumpAndSettle();

    expect(cubit.estado, 'agotado');
    expect(repo.ultimoEstado, 'agotado');
  });

  testWidgets('muestra estado vacio', (tester) async {
    final repo = _Repo()..datos = [];
    final cubit = ProductosCubit(repo, _Cat())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text('No hay productos con esos filtros.'), findsOneWidget);
  });

  test('expone error cuando el repositorio falla', () async {
    final cubit = ProductosCubit(_Repo()..falla = true, _Cat())..cargar();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(cubit.state, isA<ProductosError>());
  });

  test('irAPagina respeta los limites', () async {
    final cubit = ProductosCubit(_Repo(), _Cat())..cargar();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    cubit.irAPagina(99);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(cubit.page, 5);

    cubit.irAPagina(0);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(cubit.page, 1);
  });
}

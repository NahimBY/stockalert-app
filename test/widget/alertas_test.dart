import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockalert_app/domain/entities/alerta.dart';
import 'package:stockalert_app/domain/entities/pagina.dart';
import 'package:stockalert_app/domain/repositories/alertas_repository.dart';
import 'package:stockalert_app/presentation/screens/alertas/cubit/alertas_cubit.dart';
import 'package:stockalert_app/presentation/screens/alertas/cubit/alertas_state.dart';
import 'package:stockalert_app/presentation/screens/alertas/widgets/alertas_body.dart';

Alerta _alerta(
  int id, {
  String estado = 'pendiente',
  String tipo = 'stock_bajo',
}) => Alerta(
  id: id,
  idProducto: 1,
  producto: 'Hojas blancas',
  tipo: tipo,
  stockDetectado: 3,
  estado: estado,
  categoria: 'Papelería',
  fechaGeneracion: DateTime(2026, 3, 14, 9, 5),
);

class _Repo implements AlertasRepository {
  String? ultimoEstado;
  bool fallaCambio = false;
  int resumenLlamadas = 0;
  List<Alerta> datos = [_alerta(1), _alerta(2, estado: 'atendida')];

  @override
  Future<Pagina<Alerta>> listar({
    String? estado,
    String? tipo,
    int? idProducto,
    int page = 1,
    int limit = 20,
  }) async {
    ultimoEstado = estado;
    return Pagina<Alerta>(
      data: datos,
      page: page,
      limit: limit,
      total: 12,
      totalPages: 2,
    );
  }

  @override
  Future<ResumenAlertas> resumen() async {
    resumenLlamadas++;
    return const ResumenAlertas(pendientes: 2, total: 12);
  }

  @override
  Future<Alerta> obtener(int id) async => datos.firstWhere((a) => a.id == id);

  @override
  Future<Alerta> cambiarEstado(int id, String estado) async {
    if (fallaCambio) throw Exception('boom');
    final original = datos.firstWhere((a) => a.id == id);
    final actualizada = Alerta(
      id: original.id,
      idProducto: original.idProducto,
      producto: original.producto,
      tipo: original.tipo,
      stockDetectado: original.stockDetectado,
      estado: estado,
      categoria: original.categoria,
      fechaGeneracion: original.fechaGeneracion,
      fechaAtencion: DateTime(2026, 3, 15, 10),
    );
    datos = [
      for (final a in datos)
        if (a.id == id) actualizada else a,
    ];
    return actualizada;
  }
}

Widget _app(AlertasCubit cubit) => BlocProvider.value(
  value: cubit,
  child: const MaterialApp(home: Scaffold(body: AlertasBody())),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('muestra resumen y tarjetas', (tester) async {
    final cubit = AlertasCubit(_Repo())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text('Pendientes'), findsOneWidget);
    expect(find.text('Registradas en el año'), findsOneWidget);
    expect(find.text('Hojas blancas'), findsWidgets);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Atendida'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('marcar atendida actualiza la fila y avisa', (tester) async {
    final cubit = AlertasCubit(_Repo())..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text('Marcar como atendida'), findsOneWidget);

    await tester.tap(find.text('Marcar como atendida'));
    await tester.pumpAndSettle();

    expect(find.text('Alerta marcada como atendida'), findsOneWidget);
    final state = cubit.state as AlertasSuccess;
    expect(state.pagina.data.every((a) => a.estado == 'atendida'), isTrue);
  });

  testWidgets('si falla el cambio no rompe la lista', (tester) async {
    final repo = _Repo()..fallaCambio = true;
    final cubit = AlertasCubit(repo)..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marcar como atendida'));
    await tester.pumpAndSettle();

    final state = cubit.state as AlertasSuccess;
    expect(state.actualizando, isEmpty);
    expect(state.pagina.data.first.estado, 'pendiente');
    expect(find.text('Alerta marcada como atendida'), findsNothing);
  });

  testWidgets('filtro por estado dispara consulta', (tester) async {
    final repo = _Repo();
    final cubit = AlertasCubit(repo)..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrada'));
    await tester.pumpAndSettle();

    expect(cubit.estado, 'cerrada');
    expect(repo.ultimoEstado, 'cerrada');
  });

  testWidgets('estado vacio', (tester) async {
    final repo = _Repo()..datos = [];
    final cubit = AlertasCubit(repo)..cargar();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    expect(find.text('No hay alertas con esos filtros.'), findsOneWidget);
  });
}

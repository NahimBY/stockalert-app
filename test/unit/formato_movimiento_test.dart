import 'package:flutter_test/flutter_test.dart';
import 'package:stockalert_app/presentation/utils/formato_movimiento.dart';

void main() {
  group('cantidadConSigno', () {
    test('las entradas suman', () {
      expect(cantidadConSigno('entrada', 10), '+10');
    });

    test('las salidas restan siempre, sin importar el signo guardado', () {
      expect(cantidadConSigno('salida', 4), '−4');
    });

    test('los ajustes respetan el signo del valor', () {
      expect(cantidadConSigno('ajuste', 7), '+7');
      expect(cantidadConSigno('ajuste', -3), '−3');
      expect(cantidadConSigno('ajuste', 0), '+0');
    });

    test('un tipo desconocido se trata como entrada', () {
      expect(cantidadConSigno('otro', 5), '+5');
    });
  });

  group('folios', () {
    test('movimiento con 6 dígitos', () {
      expect(folioMovimiento(1), 'MOV-000001');
      expect(folioMovimiento(123456), 'MOV-123456');
      expect(folioMovimiento(1234567), 'MOV-1234567');
    });

    test('alerta con 5 dígitos', () {
      expect(folioAlerta(7), 'ALT-00007');
      expect(folioAlerta(99999), 'ALT-99999');
    });
  });

  group('formatoFechaHora', () {
    test('devuelve guion sin fecha', () {
      expect(formatoFechaHora(null), '—');
    });

    test('formatea día, mes corto, año y hora', () {
      final texto = formatoFechaHora(DateTime(2026, 3, 14, 9, 5));
      expect(texto, '14 mar 2026 · 09:05');
    });

    test('rellena con ceros día y hora', () {
      final texto = formatoFechaHora(DateTime(2026, 1, 2, 3, 4));
      expect(texto, '02 ene 2026 · 03:04');
    });
  });
}

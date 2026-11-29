import 'package:flutter_test/flutter_test.dart';
import 'package:stockalert_app/presentation/utils/formato.dart';

void main() {
  group('formatoNumero', () {
    test('agrupa miles', () {
      expect(formatoNumero(0), '0');
      expect(formatoNumero(999), '999');
      expect(formatoNumero(1000), '1,000');
      expect(formatoNumero(14412), '14,412');
      expect(formatoNumero(1000000), '1,000,000');
    });

    test('maneja negativos', () {
      expect(formatoNumero(-1234), '-1,234');
    });
  });

  group('formatoPorcentaje', () {
    test('usa coma decimal como es-MX', () {
      expect(formatoPorcentaje(0.28), '28%');
      expect(formatoPorcentaje(0.425), '42,5%');
      expect(formatoPorcentaje(0), '0%');
      expect(formatoPorcentaje(1), '100%');
    });
  });

  group('formatoMoneda', () {
    test('formatea pesos con dos decimales', () {
      expect(formatoMoneda(77.5), r'$77.50');
      expect(formatoMoneda(1500), r'$1,500.00');
      expect(formatoMoneda(0.99), r'$0.99');
      expect(formatoMoneda(0), r'$0.00');
    });
  });

  group('etiquetaMes', () {
    test('convierte YYYY-MM a texto corto', () {
      expect(etiquetaMes('2026-01'), 'ene 2026');
      expect(etiquetaMes('2026-12'), 'dic 2026');
      expect(etiquetaMes('2025-07'), 'jul 2025');
    });

    test('devuelve el original si el formato es inválido', () {
      expect(etiquetaMes('sin-formato'), 'sin-formato');
      expect(etiquetaMes('2026-13'), '2026-13');
      expect(etiquetaMes('2026-00'), '2026-00');
    });
  });
}

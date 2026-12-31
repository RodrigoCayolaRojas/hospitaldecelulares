import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_de_celulares/domain/models.dart';

void main() {
  group('Cliente', () {
    test('fromJson + toJson round trip', () {
      final json = {
        'id': 'cli-1',
        'nombreCompleto': 'María Pérez',
        'telefono': '+52 55 1234 5678',
        'email': 'maria@correo.com',
      };
      final c = Cliente.fromJson(json);
      expect(c.id, 'cli-1');
      expect(c.nombreCompleto, 'María Pérez');
      expect(c.toJson()['telefono'], '+52 55 1234 5678');
    });

    test('campos faltantes caen a defaults seguros', () {
      final c = Cliente.fromJson({});
      expect(c.nombreCompleto, '');
      expect(c.telefono, '');
      expect(c.email, '');
    });
  });

  group('Dispositivo', () {
    test('preserva IMEI y tipo', () {
      final d = Dispositivo.fromJson({
        'marca': 'Apple',
        'modelo': 'iPhone 14',
        'imeiOCodigoBarras': '356938035643809',
        'tipo': 'mobile',
      });
      expect(d.descripcion, 'Apple iPhone 14');
      expect(d.tipo, TipoDispositivo.mobile);
      expect(d.toJson()['imeiOCodigoBarras'], '356938035643809');
    });
  });

  group('OrdenDeReparacion', () {
    final ordenJson = {
      'id': 'ord-42',
      'cliente': {
        'nombreCompleto': 'Juan López',
        'telefono': '555-1234',
        'email': 'juan@x.com',
      },
      'dispositivo': {
        'marca': 'Samsung',
        'modelo': 'Galaxy S22',
        'imeiOCodigoBarras': '356938035643809',
        'tipo': 'mobile',
      },
      'problemaReportado': 'No enciende',
      'urlsFotosEvidencia': ['https://img/1.jpg', 'https://img/2.jpg'],
      'estado': 'enDiagnostico',
      'nivelUrgencia': 'urgente',
      'historialDeEstados': [
        {'estado': 'enDiagnostico', 'fecha': '2026-07-05T10:00:00'}
      ],
      'repuestosUtilizados': [
        {'nombre': 'Batería', 'cantidad': 1, 'precioUnitario': 45.0},
        {'nombre': 'Pantalla', 'cantidad': 1, 'precioUnitario': 120.0},
      ],
      'costoManoDeObra': 30.0,
      'createdAt': '2026-07-05T09:30:00',
    };

    test('fromJson pobla correctamente', () {
      final o = OrdenDeReparacion.fromJson(ordenJson);
      expect(o.id, 'ord-42');
      expect(o.cliente.nombreCompleto, 'Juan López');
      expect(o.dispositivo.marca, 'Samsung');
      expect(o.estado, EstadoOrden.enDiagnostico);
      expect(o.nivelUrgencia, NivelUrgencia.urgente);
      expect(o.urlsFotosEvidencia.length, 2);
    });

    test('costoTotal = repuestos + mano de obra', () {
      final o = OrdenDeReparacion.fromJson(ordenJson);
      expect(o.subtotalRepuestos, 165.0);
      expect(o.costoTotal, 195.0);
    });

    test('toJson reproducir misma info esencial', () {
      final o = OrdenDeReparacion.fromJson(ordenJson);
      final out = o.toJson();
      expect(out['id'], 'ord-42');
      expect(out['costoTotal'], 195.0);
      expect((out['repuestosUtilizados'] as List).length, 2);
    });

    test('cambiarEstado añade evento al historial y cambia el estado', () {
      final o = OrdenDeReparacion.fromJson(ordenJson);
      expect(o.historialDeEstados.length, 1);
      final actualizada = o.cambiarEstado(EstadoOrden.listo, nota: 'Terminado');
      expect(actualizada.estado, EstadoOrden.listo);
      expect(actualizada.historialDeEstados.length, 2);
      expect(actualizada.historialDeEstados.last.estado, 'listo');
      // original inmutable
      expect(o.estado, EstadoOrden.enDiagnostico);
    });

    test('urlFotoPrincipal devuelve la primera', () {
      final o = OrdenDeReparacion.fromJson(ordenJson);
      expect(o.urlFotoPrincipal, 'https://img/1.jpg');
    });
  });

  group('Enums', () {
    test('EstadoOrden.fromJson cae al default ante valor raro', () {
      expect(EstadoOrden.fromJson('foo'), EstadoOrden.enDiagnostico);
    });
    test('NivelUrgencia.fromJson cae a normal ante null', () {
      expect(NivelUrgencia.fromJson(null), NivelUrgencia.normal);
    });
  });
}

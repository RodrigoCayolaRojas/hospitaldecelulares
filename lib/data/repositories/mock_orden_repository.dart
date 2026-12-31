import 'package:uuid/uuid.dart';

import '../../domain/models.dart';
import 'orden_repository.dart';

const _uuid = Uuid();

/// Implementación mock con datos de muestra.
/// Persiste en memoria durante la sesión. Sustitúyela por `ApiOrdenRepository`
/// cuando el backend REST esté disponible.
class MockOrdenRepository implements OrdenRepository {
  final List<OrdenDeReparacion> _ordenes = [];


  MockOrdenRepository() {
    _seed();
  }

  void _seed() {
    final ahora = DateTime(2026, 7, 5, 9);
    _ordenes.addAll([
      OrdenDeReparacion(
        id: _uuid.v4(),
        cliente: const Cliente(
          nombreCompleto: 'María Pérez',
          telefono: '55 1234 5678',
          email: 'maria@correo.com',
        ),
        dispositivo: const Dispositivo(
          marca: 'Apple',
          modelo: 'iPhone 14',
          imeiOCodigoBarras: '356938035643809',
          tipo: TipoDispositivo.mobile,
          urlImagen: 'https://picsum.photos/seed/iphone14/400',
        ),
        problemaReportado: 'Pantalla rota tras caída',
        urlsFotosEvidencia: ['https://picsum.photos/seed/rot1/300'],
        nivelUrgencia: NivelUrgencia.urgente,
        notasDiagnostico: 'Reemplazar display original.',
        repuestosUtilizados: const [
          Repuesto(nombre: 'Display OLED', cantidad: 1, precioUnitario: 120),
        ],
        costoManoDeObra: 30,
        createdAt: ahora,
      ).cambiarEstado(EstadoOrden.enDiagnostico,
          fecha: ahora, nota: 'Recibida en recepción'),
      OrdenDeReparacion(
        id: _uuid.v4(),
        cliente: const Cliente(
          nombreCompleto: 'Juan López',
          telefono: '555-2233',
          email: 'juan@x.com',
        ),
        dispositivo: const Dispositivo(
          marca: 'Dell',
          modelo: 'XPS 13',
          imeiOCodigoBarras: 'SN-DELL-XPS-09987',
          tipo: TipoDispositivo.laptop,
          urlImagen: 'https://picsum.photos/seed/xps13/400',
        ),
        problemaReportado: 'No enciende, posible placa',
        urlsFotosEvidencia: ['https://picsum.photos/seed/laptop1/300'],
        nivelUrgencia: NivelUrgencia.normal,
        createdAt: ahora.subtract(const Duration(hours: 2)),
      ).cambiarEstado(EstadoOrden.enDiagnostico,
          fecha: ahora.subtract(const Duration(hours: 2))),
      _construirOrdenHp(ahora),
      OrdenDeReparacion(
        id: _uuid.v4(),
        cliente: const Cliente(
          nombreCompleto: 'Sergio Ruiz',
          telefono: '555-4455',
          email: 'sergio@x.com',
        ),
        dispositivo: const Dispositivo(
          marca: 'Samsung',
          modelo: 'Galaxy S22',
          imeiOCodigoBarras: '356938035643808',
          tipo: TipoDispositivo.mobile,
          urlImagen: 'https://picsum.photos/seed/s22/400',
        ),
        problemaReportado: 'Batería se descarga muy rápido',
        urlsFotosEvidencia: ['https://picsum.photos/seed/bat1/300'],
        nivelUrgencia: NivelUrgencia.normal,
        repuestosUtilizados: const [
          Repuesto(nombre: 'Batería', cantidad: 1, precioUnitario: 45),
        ],
        costoManoDeObra: 15,
        createdAt: ahora.subtract(const Duration(hours: 4)),
      ).cambiarEstado(EstadoOrden.enDiagnostico,
          fecha: ahora.subtract(const Duration(hours: 4))),
    ]);
  }

  /// Construye la orden de la PC HP con su historial de 2 eventos.
  /// IMPORTANTE: `cambiarEstado` devuelve una NUEVA instancia, así que
  /// no se puede usar el operador `..` (cascade) que descarta el resultado.
  /// Hay que ir encadenando: orden.copyWith().cambiarEstado().cambiarEstado().
  OrdenDeReparacion _construirOrdenHp(DateTime ahora) {
    final base = OrdenDeReparacion(
      id: _uuid.v4(),
      cliente: const Cliente(
        nombreCompleto: 'Comercial Andina',
        telefono: '555-9988',
        email: 'soporte@andina.com',
      ),
      dispositivo: const Dispositivo(
        marca: 'HP',
        modelo: 'ProDesk 600',
        imeiOCodigoBarras: 'SN-HP-600-22',
        tipo: TipoDispositivo.pc,
        urlImagen: 'https://picsum.photos/seed/prodesk/400',
      ),
      problemaReportado: 'Lento, análisis de virus',
      urlsFotosEvidencia: const [],
      nivelUrgencia: NivelUrgencia.normal,
      notasDiagnostico: 'Formateo + respaldo solicitado.',
      costoManoDeObra: 25,
      createdAt: ahora.subtract(const Duration(days: 1)),
    );
    return base
        .cambiarEstado(EstadoOrden.enDiagnostico,
            fecha: ahora.subtract(const Duration(days: 1)))
        .cambiarEstado(EstadoOrden.listo, nota: 'Finalizado, esperando retiro');
  }

  @override
  Future<List<OrdenDeReparacion>> obtenerOrdenes({
    List<EstadoOrden>? estadosExcluidos,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final res = _ordenes.where((o) {
      if (estadosExcluidos == null || estadosExcluidos.isEmpty) return true;
      return !estadosExcluidos.contains(o.estado);
    }).toList();
    return List.unmodifiable(res);
  }

  @override
  Future<OrdenDeReparacion> obtenerPorId(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = _ordenes.indexWhere((o) => o.id == id);
    if (idx < 0) {
      throw Exception('Orden #$id no encontrada');
    }
    return _ordenes[idx];
  }

  @override
  Future<OrdenDeReparacion> crearOrden({
    required Cliente cliente,
    required Dispositivo dispositivo,
    required String problemaReportado,
    required List<String> urlsFotosEvidencia,
    required NivelUrgencia nivelUrgencia,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final ahora = DateTime.now();
    final nueva = OrdenDeReparacion(
      id: _uuid.v4(),
      cliente: cliente,
      dispositivo: dispositivo,
      problemaReportado: problemaReportado,
      urlsFotosEvidencia: urlsFotosEvidencia,
      nivelUrgencia: nivelUrgencia,
      createdAt: ahora,
    ).cambiarEstado(EstadoOrden.enDiagnostico, fecha: ahora);
    _ordenes.add(nueva);
    return nueva;
  }

  @override
  Future<OrdenDeReparacion> actualizarEstado(
    String id,
    EstadoOrden nuevoEstado, {
    String? nota,
    String? notasDiagnostico,
    List<Repuesto>? repuestosUtilizados,
    double? costoManoDeObra,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final idx = _ordenes.indexWhere((o) => o.id == id);
    if (idx < 0) throw Exception('Orden $id no encontrada');
    var actual = _ordenes[idx];
    if (notasDiagnostico != null) {
      actual = actual.copyWith(notasDiagnostico: notasDiagnostico);
    }
    if (repuestosUtilizados != null) {
      actual = actual.copyWith(repuestosUtilizados: repuestosUtilizados);
    }
    if (costoManoDeObra != null) {
      actual = actual.copyWith(costoManoDeObra: costoManoDeObra);
    }
    actual = actual.cambiarEstado(nuevoEstado, nota: nota);
    _ordenes[idx] = actual;
    return actual;
  }
}

import '../../domain/models.dart';

/// Contrato del repositorio de órdenes.
/// Toda la UI habla con esta abstracción, no con `Dio` directamente.
/// Sustituir `MockOrdenRepository` por `ApiOrdenRepository` no rompe nada.
abstract class OrdenRepository {
  Future<List<OrdenDeReparacion>> obtenerOrdenes({
    List<EstadoOrden>? estadosExcluidos,
  });

  Future<OrdenDeReparacion> obtenerPorId(String id);

  Future<OrdenDeReparacion> crearOrden({
    required Cliente cliente,
    required Dispositivo dispositivo,
    required String problemaReportado,
    required List<String> urlsFotosEvidencia,
    required NivelUrgencia nivelUrgencia,
  });

  Future<OrdenDeReparacion> actualizarEstado(
    String id,
    EstadoOrden nuevoEstado, {
    String? nota,
    String? notasDiagnostico,
    List<Repuesto>? repuestosUtilizados,
    double? costoManoDeObra,
  });
}

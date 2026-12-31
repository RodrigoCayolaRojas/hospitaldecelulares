import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models.dart';
import '../../core/theme/app_colors.dart';
import '../providers/orden_provider.dart';
import '../widgets/boton_cuadrado.dart';
import '../widgets/estado_badge.dart';
import '../widgets/miniatura_foto.dart';
import '../widgets/timeline_historial.dart';
import '../widgets/seccion_card.dart';

/// Carga una orden por su ID. Al ser `family`, el provider se cachea por
/// argumento y no se re-fetch en cada rebuild (a diferencia de FutureBuilder).
final ordenPorIdProvider =
    FutureProvider.family<OrdenDeReparacion, String>((ref, id) {
  final repo = ref.watch(ordenRepositoryProvider);
  return repo.obtenerPorId(id);
});

/// Pantalla 3: Detalle de Orden.
/// Muestra especificaciones, evidencia, historial, diagnóstico y cobro.
class DetalleOrdenScreen extends ConsumerWidget {
  final String ordenId;

  const DetalleOrdenScreen({super.key, required this.ordenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOrden = ref.watch(ordenPorIdProvider(ordenId));

    return asyncOrden.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text('Orden #$ordenId')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: Text('Orden #$ordenId')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudo cargar la orden:\n$err',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ),
      ),
      data: (orden) => _DetalleBody(orden: orden),
    );
  }
}

/// Cuerpo privado: recibe la orden ya cargada y renderiza toda la UI.
/// Separar el body permite que el Scaffold (con AppBar dinámico que incluye
/// el badge de urgencia) se construya solo cuando hay datos.
class _DetalleBody extends StatelessWidget {
  final OrdenDeReparacion orden;
  const _DetalleBody({required this.orden});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Orden #${orden.id}'),
        actions: [
          if (orden.nivelUrgencia == NivelUrgencia.urgente)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: UrgenciaBadge(urgencia: orden.nivelUrgencia)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _seccionEspecificacion(),
            const SizedBox(height: 16),
            _seccionMedia(),
            const SizedBox(height: 16),
            _seccionDiagnostico(),
            const SizedBox(height: 16),
            _seccionCobro(),
            const SizedBox(height: 24),
            _accionesInferiores(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // SECCIÓN SUPERIOR: imagen + especificaciones del equipo.
  Widget _seccionEspecificacion() {
    return SeccionCard(
      titulo: 'Especificaciones del Equipo',
      icono: Icons.devices,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 100,
              height: 100,
              color: AppColors.surfaceVariant,
              child: orden.dispositivo.urlImagen != null
                  ? Image.network(orden.dispositivo.urlImagen!, fit: BoxFit.cover)
                  : const Icon(Icons.devices),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orden.dispositivo.descripcion,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'IMEI: ${orden.dispositivo.imeiOCodigoBarras.trim().isEmpty ? 'Sin registrar' : orden.dispositivo.imeiOCodigoBarras}',
                ),
                const SizedBox(height: 8),
                EstadoBadge(estado: orden.estado),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SECCIÓN MEDIA: evidencia (izq) + timeline (der). Apilable en pantallas chicas.
  Widget _seccionMedia() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final apilar = constraints.maxWidth < 600;
        final hijos = [
          Expanded(
            flex: 2,
            child: SeccionCard(
              titulo: 'Evidencia',
              icono: Icons.camera_alt,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...orden.urlsFotosEvidencia.map((url) => MiniaturaFoto(url: url)),
                  BotonCuadrado(
                    texto: 'TOMAR FOTO',
                    icono: Icons.add_a_photo,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
          if (!apilar) const SizedBox(width: 16),
          if (apilar) const SizedBox(height: 16),
          Expanded(
            flex: 3,
            child: SeccionCard(
              titulo: 'Historial',
              icono: Icons.history,
              child: TimelineHistorial(eventos: orden.historialDeEstados),
            ),
          ),
        ];
        return apilar
            ? Column(children: hijos)
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: hijos);
      },
    );
  }

  Widget _seccionDiagnostico() {
    return SeccionCard(
      titulo: 'Notas Técnicas / Diagnóstico',
      icono: Icons.edit_note,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          orden.notasDiagnostico ?? 'Sin notas de diagnóstico disponibles.',
          style: const TextStyle(fontStyle: FontStyle.italic),
        ),
      ),
    );
  }

  // RESUMEN Y COBRO: repuestos, mano de obra y total destacado.
  Widget _seccionCobro() {
    return SeccionCard(
      titulo: 'Resumen de Costos',
      icono: Icons.payments,
      child: Column(
        children: [
          ...orden.repuestosUtilizados.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${r.cantidad}x ${r.nombre}'),
                    Text('\$${r.subtotal.toStringAsFixed(2)}'),
                  ],
                ),
              )),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Mano de Obra', style: TextStyle(fontWeight: FontWeight.w500)),
              Text('\$${orden.costoManoDeObra.toStringAsFixed(2)}'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL COST',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
              Text('\$${orden.costoTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }

  // ACCIONES INFERIORES: 3 botones. Texto abreviado por constraint horizontal.
  Widget _accionesInferiores() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                foregroundColor: AppColors.success),
            child: const Text('REPARADO', style: TextStyle(fontSize: 11)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12)),
            child: const Text('NOTIFICAR', style: TextStyle(fontSize: 11)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text('RECIBO', style: TextStyle(fontSize: 11)),
          ),
        ),
      ],
    );
  }
}

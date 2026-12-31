import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/orden_provider.dart';
import '../widgets/orden_card.dart';
import '../../core/theme/app_colors.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ordenesProvider);
    final ordenesFiltradas = ref.watch(ordenesFiltradasProvider);
    final totalPendientes = ref.watch(contadorPendientesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Control'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(ordenesProvider.notifier).refrescar(),
          ),
        ],
      ),
      body: state.ordenes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (_) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera con Contador
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Órdenes Pendientes',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$totalPendientes',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              // Filtros Horizontalmente Desplazables
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: FiltroDashboard.values.map((filtro) {
                    final activo = state.filtrosActivos.contains(filtro);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(filtro.displayName),
                        selected: activo,
                        onSelected: (_) => ref.read(ordenesProvider.notifier).toggleFiltro(filtro),
                        selectedColor: AppColors.accentLight,
                        checkmarkColor: AppColors.accent,
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              // Lista de Reparaciones
              Expanded(
                child: ordenesFiltradas.isEmpty
                    ? const Center(child: Text('No hay órdenes con estos filtros'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: ordenesFiltradas.length,
                        itemBuilder: (context, index) {
                          final orden = ordenesFiltradas[index];
                          return OrdenCard(
                            orden: orden,
                            onDetalle: () {
                              // TODO: Navegar a DetalleOrdenScreen(id: orden.id)
                            },
                            onActualizar: () {
                              // TODO: Abrir modal de cambio de estado
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

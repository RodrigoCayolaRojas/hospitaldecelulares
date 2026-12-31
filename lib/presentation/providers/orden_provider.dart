import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock_orden_repository.dart';
import '../../data/repositories/orden_repository.dart';
import '../../domain/models.dart';

/// Override este provider en `main.dart` con `ApiOrdenRepository` cuando
/// el backend REST esté listo. Toda la app consume esta abstracción.
final ordenRepositoryProvider = Provider<OrdenRepository>((ref) {
  return MockOrdenRepository();
});

/// Estado completo de órdenes pendientes (no entregadas).
/// Se carga al iniciar la app y se refresca manualmente vía ref.invalidate.
class OrdenesState {
  final AsyncValue<List<OrdenDeReparacion>> ordenes;
  final Set<FiltroDashboard> filtrosActivos;

  const OrdenesState({
    required this.ordenes,
    this.filtrosActivos = const {},
  });

  OrdenesState copyWith({
    AsyncValue<List<OrdenDeReparacion>>? ordenes,
    Set<FiltroDashboard>? filtrosActivos,
  }) {
    return OrdenesState(
      ordenes: ordenes ?? this.ordenes,
      filtrosActivos: filtrosActivos ?? this.filtrosActivos,
    );
  }
}

/// Identificadores de los filtros del Dashboard.
enum FiltroDashboard {
  urgent,
  mobile,
  laptops,
  pcs,
  parlante,
  impresora,
  enDiagnostico,
  listo;

  /// Etiqueta legible en español para mostrar en la UI.
  String get displayName {
    switch (this) {
      case FiltroDashboard.urgent:
        return 'Urgente';
      case FiltroDashboard.mobile:
        return 'Teléfono';
      case FiltroDashboard.laptops:
        return 'Laptop';
      case FiltroDashboard.pcs:
        return 'PC';
      case FiltroDashboard.parlante:
        return 'Parlante';
      case FiltroDashboard.impresora:
        return 'Impresora';
      case FiltroDashboard.enDiagnostico:
        return 'En diagnóstico';
      case FiltroDashboard.listo:
        return 'Listo';
    }
  }
}

class OrdenesNotifier extends StateNotifier<OrdenesState> {
  OrdenesNotifier(this._repo)
      : super(const OrdenesState(
          ordenes: AsyncValue.loading(),
          filtrosActivos: {},
        )) {
    _cargar();
  }

  final OrdenRepository _repo;

  Future<void> _cargar() async {
    state = state.copyWith(ordenes: const AsyncValue.loading());
    try {
      final data = await _repo.obtenerOrdenes(
        estadosExcluidos: const [EstadoOrden.entregado],
      );
      state = state.copyWith(ordenes: AsyncValue.data(data));
    } catch (e, st) {
      state = state.copyWith(ordenes: AsyncValue.error(e, st));
    }
  }

  Future<void> refrescar() => _cargar();

  void toggleFiltro(FiltroDashboard f) {
    final nuevos = Set<FiltroDashboard>.from(state.filtrosActivos);
    if (nuevos.contains(f)) {
      nuevos.remove(f);
    } else {
      nuevos.add(f);
    }
    state = state.copyWith(filtrosActivos: nuevos);
  }

  /// Filtra combinando todos los filtros activos (intersección AND).
  List<OrdenDeReparacion> aplicarFiltros(List<OrdenDeReparacion> base) {
    if (state.filtrosActivos.isEmpty) return base;
    return base.where((o) {
      for (final f in state.filtrosActivos) {
        switch (f) {
          case FiltroDashboard.urgent:
            if (o.nivelUrgencia != NivelUrgencia.urgente) return false;
            break;
          case FiltroDashboard.mobile:
            if (o.dispositivo.tipo != TipoDispositivo.mobile) return false;
            break;
          case FiltroDashboard.laptops:
            if (o.dispositivo.tipo != TipoDispositivo.laptop) return false;
            break;
          case FiltroDashboard.pcs:
            if (o.dispositivo.tipo != TipoDispositivo.pc) return false;
            break;
          case FiltroDashboard.parlante:
            if (o.dispositivo.tipo != TipoDispositivo.parlante) return false;
            break;
          case FiltroDashboard.impresora:
            if (o.dispositivo.tipo != TipoDispositivo.impresora) return false;
            break;
          case FiltroDashboard.enDiagnostico:
            if (o.estado != EstadoOrden.enDiagnostico) return false;
            break;
          case FiltroDashboard.listo:
            if (o.estado != EstadoOrden.listo) return false;
            break;
        }
      }
      return true;
    }).toList();
  }

  Future<OrdenDeReparacion> cambiarEstado(
    String id,
    EstadoOrden nuevo, {
    String? nota,
  }) async {
    final actualizada = await _repo.actualizarEstado(id, nuevo, nota: nota);
    await refrescar();
    return actualizada;
  }
}

final ordenesProvider =
    StateNotifierProvider<OrdenesNotifier, OrdenesState>((ref) {
  return OrdenesNotifier(ref.read(ordenRepositoryProvider));
});

/// Helper: devuelve la lista filtrada lista para pintar.
final ordenesFiltradasProvider = Provider<List<OrdenDeReparacion>>((ref) {
  final state = ref.watch(ordenesProvider);
  final data = state.ordenes.valueOrNull ?? const <OrdenDeReparacion>[];
  return ref.read(ordenesProvider.notifier).aplicarFiltros(data);
});

/// Helper: cantidad de órdenes pendientes (sin filtrar).
final contadorPendientesProvider = Provider<int>((ref) {
  final state = ref.watch(ordenesProvider);
  return state.ordenes.valueOrNull?.length ?? 0;
});

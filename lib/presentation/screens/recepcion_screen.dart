import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../data/services/buscador_modelo_probable.dart';
import '../../data/services/escaneo_dispositivo_service.dart';
import '../../domain/analizador_busqueda_modelo.dart';
import '../../domain/enums.dart';
import '../../domain/modelo_probable.dart';
import '../widgets/accion_principal_boton.dart';
import '../widgets/boton_cuadrado.dart';
import '../widgets/campo_sugerencias.dart';
import '../widgets/campo_texto.dart';
import '../widgets/miniatura_foto.dart';
import '../widgets/seccion_card.dart';
import 'lens_screen.dart';

/// Pantalla de Recepción: formulario de ingreso del equipo al taller.
/// Es la pantalla de inicio del flujo operativo.
class RecepcionScreen extends StatefulWidget {
  const RecepcionScreen({super.key});

  @override
  State<RecepcionScreen> createState() => _RecepcionScreenState();
}

class _RecepcionScreenState extends State<RecepcionScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controladores de cliente
  final _nombreCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  // Dispositivo
  final _imeiCtrl = TextEditingController();
  final _marcaCtrl = TextEditingController();
  final _modeloCtrl = TextEditingController();
  TipoDispositivo _tipoSeleccionado = TipoDispositivo.mobile;

  // Problema
  final _problemaCtrl = TextEditingController();

  // Evidencia (URLs futuras o paths locales tomados con cámara)
  final List<File> _fotosLocales = [];

  // Urgencia
  bool _urgente = false;

  // Escaneo de marca/modelo con cámara + OCR + búsqueda probable (tipo Lens)
  final _escaneoService = EscaneoDispositivoService();
  final _buscador = BuscadorModeloProbable();

  /// Texto de la fase actual mientras se escanea (null = inactivo).
  String? _faseEscaneo;

  /// Últimos modelos probables encontrados en la búsqueda web.
  List<CandidatoModelo> _candidatosProbables = const [];

  // Catálogos de sugerencias (mock; en producción vendrán del Repository).
  // El usuario puede escribir cualquier otro valor: los campos son editables.
  static const _marcasPorTipo = <TipoDispositivo, List<String>>{
    TipoDispositivo.mobile: [
      'Apple',
      'Samsung',
      'Xiaomi',
      'Motorola',
      'Huawei',
      'Honor',
      'Oppo',
      'Vivo',
      'Realme',
      'OnePlus',
      'Google',
      'Nokia',
      'Sony',
      'LG',
      'ZTE',
      'TCL',
      'Tecno',
      'Infinix',
    ],
    TipoDispositivo.laptop: [
      'Dell',
      'HP',
      'Lenovo',
      'Asus',
      'Acer',
      'Apple',
      'MSI',
      'Toshiba',
      'Huawei',
      'Microsoft',
      'Samsung',
    ],
    TipoDispositivo.pc: [
      'Dell',
      'HP',
      'Lenovo',
      'Asus',
      'Acer',
      'MSI',
      'Apple',
      'Custom',
    ],
    TipoDispositivo.parlante: [
      'JBL',
      'Bose',
      'Sony',
      'Anker',
      'Marshall',
      'Harman Kardon',
      'Xiaomi',
      'LG',
      'Logitech',
    ],
    TipoDispositivo.impresora: [
      'HP',
      'Epson',
      'Canon',
      'Brother',
      'Xerox',
      'Ricoh',
      'Kyocera',
      'Lexmark',
      'Pantum',
      'OKI',
    ],
  };

  static const _modelosPorMarca = <String, List<String>>{
    // Teléfonos
    'Apple': [
      'iPhone 13',
      'iPhone 14',
      'iPhone 15 Pro',
      'iPhone 15 Pro Max',
      'iPad 10',
      'MacBook Air M2',
      'MacBook Pro M3',
    ],
    'Samsung': [
      'Galaxy S22',
      'Galaxy S23',
      'Galaxy A54',
      'Galaxy A52s 5G',
      'Galaxy A14',
      'Galaxy Z Flip 5',
    ],
    'Xiaomi': [
      'Redmi Note 12',
      'Redmi Note 13 Pro',
      'Redmi 13C',
      'POCO X5 Pro',
      'Xiaomi 13',
    ],
    'Motorola': [
      'Moto G Power',
      'Moto G84 5G',
      'Edge 30',
      'Edge 40 Neo',
    ],
    'Huawei': ['P40', 'Nova 11', 'MateBook D15'],
    'Honor': ['Honor X8b', 'Honor Magic5 Lite'],
    'Oppo': ['OPPO A78', 'Reno 10'],
    'Vivo': ['Vivo Y36', 'Vivo V29'],
    'Realme': ['realme C55', 'realme 11 Pro'],
    'OnePlus': ['OnePlus 11', 'OnePlus Nord 3'],
    'Google': ['Pixel 7a', 'Pixel 8 Pro'],
    'Nokia': ['Nokia G21', 'Nokia 105'],
    'Sony': ['Xperia 10 V', 'WH-1000XM5', 'SRS-XB33'],
    'LG': ['LG K62', 'LG XBOOM'],
    'ZTE': ['Blade A53', 'Axon 40'],
    'TCL': ['TCL 40 SE'],
    'Tecno': ['Spark 10 Pro', 'Camon 20'],
    'Infinix': ['Note 30 Pro', 'Hot 30'],
    // Laptops / PCs
    'Dell': ['XPS 13', 'Inspiron 15', 'OptiPlex 7090', 'Latitude 5420'],
    'HP': [
      'Pavilion 14',
      'EliteBook 840',
      'ProDesk 600',
      'LaserJet Pro M404dn',
      'DeskJet 2720',
      'Smart Tank 515',
      'OfficeJet Pro 8025',
    ],
    'Lenovo': ['ThinkPad X1', 'IdeaPad 3', 'ThinkCentre M70'],
    'Asus': ['ZenBook 14', 'ROG Strix G15', 'VivoBook 15'],
    'Acer': ['Aspire 5', 'Nitro 5', 'Predator Helios'],
    'MSI': ['Katana GF66', 'Modern 14'],
    'Toshiba': ['Satellite Pro', 'Dynabook Tecra'],
    'Microsoft': ['Surface Laptop 5', 'Surface Pro 9'],
    'Custom': ['PC Clon', 'Servidor torre'],
    // Parlantes
    'JBL': [
      'Flip 6',
      'Charge 5',
      'Go 3',
      'PartyBox 310',
      'Tune 510BT',
      'Xtreme 3',
    ],
    'Bose': ['SoundLink Flex', 'SoundLink Revolve', 'Home Speaker 300'],
    'Anker': ['Soundcore Motion+', 'Soundcore Boost', 'Soundcore Mini'],
    'Marshall': ['Emberton', 'Stanmore II', 'Acton III', 'Willen'],
    'Harman Kardon': ['Aura Studio 3', 'Onyx Studio 7', 'Go+Play'],
    'Logitech': ['Z407', 'Z313'],
    // Impresoras
    'Epson': [
      'EcoTank L3250',
      'EcoTank L1250',
      'EcoTank L5590',
      'WorkForce WF-2830',
    ],
    'Canon': [
      'PIXMA TS3320',
      'PIXMA G3110',
      'MAXIFY GX6010',
      'imageCLASS MF3010',
    ],
    'Brother': ['DCP-L2550DW', 'MFC-L2710DW', 'HL-L2350DW'],
    'Xerox': ['WorkCentre 3225', 'VersaLink C405', 'Phaser 3020'],
    'Ricoh': ['SP 210', 'MP 2014', 'IM C3000'],
    'Kyocera': ['ECOSYS M2040dn', 'TASKalfa 2553ci'],
    'Lexmark': ['B2236dw', 'MB2236adw', 'CX331adwe'],
    'Pantum': ['M6500NW', 'P2500W', 'BM5100ADW'],
    'OKI': ['MB472dnw', 'C332dn'],
  };

  List<String> get _marcasDisponibles =>
      _marcasPorTipo[_tipoSeleccionado] ?? const [];

  List<String> get _modelosDisponibles {
    final marca = _marcaCtrl.text.trim().toLowerCase();
    if (marca.isEmpty) return const [];
    for (final entry in _modelosPorMarca.entries) {
      if (entry.key.toLowerCase() == marca) return entry.value;
    }
    return const [];
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _telefonoCtrl.dispose();
    _emailCtrl.dispose();
    _imeiCtrl.dispose();
    _marcaCtrl.dispose();
    _modeloCtrl.dispose();
    _problemaCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Escaneo de dispositivo: OCR + búsqueda de modelo probable + Google Lens
  // ---------------------------------------------------------------------------

  Future<ImageSource?> _elegirOrigenFoto() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto con la cámara'),
              subtitle: const Text('Apunta al equipo, su caja o etiqueta'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir una foto de la galería'),
              subtitle: const Text('Útil si ya la tomaste o la descargaste'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _escanearDispositivo() async {
    final origen = await _elegirOrigenFoto();
    if (origen == null || !mounted) return;

    FocusScope.of(context).unfocus();
    setState(() => _faseEscaneo = 'ANALIZANDO IMAGEN...');

    ResultadoEscaneoDispositivo? resultado;
    ResultadoBusquedaModelo? busqueda;
    try {
      resultado = await _escaneoService.escanear(origen: origen);
      if (!mounted) return;
      if (resultado == null) return; // El usuario canceló cámara/galería.

      setState(() => _faseEscaneo = 'BUSCANDO MODELO PROBABLE...');
      busqueda = await _buscador.buscar(
        textoOcr: resultado.textoReconocido,
        marca: resultado.marca,
        modelo: resultado.modelo,
      );
      if (!mounted) return;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('No se pudo escanear: $e'),
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _faseEscaneo = null);
    }

    final candidatos = busqueda.candidatos;
    final detectado = resultado;

    // Lo detectado por OCR se copia de una vez al formulario; si la búsqueda
    // web encuentra un modelo comercial mejor (p. ej. a partir de SM-A528B),
    // el usuario puede elegirlo en la hoja de resultados.
    setState(() {
      _candidatosProbables = candidatos;
      if (detectado.marca != null) _marcaCtrl.text = detectado.marca!;
      if (detectado.modelo != null) _modeloCtrl.text = detectado.modelo!;
    });

    final seleccion = await _mostrarResultadosEscaneo(
      resultado: detectado,
      candidatos: candidatos,
    );
    if (!mounted || seleccion == null) return;

    if (seleccion is CandidatoModelo) {
      _aplicarCandidato(seleccion);
    } else if (seleccion == 'lens') {
      await _abrirConLens(detectado);
    }
  }

  Future<Object?> _mostrarResultadosEscaneo({
    required ResultadoEscaneoDispositivo resultado,
    required List<CandidatoModelo> candidatos,
  }) {
    return showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _HojaResultadoEscaneo(
        resultado: resultado,
        candidatos: candidatos,
      ),
    );
  }

  Future<void> _abrirConLens(ResultadoEscaneoDispositivo resultado) async {
    final bytes = resultado.imagenBytes;
    if (bytes == null) return;
    final candidato = await Navigator.of(context).push<CandidatoModelo>(
      MaterialPageRoute(
        builder: (_) => LensScreen(
          imagenBytes: bytes,
          marcaEsperada: resultado.marca,
          textoReferencia: resultado.textoReconocido,
        ),
      ),
    );
    if (!mounted || candidato == null) return;
    _aplicarCandidato(candidato);
  }

  void _aplicarCandidato(CandidatoModelo candidato) {
    FocusScope.of(context).unfocus();
    setState(() {
      _marcaCtrl.text = candidato.marca;
      _modeloCtrl.text = candidato.modelo;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success,
        content: Text('Modelo aplicado: ${candidato.nombreCompleto}'),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Resto del formulario
  // ---------------------------------------------------------------------------

  void _agregarFotos() {
    // TODO: integrar image_picker -> ImagePicker().pickMultiImage(...)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('TODO: abrir galería/cámara')),
    );
  }

  void _quitarFoto(int index) {
    setState(() => _fotosLocales.removeAt(index));
  }

  void _seleccionarTipo(TipoDispositivo tipo) {
    setState(() {
      _tipoSeleccionado = tipo;
      _marcaCtrl.clear();
      _modeloCtrl.clear();
      _candidatosProbables = const [];
    });
  }

  Future<void> _registrarReparacion() async {
    FocusScope.of(context).unfocus();
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    final marca = _marcaCtrl.text.trim();
    final modelo = _modeloCtrl.text.trim();

    // TODO: emitir orden al Repository -> API REST -> MySQL
    // Por ahora solo confirmamos.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success,
        content: Text(
          'Orden registrada para ${_nombreCtrl.text.trim()} ($marca $modelo)',
        ),
      ),
    );
    _formKey.currentState?.reset();
    setState(() {
      _fotosLocales.clear();
      _marcaCtrl.clear();
      _modeloCtrl.clear();
      _urgente = false;
      _candidatosProbables = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.local_hospital, color: Colors.white),
            SizedBox(width: 8),
            Text('Hospital de Celulares',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, size: 30),
            tooltip: 'Perfil',
            onPressed: () {},
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SeccionCliente(
              nombreCtrl: _nombreCtrl,
              telefonoCtrl: _telefonoCtrl,
              emailCtrl: _emailCtrl,
            ),
            const SizedBox(height: 16),
            _SeccionDispositivo(
              imeiCtrl: _imeiCtrl,
              marcaCtrl: _marcaCtrl,
              modeloCtrl: _modeloCtrl,
              faseEscaneo: _faseEscaneo,
              onScan: _escanearDispositivo,
              tipoSeleccionado: _tipoSeleccionado,
              onTipoChanged: _seleccionarTipo,
              marcasDisponibles: _marcasDisponibles,
              onMarcaChanged: (_) => setState(() {}),
              modelosDisponibles: _modelosDisponibles,
              candidatosProbables: _candidatosProbables,
              onUsarCandidato: _aplicarCandidato,
            ),
            const SizedBox(height: 16),
            _SeccionEvidencia(
              fotos: _fotosLocales,
              onAgregar: _agregarFotos,
              onQuitar: _quitarFoto,
            ),
            const SizedBox(height: 16),
            _SeccionProblema(
              problemaCtrl: _problemaCtrl,
              urgente: _urgente,
              onUrgenteChanged: (v) => setState(() => _urgente = v),
            ),
            const SizedBox(height: 24),
            AccionPrincipalBoton(
              texto: 'REGISTRAR REPARACIÓN',
              icono: Icons.save_outlined,
              onPressed: _registrarReparacion,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hoja con los resultados del escaneo: OCR + modelos probables + Google Lens
// ---------------------------------------------------------------------------

class _HojaResultadoEscaneo extends StatelessWidget {
  const _HojaResultadoEscaneo({
    required this.resultado,
    required this.candidatos,
  });

  final ResultadoEscaneoDispositivo resultado;
  final List<CandidatoModelo> candidatos;

  @override
  Widget build(BuildContext context) {
    final bytes = resultado.imagenBytes;
    final maxAlto = MediaQuery.of(context).size.height * 0.86;
    final textoOcr = resultado.textoReconocido.trim();
    final detectadoOcr = [
      if (resultado.marca != null) resultado.marca!,
      if (resultado.modelo != null) resultado.modelo!,
    ].join(' · ');

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxAlto),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.center_focus_strong, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Resultado del escaneo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Revisa lo detectado en la foto y elige el modelo correcto.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (bytes != null && bytes.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  bytes,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ],
            if (resultado.hayDeteccion) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentLight.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.document_scanner_outlined,
                        color: AppColors.accentDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Detectado en la foto (OCR)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detectadoOcr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Se copió al formulario. Si es un código o no es '
                            'correcto, elige una coincidencia de abajo.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.travel_explore,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    candidatos.isEmpty
                        ? 'Búsqueda de modelo probable'
                        : 'Modelos probables (${candidatos.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (candidatos.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'No se encontraron coincidencias en la búsqueda web. '
                  'Puedes probar con Google Lens o cerrar y escribir los '
                  'datos a mano.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              )
            else
              ...candidatos.map(
                (c) => _TarjetaCandidato(
                  candidato: c,
                  onUsar: () => Navigator.pop(context, c),
                ),
              ),
            if (textoOcr.isNotEmpty) ...[
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  title: const Text(
                    'Texto leído en la foto',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        textoOcr,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: bytes == null
                    ? null
                    : () => Navigator.pop(context, 'lens'),
                icon: const Icon(Icons.center_focus_strong),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text('PROBAR CON GOOGLE LENS'),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primaryLight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar y editar manualmente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaCandidato extends StatelessWidget {
  const _TarjetaCandidato({required this.candidato, required this.onUsar});

  final CandidatoModelo candidato;
  final VoidCallback onUsar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onUsar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.search,
                      size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidato.nombreCompleto,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${candidato.fuente} · '
                        '${candidato.porcentajeCoincidencia} % de coincidencia',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                TextButton(
                  onPressed: onUsar,
                  child: const Text('Usar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-secciones extraídas como widgets privados para mantener legible
// el build() principal. Aunque sean privados, cada una usa los Custom
// Widgets reutilizables (SeccionCard, CampoTexto, BotonCuadrado).
// ---------------------------------------------------------------------------

class _SeccionCliente extends StatelessWidget {
  final TextEditingController nombreCtrl;
  final TextEditingController telefonoCtrl;
  final TextEditingController emailCtrl;

  const _SeccionCliente({
    required this.nombreCtrl,
    required this.telefonoCtrl,
    required this.emailCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return SeccionCard(
      titulo: 'Datos del Cliente',
      icono: Icons.person_outline,
      child: Column(
        children: [
          CampoTexto(
            label: 'Nombre Completo',
            controller: nombreCtrl,
            hint: 'Ej. María Pérez',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
          ),
          CampoTexto(
            label: 'Teléfono',
            controller: telefonoCtrl,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) =>
                (v == null || v.trim().length < 6) ? 'Teléfono inválido' : null,
          ),
          CampoTexto(
            label: 'Email',
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Requerido';
              if (!RegExp(r'^[\w.\-]+@[\w.\-]+\.\w+$').hasMatch(v)) {
                return 'Email inválido';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}

class _SeccionDispositivo extends StatelessWidget {
  final TextEditingController imeiCtrl;
  final TextEditingController marcaCtrl;
  final TextEditingController modeloCtrl;
  final String? faseEscaneo;
  final VoidCallback onScan;
  final TipoDispositivo tipoSeleccionado;
  final ValueChanged<TipoDispositivo> onTipoChanged;
  final List<String> marcasDisponibles;
  final ValueChanged<String> onMarcaChanged;
  final List<String> modelosDisponibles;
  final List<CandidatoModelo> candidatosProbables;
  final ValueChanged<CandidatoModelo> onUsarCandidato;

  const _SeccionDispositivo({
    required this.imeiCtrl,
    required this.marcaCtrl,
    required this.modeloCtrl,
    required this.faseEscaneo,
    required this.onScan,
    required this.tipoSeleccionado,
    required this.onTipoChanged,
    required this.marcasDisponibles,
    required this.onMarcaChanged,
    required this.modelosDisponibles,
    required this.candidatosProbables,
    required this.onUsarCandidato,
  });

  @override
  Widget build(BuildContext context) {
    final escaneando = faseEscaneo != null;
    return SeccionCard(
      titulo: 'Datos del Dispositivo',
      icono: Icons.devices_other,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selector de tipo de equipo (chips en español).
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: TipoDispositivo.values.map((t) {
              final seleccionado = t == tipoSeleccionado;
              return ChoiceChip(
                label: Text(t.displayName),
                avatar: Icon(
                  t.icono,
                  size: 18,
                  color:
                      seleccionado ? AppColors.primary : AppColors.textSecondary,
                ),
                showCheckmark: false,
                selected: seleccionado,
                onSelected: (_) => onTipoChanged(t),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Botón de escaneo (cámara + OCR + búsqueda de modelo probable).
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: escaneando ? null : onScan,
              icon: escaneando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(Icons.center_focus_strong),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  escaneando ? faseEscaneo! : 'ESCANEAR MARCA Y MODELO',
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primaryLight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Toma una foto del equipo, su caja o etiqueta: leemos el texto y '
            'buscamos el modelo probable en internet. También puedes probar '
            'con Google Lens.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),

          // IMEI / Serie: opcional y siempre editable.
          TextField(
            controller: imeiCtrl,
            decoration: const InputDecoration(
              labelText: 'IMEI / Serie (opcional)',
              helperText: 'Déjalo vacío o edítalo después',
              helperMaxLines: 2,
              suffixIcon: Icon(Icons.edit_outlined),
            ),
          ),
          const SizedBox(height: 12),

          // Marca y modelo: editables, con sugerencias desplegables.
          // Se apilan en vertical para que se vea completo el modelo detectado.
          CampoSugerencias(
            controller: marcaCtrl,
            label: 'Marca',
            hint: 'Samsung',
            sugerencias: marcasDisponibles,
            onChanged: onMarcaChanged,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Indica la marca' : null,
          ),
          const SizedBox(height: 12),
          CampoSugerencias(
            controller: modeloCtrl,
            label: 'Modelo',
            hint: 'Galaxy A52s 5G',
            sugerencias: modelosDisponibles,
            textInputAction: TextInputAction.done,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Indica el modelo' : null,
          ),

          // Coincidencias de la última búsqueda probable.
          if (candidatosProbables.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.travel_explore, size: 16, color: AppColors.primary),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Modelos probables (toca para usar)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final c in candidatosProbables)
                  ActionChip(
                    avatar: const Icon(Icons.search,
                        size: 15, color: AppColors.primary),
                    label: Text(
                      c.nombreCompleto,
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: AppColors.surfaceVariant,
                    side: const BorderSide(color: AppColors.border),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () => onUsarCandidato(c),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SeccionEvidencia extends StatelessWidget {
  final List<File> fotos;
  final VoidCallback onAgregar;
  final ValueChanged<int> onQuitar;

  const _SeccionEvidencia({
    required this.fotos,
    required this.onAgregar,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    return SeccionCard(
      titulo: 'Evidencia fotográfica',
      icono: Icons.camera_alt_outlined,
      child: SizedBox(
        height: 116,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: fotos.length + 1, // +1 = botón AGREGAR FOTOS
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            if (i == fotos.length) {
              return BotonCuadrado(
                texto: 'AGREGAR FOTOS',
                icono: Icons.add_a_photo,
                onPressed: onAgregar,
              );
            }
            return MiniaturaFoto(
              file: fotos[i],
              onEliminar: () => onQuitar(i),
            );
          },
        ),
      ),
    );
  }
}

class _SeccionProblema extends StatelessWidget {
  final TextEditingController problemaCtrl;
  final bool urgente;
  final ValueChanged<bool> onUrgenteChanged;

  const _SeccionProblema({
    required this.problemaCtrl,
    required this.urgente,
    required this.onUrgenteChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SeccionCard(
      titulo: 'Problema Reportado',
      icono: Icons.report_problem_outlined,
      child: Column(
        children: [
          CampoTexto(
            label: 'Describe la falla reportada por el cliente',
            controller: problemaCtrl,
            maxLines: 4,
            textInputAction: TextInputAction.newline,
            validator: (v) =>
                (v == null || v.trim().length < 5) ? 'Describe el problema' : null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: urgente,
            onChanged: onUrgenteChanged,
            title: const Text('Marcar como URGENTE'),
            secondary: Icon(
              Icons.priority_high,
              color: urgente ? AppColors.error : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

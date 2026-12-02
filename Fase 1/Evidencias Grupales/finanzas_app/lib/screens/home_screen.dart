import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../ui/finanzas_palette.dart';
import '../ui/glass_surface.dart';
import '../models/categoria.dart';
import '../models/meta_ahorro.dart';
import '../models/presupuesto.dart';
import '../models/transaccion.dart';
import '../services/financial_achievements.dart';
import '../services/financial_insights.dart';
import 'add_transaction_screen.dart';
import 'categories_screen.dart';
import 'savings_goals_screen.dart';
import 'transaction_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _db = DatabaseHelper.instance;
  static const _detectorChannel = MethodChannel(
    'com.capstone.finanzas_app/detector',
  );

  static const _background = FinanzasPalette.background;
  static const _surface = FinanzasPalette.backgroundElevated;
  static const _cyan = FinanzasPalette.cyan;
  static const _emerald = FinanzasPalette.income;
  static const _violet = FinanzasPalette.violetSoft;
  static const _danger = FinanzasPalette.expense;
  static const _text = FinanzasPalette.text;
  static const _muted = FinanzasPalette.textMuted;

  double _ingresos = 0;
  double _gastos = 0;
  double _ingresosMes = 0;
  double _gastosMes = 0;
  double _gastosMesAnterior = 0;
  Map<String, double> _gastosPorCategoriaMes = {};
  List<Transaccion> _movimientos = [];
  List<Presupuesto> _presupuestos = [];
  List<MetaAhorro> _metasAhorro = [];
  Map<int, Categoria> _categoriasPorId = {};
  bool _cargando = true;
  String? _errorCarga;
  bool _detectorActivo = false;
  bool _ocultarSaldo = false;
  int _seccionActual = 0;
  String _filtroActividad = 'Todos';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detectorChannel.setMethodCallHandler((call) async {
      if (call.method == 'transaccionAutomaticaRegistrada') {
        await _cargarDatos();
      }
    });
    _cargarDatos();
    _cargarEstadoDetector();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detectorChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cargarEstadoDetector();
      _cargarDatos();
    }
  }

  Future<void> _cargarEstadoDetector() async {
    if (!Platform.isAndroid) return;
    try {
      final activo =
          await _detectorChannel.invokeMethod<bool>('detectorActivo') ?? false;
      if (mounted) setState(() => _detectorActivo = activo);
    } on PlatformException {
      // El detector solo existe en Android.
    } on MissingPluginException {
      // Permite trabajar con la aplicación en escritorio.
    }
  }

  Future<void> _activarDetector() async {
    try {
      await _detectorChannel.invokeMethod<void>('abrirAjustesDetector');
    } on PlatformException {
      if (mounted) _mensaje('No se pudieron abrir los ajustes.');
    } on MissingPluginException {
      if (mounted) _mensaje('Disponible solo en Android.');
    }
  }

  Future<void> _cargarDatos() async {
    if (mounted) setState(() => _cargando = true);
    try {
      final mes = _mesClave(DateTime.now());
      final mesAnterior = _mesClave(
        DateTime(DateTime.now().year, DateTime.now().month - 1),
      );
      final categorias = await _db.getCategorias();
      final ingresos = await _db.getTotalPorTipo('ingreso');
      final gastos = await _db.getTotalPorTipo('gasto');
      final ingresosMes = await _db.getTotalPorTipo('ingreso', mes: mes);
      final gastosMes = await _db.getTotalPorTipo('gasto', mes: mes);
      final gastosMesAnterior = await _db.getTotalPorTipo(
        'gasto',
        mes: mesAnterior,
      );
      final porCategoria = await _db.getGastosPorCategoria(mes: mes);
      final movimientos = await _db.getTransacciones();
      final presupuestos = await _db.getPresupuestos(mes);
      final metasAhorro = await _db.getMetasAhorro();
      if (!mounted) return;
      setState(() {
        _categoriasPorId = {for (final item in categorias) item.id!: item};
        _ingresos = ingresos;
        _gastos = gastos;
        _ingresosMes = ingresosMes;
        _gastosMes = gastosMes;
        _gastosMesAnterior = gastosMesAnterior;
        _gastosPorCategoriaMes = porCategoria;
        _movimientos = movimientos;
        _presupuestos = presupuestos;
        _metasAhorro = metasAhorro;
        _errorCarga = null;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorCarga = 'No se pudieron cargar tus datos.';
      });
    }
  }

  Future<void> _irAAgregar({String? tipoInicial}) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(tipoInicial: tipoInicial),
      ),
    );
    if (resultado == true) _cargarDatos();
  }

  Future<void> _verDetalle(Transaccion transaccion) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(
          transaccion: transaccion,
          categoriaInicial: _categoriasPorId[transaccion.categoriaId],
        ),
      ),
    );
    if (resultado == true) _cargarDatos();
  }

  Future<void> _abrirCategorias() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const CategoriesScreen()),
    );
    if (mounted) _cargarDatos();
  }

  Future<void> _abrirMetasAhorro() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const SavingsGoalsScreen()),
    );
    if (mounted) _cargarDatos();
  }

  Future<void> _reiniciarDatosPrueba() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Reiniciar datos de prueba?'),
        content: const Text(
          'Se eliminarán todos los ingresos, gastos, presupuestos y metas de ahorro. Tus categorías se conservarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              foregroundColor: const Color(0xFFFF8F87),
            ),
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _db.reiniciarDatosDePrueba();
    await _cargarDatos();
    if (mounted) {
      _mensaje('Datos de prueba reiniciados. Tu saldo quedó en \$0.');
    }
  }

  Future<void> _cargarEjemploDemostracion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cargar ejemplo de 6 meses?'),
        content: const Text(
          'Se reemplazarán los movimientos, presupuestos y metas actuales por un ejemplo con sueldo, gastos, presupuesto y ahorro.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cargar ejemplo'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    await _db.cargarEjemploDeSeisMeses();
    await _cargarDatos();
    if (mounted) {
      setState(() => _seccionActual = 0);
      _mensaje('Ejemplo cargado: 6 meses de ingresos, gastos y ahorro.');
    }
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1A2A30),
        content: Text(texto),
      ),
    );
  }

  String _mesClave(DateTime fecha) =>
      '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}';

  String _mesLegible(DateTime fecha) {
    const meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return '${meses[fecha.month - 1]} ${fecha.year}';
  }

  String _fmt(double valor) {
    final entero = valor.round();
    final texto = entero.abs().toString();
    final salida = StringBuffer();
    for (var index = 0; index < texto.length; index++) {
      if (index > 0 && (texto.length - index) % 3 == 0) salida.write('.');
      salida.write(texto[index]);
    }
    return '${entero < 0 ? '-' : ''}\$$salida';
  }

  double? _montoDesdeTexto(String texto) {
    final limpio = texto
        .trim()
        .replaceAll(r'$', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpio);
  }

  Future<void> _gestionarPresupuesto([Presupuesto? existente]) async {
    final categoriasGasto =
        _categoriasPorId.values
            .where((categoria) => categoria.tipo == 'gasto')
            .toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));
    if (categoriasGasto.isEmpty) {
      _mensaje('Primero crea una categoría de gasto.');
      return;
    }

    var categoriaId = existente?.categoriaId ?? categoriasGasto.first.id!;
    final monto = TextEditingController(
      text: existente == null ? '' : existente.montoLimite.round().toString(),
    );
    String? error;
    final resultado = await showDialog<_DatosPresupuesto>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, actualizar) => AlertDialog(
          title: Text(
            existente == null ? 'Nuevo presupuesto' : 'Editar presupuesto',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: categoriaId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: categoriasGasto
                    .map(
                      (categoria) => DropdownMenuItem(
                        value: categoria.id,
                        child: Text(categoria.nombre),
                      ),
                    )
                    .toList(),
                onChanged: (valor) {
                  if (valor != null) actualizar(() => categoriaId = valor);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: monto,
                autofocus: existente == null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Límite mensual',
                  prefixText: r'$ ',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 9),
                Text(
                  error!,
                  style: const TextStyle(color: _danger, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            if (existente != null)
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const _DatosPresupuesto.eliminar()),
                style: TextButton.styleFrom(foregroundColor: _danger),
                child: const Text('Eliminar'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final limite = _montoDesdeTexto(monto.text);
                if (limite == null || limite <= 0) {
                  actualizar(() => error = 'Ingresa un límite válido.');
                  return;
                }
                Navigator.pop(
                  context,
                  _DatosPresupuesto(
                    categoriaId: categoriaId,
                    montoLimite: limite,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _cyan,
                foregroundColor: _background,
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => monto.dispose());
    if (resultado == null) return;

    if (resultado.eliminar) {
      await _db.deletePresupuesto(existente!.id!);
      await _cargarDatos();
      if (mounted) _mensaje('Presupuesto eliminado.');
      return;
    }

    if (existente != null && existente.categoriaId != resultado.categoriaId) {
      await _db.deletePresupuesto(existente.id!);
    }
    await _db.insertOrUpdatePresupuesto(
      Presupuesto(
        categoriaId: resultado.categoriaId,
        montoLimite: resultado.montoLimite,
        mes: _mesClave(DateTime.now()),
      ),
    );
    await _cargarDatos();
    if (mounted) _mensaje('Presupuesto guardado.');
  }

  IconData _iconoCategoria(String? nombre) {
    final texto = (nombre ?? '').toLowerCase();
    if (texto.contains('comida') ||
        texto.contains('aliment') ||
        texto.contains('super')) {
      return Icons.shopping_basket_outlined;
    }
    if (texto.contains('transporte') || texto.contains('movilidad')) {
      return Icons.directions_bus_outlined;
    }
    if (texto.contains('salud')) return Icons.favorite_border_rounded;
    if (texto.contains('ocio') || texto.contains('entreten')) {
      return Icons.movie_outlined;
    }
    if (texto.contains('sueldo')) return Icons.payments_outlined;
    return Icons.category_outlined;
  }

  double get _saldo => _ingresos - _gastos;
  double get _limiteTotal =>
      _presupuestos.fold<double>(0, (suma, item) => suma + item.montoLimite);
  double get _ahorroEnMetas =>
      _metasAhorro.fold<double>(0, (suma, meta) => suma + meta.montoActual);
  double get _objetivoAhorroTotal =>
      _metasAhorro.fold<double>(0, (suma, meta) => suma + meta.montoObjetivo);

  Map<String, double> get _gastosPromedioPorCategoriaSemestral =>
      FinancialInsights.averageCategoryExpenses(
        transactions: _movimientos,
        categoryNames: {
          for (final entry in _categoriasPorId.entries)
            entry.key: entry.value.nombre,
        },
        referenceDate: DateTime.now(),
      );

  List<MapEntry<String, double>> _categoriasPrincipales(
    Map<String, double> gastosPorCategoria,
  ) {
    final entradas = gastosPorCategoria.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entradas.take(3).toList();
  }

  List<_GastoMensual> _gastosUltimosSeisMeses() {
    const abreviaturas = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    final hoy = DateTime.now();
    final gastosPorMes = <String, double>{};
    for (final movimiento in _movimientos) {
      if (movimiento.tipo != 'gasto') continue;
      final fecha = DateTime.tryParse(movimiento.fecha);
      if (fecha == null) continue;
      final clave = _mesClave(fecha);
      gastosPorMes.update(
        clave,
        (total) => total + movimiento.monto,
        ifAbsent: () => movimiento.monto,
      );
    }
    return List.generate(6, (indice) {
      final fecha = DateTime(hoy.year, hoy.month - 5 + indice);
      final clave = _mesClave(fecha);
      return _GastoMensual(
        etiqueta: abreviaturas[fecha.month - 1],
        monto: gastosPorMes[clave] ?? 0,
        actual: indice == 5,
        fecha: fecha,
      );
    });
  }

  List<double> _tendenciaSemana() {
    final hoy = DateTime.now();
    final neto = List<double>.filled(7, 0);
    for (final movimiento in _movimientos) {
      final fecha = DateTime.tryParse(movimiento.fecha);
      if (fecha == null) continue;
      final diferencia = DateTime(
        hoy.year,
        hoy.month,
        hoy.day,
      ).difference(DateTime(fecha.year, fecha.month, fecha.day)).inDays;
      if (diferencia >= 0 && diferencia < 7) {
        neto[6 - diferencia] += movimiento.tipo == 'ingreso'
            ? movimiento.monto
            : -movimiento.monto;
      }
    }
    final netoSemana = neto.fold<double>(0, (suma, item) => suma + item);
    var acumulado = _saldo - netoSemana;
    final valores = <double>[acumulado];
    for (final item in neto) {
      acumulado += item;
      valores.add(acumulado);
    }
    return valores;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: _cyan))
          : _errorCarga != null
          ? _error()
          : IndexedStack(
              index: _seccionActual,
              children: [_inicio(), _actividad(), _presupuesto(), _perfil()],
            ),
      floatingActionButton: _seccionActual < 2 ? _botonFlotante() : null,
      bottomNavigationBar: _navegacionInferior(),
    );
  }

  Widget _botonFlotante() => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: FinanzasPalette.actionGradient,
      boxShadow: [
        BoxShadow(
          color: _cyan.withValues(alpha: .32),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: FloatingActionButton(
      heroTag: 'nuevo_movimiento',
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _background,
      onPressed: _irAAgregar,
      child: const Icon(Icons.add_rounded, size: 29),
    ),
  );

  Widget _navegacionInferior() => GlassSurface(
    padding: EdgeInsets.zero,
    radius: 0,
    blurSigma: 14,
    color: _surface.withValues(alpha: .88),
    borderColor: Colors.white.withValues(alpha: .07),
    child: NavigationBar(
      height: 76,
      selectedIndex: _seccionActual,
      onDestinationSelected: (indice) =>
          setState(() => _seccionActual = indice),
      backgroundColor: Colors.transparent,
      indicatorColor: _cyan.withValues(alpha: .18),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected) ? _cyan : _muted,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
        ),
      ),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Inicio',
        ),
        NavigationDestination(
          icon: Icon(Icons.swap_horiz_outlined),
          selectedIcon: Icon(Icons.swap_horiz_rounded),
          label: 'Actividad',
        ),
        NavigationDestination(
          icon: Icon(Icons.donut_small_outlined),
          selectedIcon: Icon(Icons.donut_small_rounded),
          label: 'Presupuesto',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Perfil',
        ),
      ],
    ),
  );

  Widget _error() => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: _glass(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: _cyan, size: 36),
            const SizedBox(height: 10),
            Text(_errorCarga!, style: const TextStyle(color: _text)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _cargarDatos,
              style: FilledButton.styleFrom(backgroundColor: _cyan),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _inicio() {
    return RefreshIndicator(
      color: _cyan,
      backgroundColor: _surface,
      onRefresh: _cargarDatos,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
        children: [
          _saludo(),
          const SizedBox(height: 18),
          _hero(),
          const SizedBox(height: 24),
          _tituloSeccion('Acciones rápidas'),
          const SizedBox(height: 10),
          _accionesRapidas(),
          const SizedBox(height: 26),
          _tituloSeccion('Asistente financiero'),
          const SizedBox(height: 10),
          _asistenteFinanciero(),
          const SizedBox(height: 24),
          _tituloSeccion('Tus logros', accion: '4 desafíos'),
          const SizedBox(height: 10),
          _logrosFinancieros(),
          const SizedBox(height: 24),
          _tituloSeccion('Salud financiera'),
          const SizedBox(height: 10),
          _saludFinanciera(),
          const SizedBox(height: 26),
          _tituloSeccion('Gastos por mes'),
          const SizedBox(height: 10),
          _gastosMensuales(),
          const SizedBox(height: 24),
          _resumenGastosPorCategoria(),
          const SizedBox(height: 24),
          _tituloSeccion(
            'Movimientos recientes',
            accion: 'Ver todos',
            onTap: () => setState(() => _seccionActual = 1),
          ),
          const SizedBox(height: 10),
          _listaMovimientos(_movimientos.take(3).toList()),
        ],
      ),
    );
  }

  Widget _saludo() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hola, Tomás',
              style: TextStyle(
                color: _text,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.1,
              ),
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _detectorActivo ? _emerald : _muted,
                    shape: BoxShape.circle,
                    boxShadow: _detectorActivo
                        ? [
                            BoxShadow(
                              color: _emerald.withValues(alpha: .55),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  _detectorActivo
                      ? 'Detector automático activo'
                      : 'Detector automático inactivo',
                  style: TextStyle(
                    color: _detectorActivo ? _emerald : _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      _iconoCircular(
        Icons.notifications_none_rounded,
        _detectorActivo ? null : _activarDetector,
        'Notificaciones',
      ),
    ],
  );

  Widget _hero() => _glass(
    conBlur: true,
    padding: EdgeInsets.zero,
    borderColor: _cyan.withValues(alpha: .42),
    child: Container(
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 17),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.55, -.85),
          radius: 1.35,
          colors: [
            _cyan.withValues(alpha: .17),
            const Color(0xD9122028),
            const Color(0xE5091117),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Patrimonio disponible',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Tooltip(
                message: _ocultarSaldo ? 'Mostrar saldo' : 'Ocultar saldo',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _ocultarSaldo = !_ocultarSaldo),
                    customBorder: const CircleBorder(),
                    child: _cerebroDigital(
                      size: 96,
                      accent: _cyan,
                      semanticLabel: _ocultarSaldo
                          ? 'Cerebro Digital: mostrar saldo'
                          : 'Cerebro Digital: ocultar saldo',
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                _ocultarSaldo ? '••••••••' : _fmt(_saldo),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 43,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.7,
                ),
              ),
            ),
          ),
          Text(
            _mesLegible(DateTime.now()),
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 104,
            width: double.infinity,
            child: CustomPaint(
              painter: _BalanceTrendPainter(_tendenciaSemana()),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniMetrica('Ingresos', _fmt(_ingresosMes), _emerald),
              const SizedBox(width: 8),
              _miniMetrica('Gastos', _fmt(_gastosMes), _danger),
              const SizedBox(width: 8),
              _miniMetrica(
                'Ahorro total',
                _fmt(_ahorroEnMetas),
                _violet,
                onTap: _abrirMetasAhorro,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _cerebroDigital({
    required double size,
    required Color accent,
    required String semanticLabel,
  }) => Semantics(
    image: true,
    label: semanticLabel,
    child: SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .42),
              blurRadius: size * .28,
              spreadRadius: -size * .10,
            ),
          ],
        ),
        child: RepaintBoundary(
          child: Image.asset(
            'assets/images/digital_brain_v1.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    ),
  );

  Widget _miniMetrica(
    String titulo,
    String valor,
    Color color, {
    VoidCallback? onTap,
  }) => Expanded(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            border: Border.all(color: color.withValues(alpha: .20)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  valor,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    shadows: [
                      Shadow(
                        color: color.withValues(alpha: .34),
                        blurRadius: 9,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _accionesRapidas() => Row(
    children: [
      Expanded(
        child: _accion(
          Icons.remove_rounded,
          'Añadir gasto',
          () => _irAAgregar(tipoInicial: 'gasto'),
          color: _danger,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: _accion(
          Icons.add_rounded,
          'Añadir ingreso',
          () => _irAAgregar(tipoInicial: 'ingreso'),
          color: _emerald,
        ),
      ),
    ],
  );

  Widget _accion(
    IconData icono,
    String texto,
    VoidCallback onTap, {
    Color color = _cyan,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        height: 59,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: .28),
              color.withValues(alpha: .13),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: color.withValues(alpha: .34)),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .11),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, color: color, size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                texto,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _gastosMensuales() {
    final meses = _gastosUltimosSeisMeses();
    final maximo = meses.fold<double>(
      0,
      (actual, mes) => math.max(actual, mes.monto).toDouble(),
    );
    final totalSemestre = meses.fold<double>(
      0,
      (actual, mes) => actual + mes.monto,
    );
    final promedio = meses.isEmpty ? 0.0 : totalSemestre / meses.length;
    final comparacion = FinancialInsights.compareMonthlyExpenses(
      currentMonth: _gastosMes,
      previousMonth: _gastosMesAnterior,
    );
    final variacion = _gastosMesAnterior == 0
        ? null
        : (comparacion.difference / _gastosMesAnterior * 100).toStringAsFixed(
            1,
          );
    return _glass(
      conBlur: true,
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 13),
      color: const Color(0xD9112028),
      borderColor: _violet.withValues(alpha: .42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            maximo == 0
                ? 'Aún no hay gastos registrados'
                : '${_fmt(_gastosMes)} gastados este mes',
            style: const TextStyle(
              color: _text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            maximo == 0
                ? 'Registra gastos para activar tu historial mensual.'
                : 'Total últimos 6 meses: ${_fmt(totalSemestre)}',
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (maximo > 0) ...[
            const SizedBox(height: 3),
            Text(
              'Promedio mensual: ${_fmt(promedio)}',
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (variacion != null) ...[
            const SizedBox(height: 4),
            Text(
              '${comparacion.isSaving ? '↓' : '↑'} $variacion% vs. mes pasado',
              style: TextStyle(
                color: comparacion.isSaving ? _emerald : _danger,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 146,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: meses
                  .map((mes) => _barraGastoMensual(mes, maximo))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraGastoMensual(_GastoMensual mes, double maximo) {
    final fraccion = maximo == 0 ? 0.0 : mes.monto / maximo;
    final colorBase = mes.actual ? _cyan : _violet;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Semantics(
          button: true,
          label: 'Ver gastos de ${mes.etiqueta}',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _mostrarMovimientosDelMes(mes),
              borderRadius: BorderRadius.circular(14),
              child: Column(
                children: [
                  SizedBox(
                    height: 23,
                    child: mes.actual
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _cyan,
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: [
                                BoxShadow(
                                  color: _cyan.withValues(alpha: .46),
                                  blurRadius: 11,
                                ),
                              ],
                            ),
                            child: const Text(
                              'Actual',
                              style: TextStyle(
                                color: _background,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _fmtCompacto(mes.monto),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: mes.actual ? FinanzasPalette.cyanSoft : _muted,
                      fontSize: mes.actual ? 11 : 10,
                      fontWeight: mes.actual
                          ? FontWeight.w900
                          : FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    height: math.max(10, fraccion * 73),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: mes.actual
                            ? [FinanzasPalette.cyanSoft, _cyan]
                            : [
                                const Color(0xFFA586F8),
                                const Color(0xFF5E5DC7),
                              ],
                      ),
                      border: Border.all(
                        color: colorBase.withValues(alpha: .60),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: mes.actual
                          ? [
                              BoxShadow(
                                color: _cyan.withValues(alpha: .40),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    mes.etiqueta,
                    style: TextStyle(
                      color: mes.actual ? _cyan : _muted,
                      fontSize: 12,
                      fontWeight: mes.actual
                          ? FontWeight.w900
                          : FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Transaccion> _movimientosDelMes(DateTime mes) {
    final movimientos = _movimientos.where((movimiento) {
      if (movimiento.tipo != 'gasto') return false;
      final fecha = DateTime.tryParse(movimiento.fecha);
      return fecha != null &&
          fecha.year == mes.year &&
          fecha.month == mes.month;
    }).toList()..sort((a, b) => b.fecha.compareTo(a.fecha));
    return movimientos;
  }

  Future<void> _mostrarMovimientosDelMes(_GastoMensual mes) async {
    final movimientos = _movimientosDelMes(mes.fecha);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .72,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: const BoxDecoration(
            color: Color(0xFF0D171E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: Color(0x6655F4EE))),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _muted.withValues(alpha: .58),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gastos de ${mes.etiqueta} ${mes.fecha.year}',
                          style: const TextStyle(
                            color: _text,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_fmt(mes.monto)} registrados',
                          style: const TextStyle(
                            color: _cyan,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded, color: _text),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: movimientos.isEmpty
                    ? const Center(
                        child: Text(
                          'No hay movimientos registrados este mes.',
                          style: TextStyle(color: _muted, fontSize: 14),
                        ),
                      )
                    : ListView.separated(
                        itemCount: movimientos.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: _muted.withValues(alpha: .14),
                        ),
                        itemBuilder: (context, indice) {
                          final movimiento = movimientos[indice];
                          final categoria =
                              _categoriasPorId[movimiento.categoriaId];
                          final descripcion =
                              movimiento.descripcion.trim().isEmpty
                              ? movimiento.fecha
                              : movimiento.descripcion;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _verDetalle(movimiento);
                            },
                            leading: CircleAvatar(
                              backgroundColor: _danger.withValues(alpha: .15),
                              child: Icon(
                                _iconoCategoria(categoria?.nombre),
                                color: _danger,
                              ),
                            ),
                            title: Text(
                              categoria?.nombre ?? 'Sin categoría',
                              style: const TextStyle(
                                color: _text,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              descripcion,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: _muted),
                            ),
                            trailing: Text(
                              '-${_fmt(movimiento.monto)}',
                              style: const TextStyle(
                                color: _danger,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logrosFinancieros() {
    final achievements = FinancialAchievements.evaluate(
      totalTransactions: _movimientos.length,
      budgetCount: _presupuestos.length,
      savingsGoalCount: _metasAhorro.length,
      monthlyIncome: _ingresosMes,
      monthlyExpenses: _gastosMes,
    );
    final unlocked = achievements
        .where((achievement) => achievement.unlocked)
        .length;

    return _glass(
      conBlur: true,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      color: const Color(0xD9112028),
      borderColor: _violet.withValues(alpha: .35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _violet.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: _violet,
                  size: 19,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Pequeños hábitos, grandes avances',
                  style: TextStyle(
                    color: _text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$unlocked/4',
                style: const TextStyle(
                  color: _violet,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: achievements.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, index) => _tarjetaLogro(achievements[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaLogro(FinancialAchievement achievement) {
    final configuracion = switch (achievement.id) {
      'active-tracking' => (Icons.edit_note_rounded, _cyan),
      'first-budget' => (Icons.account_balance_wallet_rounded, _violet),
      'saving-goal' => (Icons.flag_rounded, _emerald),
      _ => (Icons.insights_rounded, const Color(0xFFFFB24C)),
    };
    final accent = achievement.unlocked ? configuracion.$2 : _muted;

    return Container(
      width: 166,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: achievement.unlocked
            ? configuracion.$2.withValues(alpha: .10)
            : Colors.white.withValues(alpha: .04),
        border: Border.all(color: accent.withValues(alpha: .32)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .16),
                  shape: BoxShape.circle,
                ),
                child: Icon(configuracion.$1, size: 17, color: accent),
              ),
              const Spacer(),
              if (achievement.unlocked)
                Icon(Icons.check_circle_rounded, color: accent, size: 18),
            ],
          ),
          const Spacer(),
          Text(
            achievement.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            achievement.progressText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: achievement.progressRatio,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: .10),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _saludFinanciera() {
    final limite = _limiteTotal;
    final usoPresupuesto = limite <= 0
        ? 0.0
        : (_gastosMes / limite).clamp(0.0, 1.0).toDouble();
    final porcentajePresupuesto = (usoPresupuesto * 100).round();
    final presupuestoCritico = limite > 0 && usoPresupuesto >= .85;
    final colorPresupuesto = presupuestoCritico
        ? const Color(0xFFFFB24C)
        : _cyan;
    final ahorroTotal = _ahorroEnMetas;
    final objetivoAhorro = _objetivoAhorroTotal;

    return Row(
      children: [
        Expanded(
          child: _tarjetaSalud(
            title: 'Presupuesto',
            value: limite <= 0 ? 'Sin límite' : '$porcentajePresupuesto% usado',
            detail: limite <= 0
                ? 'Crea un límite por categoría'
                : 'Quedan ${_fmt(math.max(0.0, limite - _gastosMes))}',
            accent: colorPresupuesto,
            progress: usoPresupuesto,
            onTap: () => setState(() => _seccionActual = 2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _tarjetaSalud(
            title: 'Ahorro total',
            value: _fmt(ahorroTotal),
            detail: _metasAhorro.isEmpty
                ? 'Crea una meta de ahorro'
                : '${_metasAhorro.length} metas · objetivo ${_fmt(objetivoAhorro)}',
            accent: _emerald,
            progress: objetivoAhorro <= 0
                ? 0
                : (ahorroTotal / objetivoAhorro).clamp(0.0, 1.0).toDouble(),
            onTap: _abrirMetasAhorro,
          ),
        ),
      ],
    );
  }

  Widget _tarjetaSalud({
    required String title,
    required String value,
    required String detail,
    required Color accent,
    required double progress,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        height: 184,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xD9112028),
          border: Border.all(color: accent.withValues(alpha: .30)),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .08),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _cerebroDigital(
                  size: 60,
                  accent: accent,
                  semanticLabel: 'Cerebro Digital: $title',
                ),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  color: accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  shadows: [
                    Shadow(
                      color: accent.withValues(alpha: .30),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: .10),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String _fmtCompacto(double valor) {
    if (valor <= 0) return r'$0';
    if (valor >= 1000000) return '\$${(valor / 1000000).toStringAsFixed(1)}M';
    return '\$${(valor / 1000).round()}k';
  }

  Widget _asistenteFinanciero() {
    final insights = FinancialInsights.analyze(
      monthlyIncome: _ingresosMes,
      monthlyExpenses: _gastosMes,
      categoryExpenses: _gastosPorCategoriaMes,
      totalBudget: _limiteTotal,
    );
    return _glass(
      conBlur: true,
      padding: EdgeInsets.zero,
      color: const Color(0xDC101D25),
      borderColor: _cyan.withValues(alpha: .42),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 9),
            child: Row(
              children: [
                _cerebroDigital(
                  size: 70,
                  accent: _cyan,
                  semanticLabel: 'Auri, asistente financiero analizando datos',
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Consejo de Auri',
                        style: TextStyle(
                          color: _text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Asistente local · tus datos no salen del dispositivo.',
                        style: TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ...insights.take(1).map(_tarjetaInsight),
        ],
      ),
    );
  }

  Widget _tarjetaInsight(FinancialInsight insight) {
    final configuracion = switch (insight.kind) {
      FinancialInsightKind.budgetAlert => (
        Icons.warning_amber_rounded,
        _danger,
      ),
      FinancialInsightKind.categoryFocus => (
        Icons.pie_chart_outline_rounded,
        _violet,
      ),
      FinancialInsightKind.savingProgress => (Icons.savings_outlined, _emerald),
      FinancialInsightKind.overspending => (
        Icons.trending_down_rounded,
        _danger,
      ),
      FinancialInsightKind.startTracking => (Icons.edit_note_rounded, _cyan),
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 11),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .055),
        border: Border.all(color: configuracion.$2.withValues(alpha: .12)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(configuracion.$1, color: configuracion.$2, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    color: _text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  insight.message,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumenGastosPorCategoria() {
    final gastosPromedio = _gastosPromedioPorCategoriaSemestral;
    final totalActual = _gastosPorCategoriaMes.values.fold<double>(
      0,
      (sum, amount) => sum + amount,
    );
    final promedioMensual = gastosPromedio.values.fold<double>(
      0,
      (sum, amount) => sum + amount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSeccion('Gastos por categoría'),
        const SizedBox(height: 10),
        _distribucion(
          total: totalActual,
          gastosPorCategoria: _gastosPorCategoriaMes,
          titulo: 'Este mes',
          etiquetaTotal: 'GASTADO',
          emptyTitle: 'Aún no hay gastos este mes',
          emptyMessage: 'Registra movimientos para visualizar su distribución.',
          accent: _cyan,
        ),
        const SizedBox(height: 12),
        _distribucion(
          total: promedioMensual,
          gastosPorCategoria: gastosPromedio,
          titulo: 'Promedio por categoría · últimos 6 meses',
          etiquetaTotal: 'PROM. MENSUAL',
          emptyTitle: 'Aún no hay historial de gastos',
          emptyMessage: 'Registra gastos para conocer tus hábitos financieros.',
          accent: _violet,
        ),
      ],
    );
  }

  Widget _distribucion({
    required double total,
    required Map<String, double> gastosPorCategoria,
    required String titulo,
    required String etiquetaTotal,
    required String emptyTitle,
    required String emptyMessage,
    required Color accent,
  }) {
    if (total == 0) {
      return _vacio(Icons.donut_small_outlined, emptyTitle, emptyMessage);
    }
    final principales = _categoriasPrincipales(gastosPorCategoria)
        .take(3)
        .toList();
    final colores = <Color>[_cyan, _emerald, _violet];
    final valores = principales.map((item) => item.value).toList();
    final totalPrincipales = valores.fold<double>(
      0,
      (suma, item) => suma + item,
    );
    final restante = math.max(0.0, total - totalPrincipales);
    if (restante > 0) valores.add(restante);
    final coloresDona = [...colores, if (restante > 0) _muted];
    return _glass(
      conBlur: true,
      padding: const EdgeInsets.all(16),
      color: const Color(0xD9112028),
      borderColor: accent.withValues(alpha: .25),
      child: Row(
        children: [
          SizedBox(
            width: 126,
            height: 126,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(126),
                  painter: _SpendingRingPainter(valores, coloresDona),
                ),
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xF00C171E),
                    border: Border.all(color: _text.withValues(alpha: .30)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xAA000000),
                        blurRadius: 12,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        child: Text(
                          _fmt(total),
                          style: const TextStyle(
                            color: _text,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        child: Text(
                          etiquetaTotal,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: _text,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ...principales.asMap().entries.map((item) {
                  final indice = item.key;
                  final entrada = item.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colores[indice],
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: colores[indice].withValues(alpha: .42),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            entrada.key,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFD3E4E4),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${(entrada.value / total * 100).round()}%',
                          style: const TextStyle(
                            color: _text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (restante > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _muted,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Otros',
                            style: TextStyle(
                              color: Color(0xFFD3E4E4),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${(restante / total * 100).round()}%',
                          style: const TextStyle(
                            color: _text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actividad() {
    final filtrados = _movimientos.where((item) {
      switch (_filtroActividad) {
        case 'Gastos':
          return item.tipo == 'gasto';
        case 'Ingresos':
          return item.tipo == 'ingreso';
        case 'Automáticos':
          return item.origen == 'automatico';
        default:
          return true;
      }
    }).toList();
    return RefreshIndicator(
      color: _cyan,
      backgroundColor: _surface,
      onRefresh: _cargarDatos,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
        children: [
          _cabecera('Actividad', 'Todo lo que entra y sale de tu dinero.'),
          const SizedBox(height: 15),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Todos', 'Gastos', 'Ingresos', 'Automáticos'].map((
                filtro,
              ) {
                final seleccionado = _filtroActividad == filtro;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filtro),
                    selected: seleccionado,
                    onSelected: (_) =>
                        setState(() => _filtroActividad = filtro),
                    selectedColor: _cyan.withValues(alpha: .18),
                    backgroundColor: Colors.white.withValues(alpha: .055),
                    side: BorderSide(
                      color: seleccionado
                          ? _cyan.withValues(alpha: .35)
                          : Colors.white.withValues(alpha: .1),
                    ),
                    labelStyle: TextStyle(
                      color: seleccionado ? const Color(0xFFB0FFF5) : _muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_detectorActivo && _filtroActividad != 'Gastos') ...[
            const SizedBox(height: 15),
            _alertaDetector(),
          ],
          const SizedBox(height: 18),
          if (filtrados.isEmpty)
            _vacio(
              Icons.receipt_long_outlined,
              'No hay movimientos para mostrar',
              'Registra uno nuevo o cambia el filtro seleccionado.',
            )
          else
            _listaMovimientos(filtrados, mostrarOrigen: true),
        ],
      ),
    );
  }

  Widget _alertaDetector() => _glass(
    padding: const EdgeInsets.all(13),
    color: const Color(0xFF12332F),
    borderColor: _emerald.withValues(alpha: .25),
    child: Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: _cyan.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: _cyan, size: 19),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detección automática lista',
                style: TextStyle(
                  color: _text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Las notificaciones compatibles aparecen en esta lista.',
                style: TextStyle(color: Color(0xFF9FC5BD), fontSize: 9),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _presupuesto() {
    final mes = _mesClave(DateTime.now());
    final gastosPorId = <int, double>{};
    for (final movimiento in _movimientos) {
      if (movimiento.tipo == 'gasto' && movimiento.fecha.startsWith(mes)) {
        gastosPorId.update(
          movimiento.categoriaId,
          (valor) => valor + movimiento.monto,
          ifAbsent: () => movimiento.monto,
        );
      }
    }
    for (final presupuesto in _presupuestos) {
      gastosPorId.putIfAbsent(presupuesto.categoriaId, () => 0);
    }
    final categorias = gastosPorId.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final limite = _limiteTotal;
    final disponible = math.max(0.0, limite - _gastosMes).toDouble();
    final avance = limite == 0
        ? 0.0
        : (_gastosMes / limite).clamp(0.0, 1.0).toDouble();
    return RefreshIndicator(
      color: _cyan,
      backgroundColor: _surface,
      onRefresh: _cargarDatos,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
        children: [
          _cabecera(
            'Presupuesto',
            '${_mesLegible(DateTime.now())} · avanza sin sorpresas.',
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _gestionarPresupuesto,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar presupuesto por categoría'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _cyan,
              side: BorderSide(color: _cyan.withValues(alpha: .5)),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
          const SizedBox(height: 12),
          _glass(
            padding: const EdgeInsets.all(17),
            color: const Color(0xFF142A30),
            borderColor: _cyan.withValues(alpha: .25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Disponible para gastar',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  limite == 0 ? 'Sin límite definido' : _fmt(disponible),
                  style: const TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: avance,
                    minHeight: 8,
                    backgroundColor: const Color(0xFF294349),
                    valueColor: const AlwaysStoppedAnimation(_cyan),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  limite == 0
                      ? 'Agrega límites por categoría para activar el control.'
                      : 'Has usado ${_fmt(_gastosMes)} de ${_fmt(limite)}.',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          _tituloSeccion('Gasto por categoría'),
          const SizedBox(height: 9),
          if (categorias.isEmpty)
            _vacio(
              Icons.account_balance_wallet_outlined,
              'Aún no hay gastos este mes',
              'Los gastos que agregues aparecerán organizados aquí.',
            )
          else
            _glass(
              padding: EdgeInsets.zero,
              child: Column(
                children: categorias.map((entrada) {
                  final categoria = _categoriasPorId[entrada.key];
                  Presupuesto? presupuesto;
                  for (final item in _presupuestos) {
                    if (item.categoriaId == entrada.key) {
                      presupuesto = item;
                      break;
                    }
                  }
                  final maximo = presupuesto?.montoLimite ?? _gastosMes;
                  final fraccion = maximo == 0
                      ? 0.0
                      : (entrada.value / maximo).clamp(0.0, 1.0).toDouble();
                  return InkWell(
                    onTap: () => _gestionarPresupuesto(presupuesto),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _cyan.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              _iconoCategoria(categoria?.nombre),
                              color: _cyan,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoria?.nombre ?? 'Sin categoría',
                                  style: const TextStyle(
                                    color: _text,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  presupuesto == null
                                      ? '${_fmt(entrada.value)} gastado'
                                      : '${_fmt(entrada.value)} de ${_fmt(presupuesto.montoLimite)}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 9,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: fraccion,
                                    minHeight: 5,
                                    backgroundColor: const Color(0xFF294147),
                                    valueColor: AlwaysStoppedAnimation(
                                      fraccion >= 1 ? _danger : _cyan,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _fmt(entrada.value),
                            style: const TextStyle(
                              color: _text,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 21),
          _tituloSeccion(
            'Metas de ahorro',
            accion: 'Gestionar',
            onTap: _abrirMetasAhorro,
          ),
          const SizedBox(height: 9),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _abrirMetasAhorro,
              borderRadius: BorderRadius.circular(18),
              child: _glass(
                padding: const EdgeInsets.all(14),
                color: const Color(0xFF211E3A),
                borderColor: _violet.withValues(alpha: .25),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _violet.withValues(alpha: .17),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.flag_outlined,
                        color: Color(0xFFC8C1FF),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ahorro total en metas',
                            style: TextStyle(
                              color: _text,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _fmt(_ahorroEnMetas),
                            style: const TextStyle(
                              color: Color(0xFFC8C1FF),
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (_metasAhorro.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${_metasAhorro.length} metas · objetivo ${_fmt(_objetivoAhorroTotal)}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gestionar metas de ahorro',
                      onPressed: _abrirMetasAhorro,
                      icon: const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFFC8C1FF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _perfil() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
    children: [
      _cabecera('Perfil', 'Tu espacio personal.'),
      const SizedBox(height: 16),
      _glass(
        padding: const EdgeInsets.all(19),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _cyan.withValues(alpha: .14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _cyan.withValues(alpha: .40),
                  width: 2,
                ),
              ),
              child: const Text(
                'T',
                style: TextStyle(
                  color: Color(0xFF9EFFF4),
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Tomás García',
              style: TextStyle(
                color: _text,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Control de finanzas personales',
              style: TextStyle(color: _muted, fontSize: 10),
            ),
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: _cyan.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _emerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _detectorActivo
                        ? 'Automatización activada'
                        : 'Automatización pendiente',
                    style: const TextStyle(
                      color: Color(0xFFB2FFF4),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 21),
      _tituloSeccion('Configuración'),
      const SizedBox(height: 9),
      _opciones([
        _Opcion(
          Icons.notifications_active_outlined,
          'Detección automática',
          _detectorActivo
              ? 'Notificaciones bancarias autorizadas'
              : 'Actívala para registrar movimientos',
          _activarDetector,
        ),
        _Opcion(
          Icons.category_outlined,
          'Categorías',
          '${_categoriasPorId.length} categorías disponibles',
          _mostrarCategorias,
        ),
        _Opcion(
          Icons.calendar_month_outlined,
          'Periodo de resumen',
          _mesLegible(DateTime.now()),
          () => _mensaje('El resumen usa el mes en curso.'),
        ),
      ]),
      if (kDebugMode) ...[
        const SizedBox(height: 21),
        _tituloSeccion('Modo pruebas'),
        const SizedBox(height: 9),
        _opciones([
          _Opcion(
            Icons.auto_graph_rounded,
            'Cargar ejemplo de 6 meses',
            'Agrega sueldo, gastos, presupuesto y ahorro',
            _cargarEjemploDemostracion,
          ),
          _Opcion(
            Icons.restart_alt_rounded,
            'Reiniciar datos',
            'Borra movimientos, presupuestos y metas',
            _reiniciarDatosPrueba,
          ),
        ]),
      ],
      const SizedBox(height: 21),
      _tituloSeccion('Información'),
      const SizedBox(height: 9),
      _opciones([
        _Opcion(
          Icons.privacy_tip_outlined,
          'Privacidad y seguridad',
          'La información se almacena en el dispositivo',
          () => _mensaje('Tus movimientos se guardan de forma local.'),
        ),
        _Opcion(
          Icons.info_outline_rounded,
          'Acerca de Finanzas App',
          'Versión de demostración',
          () => _mensaje('Finanzas App · Proyecto Capstone'),
        ),
      ]),
    ],
  );

  Future<void> _mostrarCategorias() async {
    await _abrirCategorias();
  }

  Widget _opciones(List<_Opcion> opciones) => _glass(
    padding: EdgeInsets.zero,
    child: Column(
      children: opciones.asMap().entries.map((entrada) {
        final ultima = entrada.key == opciones.length - 1;
        final opcion = entrada.value;
        return Column(
          children: [
            Material(
              color: Colors.transparent,
              child: ListTile(
                onTap: opcion.onTap,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _cyan.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(opcion.icono, color: _cyan, size: 18),
                ),
                title: Text(
                  opcion.titulo,
                  style: const TextStyle(
                    color: _text,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  opcion.detalle,
                  style: const TextStyle(color: _muted, fontSize: 9),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: _muted,
                ),
              ),
            ),
            if (!ultima)
              Divider(
                height: 1,
                color: Colors.white.withValues(alpha: .08),
                indent: 16,
                endIndent: 16,
              ),
          ],
        );
      }).toList(),
    ),
  );

  Widget _cabecera(String titulo, String subtitulo) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                color: _text,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ),
      ),
      _iconoCircular(
        Icons.search_rounded,
        () => _mensaje('La búsqueda estará disponible próximamente.'),
        'Buscar',
      ),
    ],
  );

  Widget _iconoCircular(IconData icono, VoidCallback? onTap, String tooltip) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .06),
          border: Border.all(color: Colors.white.withValues(alpha: .12)),
          borderRadius: BorderRadius.circular(99),
        ),
        child: IconButton(
          onPressed: onTap,
          tooltip: tooltip,
          icon: Icon(icono, color: const Color(0xFFD8F0ED), size: 20),
        ),
      );

  Widget _tituloSeccion(String titulo, {String? accion, VoidCallback? onTap}) =>
      Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              color: _cyan,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(
                color: _text,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (accion != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: _cyan,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                accion,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      );

  Widget _listaMovimientos(
    List<Transaccion> movimientos, {
    bool mostrarOrigen = false,
  }) {
    if (movimientos.isEmpty) {
      return _vacio(
        Icons.receipt_long_outlined,
        'Aún no hay movimientos',
        'Registra un gasto o ingreso para comenzar.',
      );
    }
    return _glass(
      conBlur: true,
      padding: EdgeInsets.zero,
      color: _surface.withValues(alpha: .86),
      child: Column(
        children: movimientos.asMap().entries.map((entrada) {
          final index = entrada.key;
          final item = entrada.value;
          final categoria = _categoriasPorId[item.categoriaId];
          final gasto = item.tipo == 'gasto';
          return Column(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _verDetalle(item),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: (gasto ? _danger : _emerald).withValues(
                              alpha: .14,
                            ),
                            border: Border.all(
                              color: (gasto ? _danger : _emerald).withValues(
                                alpha: .19,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            item.origen == 'automatico'
                                ? Icons.account_balance_outlined
                                : _iconoCategoria(categoria?.nombre),
                            color: gasto ? _danger : _emerald,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                categoria?.nombre ?? 'Sin categoría',
                                style: const TextStyle(
                                  color: _text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                mostrarOrigen && item.origen == 'automatico'
                                    ? '${item.institucion ?? 'Movimiento automático'} · Importado'
                                    : (item.descripcion.isEmpty
                                          ? item.fecha
                                          : item.descripcion),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${gasto ? '-' : '+'}${_fmt(item.monto)}',
                          style: TextStyle(
                            color: gasto ? _danger : _emerald,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (index != movimientos.length - 1)
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: .08),
                  indent: 69,
                  endIndent: 15,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _vacio(IconData icono, String titulo, String detalle) => _glass(
    padding: const EdgeInsets.all(22),
    child: Column(
      children: [
        Icon(icono, color: _cyan, size: 31),
        const SizedBox(height: 9),
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _text,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detalle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _glass({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
    Color? color,
    Color? borderColor,
    bool conBlur = false,
    double radio = 19,
  }) {
    final superficie = color ?? _surface.withValues(alpha: .90);
    final borde = borderColor ?? Colors.white.withValues(alpha: .10);
    if (conBlur) {
      return GlassSurface(
        padding: padding,
        radius: radio,
        color: superficie,
        borderColor: borde,
        child: child,
      );
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(radio),
        border: Border.all(color: borde),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x12FFFFFF),
            blurRadius: 1,
            offset: Offset(-1, -1),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Opcion {
  const _Opcion(this.icono, this.titulo, this.detalle, this.onTap);

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;
}

class _DatosPresupuesto {
  const _DatosPresupuesto({
    required this.categoriaId,
    required this.montoLimite,
  }) : eliminar = false;

  const _DatosPresupuesto.eliminar()
    : categoriaId = 0,
      montoLimite = 0,
      eliminar = true;

  final int categoriaId;
  final double montoLimite;
  final bool eliminar;
}

class _GastoMensual {
  const _GastoMensual({
    required this.etiqueta,
    required this.monto,
    required this.actual,
    required this.fecha,
  });

  final String etiqueta;
  final double monto;
  final bool actual;
  final DateTime fecha;
}

class _BalanceTrendPainter extends CustomPainter {
  const _BalanceTrendPainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    const top = 8.0;
    const bottom = 13.0;
    final height = size.height - top - bottom;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = (maxValue - minValue).abs() < 1 ? 1.0 : maxValue - minValue;
    final guide = Paint()
      ..color = const Color(0x20DFFFFF)
      ..strokeWidth = 1;
    for (var index = 0; index < 3; index++) {
      canvas.drawLine(
        Offset(0, top + height * index / 2),
        Offset(size.width, top + height * index / 2),
        guide,
      );
    }
    final puntos = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = top + height * (1 - (values[index] - minValue) / range);
      puntos.add(Offset(x, y));
    }
    final linea = Path()..moveTo(puntos.first.dx, puntos.first.dy);
    if (puntos.length == 1) {
      linea.lineTo(puntos.first.dx + .1, puntos.first.dy);
    } else {
      for (var index = 1; index < puntos.length - 1; index++) {
        final actual = puntos[index];
        final siguiente = puntos[index + 1];
        final medio = Offset(
          (actual.dx + siguiente.dx) / 2,
          (actual.dy + siguiente.dy) / 2,
        );
        linea.quadraticBezierTo(actual.dx, actual.dy, medio.dx, medio.dy);
      }
      final penultimo = puntos[puntos.length - 2];
      final ultimo = puntos.last;
      linea.quadraticBezierTo(penultimo.dx, penultimo.dy, ultimo.dx, ultimo.dy);
    }
    final area = Path.from(linea)
      ..lineTo(puntos.last.dx, top + height)
      ..lineTo(puntos.first.dx, top + height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x6331F7F0), Color(0x0513B2B8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, top, size.width, height)),
    );
    canvas.drawPath(
      linea,
      Paint()
        ..color = const Color(0xFF36E9E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final punto in puntos) {
      canvas.drawCircle(punto, 7, Paint()..color = const Color(0x2B36E9E1));
      canvas.drawCircle(punto, 3, Paint()..color = const Color(0xFFE5FFFF));
    }
    canvas.drawCircle(
      puntos.last,
      10,
      Paint()..color = const Color(0x2636E9E1),
    );
    canvas.drawCircle(puntos.last, 5, Paint()..color = const Color(0xFF36E9E1));
    canvas.drawCircle(
      puntos.last,
      2.5,
      Paint()..color = const Color(0xFFF3FFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _BalanceTrendPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _SpendingRingPainter extends CustomPainter {
  const _SpendingRingPainter(this.values, this.colors);

  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 11;
    const stroke = 15.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFF203239)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final total = values.fold<double>(0, (suma, item) => suma + item);
    if (total == 0) return;
    const separacion = .14;
    var inicio = -math.pi / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var index = 0; index < values.length; index++) {
      final fraccion = values[index] / total;
      final barrido = math.max(.025, fraccion * math.pi * 2 - separacion);
      final color = colors[index % colors.length];
      canvas.drawArc(
        rect,
        inicio + separacion / 2,
        barrido,
        false,
        Paint()
          ..color = const Color(0xFF061015)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        rect,
        inicio + separacion / 2,
        barrido,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      inicio += fraccion * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(covariant _SpendingRingPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

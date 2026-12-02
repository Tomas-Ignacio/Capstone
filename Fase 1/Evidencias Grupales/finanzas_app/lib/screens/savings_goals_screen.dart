import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/aporte_ahorro.dart';
import '../models/meta_ahorro.dart';
import '../ui/finanzas_palette.dart';
import '../ui/glass_surface.dart';

class SavingsGoalsScreen extends StatefulWidget {
  const SavingsGoalsScreen({super.key});

  @override
  State<SavingsGoalsScreen> createState() => _SavingsGoalsScreenState();
}

class _SavingsGoalsScreenState extends State<SavingsGoalsScreen> {
  static const _surface = FinanzasPalette.backgroundElevated;
  static const _violet = FinanzasPalette.violetSoft;
  static const _emerald = FinanzasPalette.income;
  static const _text = FinanzasPalette.text;
  static const _muted = FinanzasPalette.textMuted;

  final _db = DatabaseHelper.instance;
  List<MetaAhorro> _metas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final metas = await _db.getMetasAhorro();
    if (!mounted) return;
    setState(() {
      _metas = metas;
      _cargando = false;
    });
  }

  double? _monto(String texto) {
    final limpio = texto
        .trim()
        .replaceAll(r'$', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpio);
  }

  String _fechaActual() {
    final hoy = DateTime.now();
    return '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
  }

  Future<void> _editarMeta([MetaAhorro? meta]) async {
    final nombre = TextEditingController(text: meta?.nombre ?? '');
    final objetivo = TextEditingController(
      text: meta == null ? '' : meta.montoObjetivo.round().toString(),
    );
    final actual = TextEditingController(
      text: meta == null || meta.montoActual == 0
          ? ''
          : meta.montoActual.round().toString(),
    );
    String? error;
    final resultado = await showDialog<MetaAhorro>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, actualizar) => AlertDialog(
          title: Text(meta == null ? 'Nueva meta de ahorro' : 'Editar meta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombre,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la meta',
                    hintText: 'Ej: Viaje, notebook, emergencia',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: objetivo,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monto objetivo',
                    prefixText: r'$ ',
                  ),
                ),
                const SizedBox(height: 12),
                if (meta == null)
                  TextField(
                    controller: actual,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Ahorro inicial (opcional)',
                      prefixText: r'$ ',
                      hintText: '0',
                    ),
                  ),
                if (error != null) ...[
                  const SizedBox(height: 9),
                  Text(
                    error!,
                    style: const TextStyle(
                      color: Color(0xFFFF8F87),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final montoObjetivo = _monto(objetivo.text);
                final montoActual = actual.text.trim().isEmpty
                    ? 0.0
                    : _monto(actual.text);
                if (nombre.text.trim().isEmpty ||
                    montoObjetivo == null ||
                    montoObjetivo <= 0 ||
                    montoActual == null ||
                    montoActual < 0) {
                  actualizar(
                    () => error = 'Completa un nombre y montos vÃ¡lidos.',
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  MetaAhorro(
                    id: meta?.id,
                    nombre: nombre.text.trim(),
                    montoObjetivo: montoObjetivo,
                    montoActual: meta?.montoActual ?? montoActual,
                    fechaCreacion: meta?.fechaCreacion ?? _fechaActual(),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _violet,
                foregroundColor: Colors.white,
              ),
              child: Text(meta == null ? 'Crear meta' : 'Guardar cambios'),
            ),
          ],
        ),
      ),
    );
    // El cierre de un diÃ¡logo termina antes de que su Ã¡rbol de TextField se
    // desmonte por completo. Esperar al siguiente frame evita una aserciÃ³n de
    // Flutter al liberar los controladores.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nombre.dispose();
      objetivo.dispose();
      actual.dispose();
    });
    if (resultado == null) return;
    if (meta == null) {
      await _db.insertMetaAhorro(resultado);
    } else {
      await _db.updateMetaAhorro(resultado);
    }
    await _cargar();
  }

  Future<void> _agregarAporte(MetaAhorro meta) async {
    if (meta.id == null) return;
    final monto = TextEditingController();
    final descripcion = TextEditingController();
    String? error;
    final resultado = await showDialog<AporteAhorro>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, actualizar) => AlertDialog(
          title: Text('Agregar aporte a ${meta.nombre}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: monto,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monto del aporte',
                    prefixText: r'$ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descripcion,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'DescripciÃ³n (opcional)',
                    hintText: 'Ej: Ahorro semanal',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 9),
                  Text(
                    error!,
                    style: const TextStyle(
                      color: Color(0xFFFF8F87),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final valor = _monto(monto.text);
                if (valor == null || valor <= 0) {
                  actualizar(() => error = 'Ingresa un monto vÃ¡lido.');
                  return;
                }
                Navigator.pop(
                  context,
                  AporteAhorro(
                    metaAhorroId: meta.id!,
                    monto: valor,
                    fecha: _fechaActual(),
                    descripcion: descripcion.text.trim(),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _emerald,
                foregroundColor: const Color(0xFF061013),
              ),
              child: const Text('Guardar aporte'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      monto.dispose();
      descripcion.dispose();
    });
    if (resultado == null) return;

    await _db.agregarAporteAhorro(resultado);
    await _cargar();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Aporte de ${_fmt(resultado.monto)} registrado.'),
        ),
      );
    }
  }

  Future<void> _eliminar(MetaAhorro meta) async {
    if (meta.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Â¿Eliminar meta?'),
        content: Text('EliminarÃ¡s la meta "${meta.nombre}".'),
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
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _db.deleteMetaAhorro(meta.id!);
    await _cargar();
  }

  String _fmt(double monto) {
    final texto = monto.round().abs().toString();
    final salida = StringBuffer();
    for (var i = 0; i < texto.length; i++) {
      if (i > 0 && (texto.length - i) % 3 == 0) salida.write('.');
      salida.write(texto[i]);
    }
    return r'$' + salida.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Metas de ahorro'),
        backgroundColor: Colors.transparent,
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: FinanzasPalette.actionGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _violet.withValues(alpha: .28),
              blurRadius: 17,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _editarMeta,
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: const Color(0xFF061013),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nueva meta'),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: _violet))
          : RefreshIndicator(
              color: _violet,
              backgroundColor: _surface,
              onRefresh: _cargar,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                children: [
                  const Text(
                    'Ahorra con un propÃ³sito',
                    style: TextStyle(
                      color: _text,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Define una meta y actualiza tu avance cuando guardes dinero.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 17),
                  if (_metas.isEmpty) _vacio() else ..._metas.map(_tarjetaMeta),
                ],
              ),
            ),
    );
  }

  Widget _tarjetaMeta(MetaAhorro meta) {
    final progreso = (meta.montoActual / meta.montoObjetivo)
        .clamp(0.0, 1.0)
        .toDouble();
    final completada = progreso >= 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _editarMeta(meta),
          borderRadius: BorderRadius.circular(19),
          child: GlassSurface(
            padding: EdgeInsets.zero,
            radius: 19,
            color: _surface.withValues(alpha: .88),
            borderColor: _violet.withValues(alpha: .33),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 39,
                        height: 39,
                        decoration: BoxDecoration(
                          color: _violet.withValues(alpha: .17),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          completada
                              ? Icons.verified_rounded
                              : Icons.savings_outlined,
                          color: completedColor(completada),
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          meta.nombre,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Eliminar meta',
                        onPressed: () => _eliminar(meta),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progreso,
                      minHeight: 9,
                      backgroundColor: const Color(0xFF29333E),
                      valueColor: AlwaysStoppedAnimation(
                        completedColor(completada),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _dato(
                          'Llevas',
                          _fmt(meta.montoActual),
                          _emerald,
                        ),
                      ),
                      Expanded(
                        child: _dato(
                          completada ? 'Completada' : 'Te falta',
                          completada
                              ? 'Â¡Meta lograda!'
                              : _fmt(meta.montoFaltante),
                          completedColor(completada),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${(progreso * 100).round()}% de ${_fmt(meta.montoObjetivo)} · Toca para editar',
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _agregarAporte(meta),
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 17,
                        ),
                        label: const Text('Aporte'),
                        style: TextButton.styleFrom(
                          foregroundColor: _emerald,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color completedColor(bool completada) => completada ? _emerald : _violet;

  Widget _dato(String etiqueta, String valor, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(etiqueta, style: const TextStyle(color: _muted, fontSize: 10)),
      const SizedBox(height: 2),
      Text(
        valor,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _vacio() => GlassSurface(
    padding: const EdgeInsets.all(26),
    color: _surface.withValues(alpha: .88),
    borderColor: _violet.withValues(alpha: .30),
    child: const Column(
      children: [
        Icon(Icons.flag_outlined, color: _violet, size: 34),
        SizedBox(height: 10),
        Text(
          'TodavÃ­a no tienes metas',
          style: TextStyle(color: _text, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 4),
        Text(
          'Crea una para visualizar tu avance y cuÃ¡nto te falta.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/categoria.dart';
import '../models/cuenta_financiera.dart';
import '../models/transaccion.dart';
import '../ui/finanzas_palette.dart';
import '../ui/glass_surface.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, this.tipoInicial});

  final String? tipoInicial;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _db = DatabaseHelper.instance;
  final _montoController = TextEditingController();
  final _descripcionController = TextEditingController();

  String _tipo = 'gasto';
  DateTime _fecha = DateTime.now();
  List<Categoria> _categorias = [];
  List<CuentaFinanciera> _cuentas = [];
  int? _categoriaIdSeleccionada;
  int _cuentaIdSeleccionada = 0;
  bool _guardando = false;

  static const Color teal = FinanzasPalette.cyan;
  static const Color success = FinanzasPalette.income;
  static const Color surface = FinanzasPalette.backgroundElevated;
  static const Color muted = FinanzasPalette.textMuted;

  @override
  void initState() {
    super.initState();
    if (widget.tipoInicial == 'ingreso') {
      _tipo = 'ingreso';
    }
    _cargarCategorias();
    _cargarCuentas();
  }

  Future<void> _cargarCategorias({int? seleccionarId}) async {
    final tipoSolicitado = _tipo;
    final categorias = await _db.getCategorias(tipo: tipoSolicitado);
    if (!mounted || tipoSolicitado != _tipo) return;
    setState(() {
      _categorias = categorias;
      if (seleccionarId != null &&
          categorias.any((c) => c.id == seleccionarId)) {
        _categoriaIdSeleccionada = seleccionarId;
      } else {
        _categoriaIdSeleccionada = categorias.isNotEmpty
            ? categorias.first.id
            : null;
      }
    });
  }

  void _cambiarTipo(String tipo) {
    setState(() => _tipo = tipo);
    _cargarCategorias();
  }

  Future<void> _cargarCuentas() async {
    final cuentas = await _db.getCuentasActivas();
    if (!mounted) return;
    setState(() => _cuentas = cuentas);
  }

  Future<void> _elegirFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (elegida != null) {
      setState(() => _fecha = elegida);
    }
  }

  String get _fechaIso {
    return '${_fecha.year.toString().padLeft(4, '0')}-'
        '${_fecha.month.toString().padLeft(2, '0')}-'
        '${_fecha.day.toString().padLeft(2, '0')}';
  }

  void _manejarSeleccionCategoria(int? valor) {
    setState(() => _categoriaIdSeleccionada = valor);
  }

  Future<void> _mostrarDialogoNuevaCategoria() async {
    final controller = TextEditingController();
    final nombre = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nueva categorÃ­a'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Ej: Mascotas, Salud, Arriendo...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (nombre == null || nombre.isEmpty) return;

    try {
      final nuevaCategoria = Categoria(nombre: nombre, tipo: _tipo);
      final nuevoId = await _db.insertCategoria(nuevaCategoria);
      if (!mounted) return;
      await _cargarCategorias(seleccionarId: nuevoId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CategorÃ­a "$nombre" creada y seleccionada')),
      );
    } catch (_) {
      if (mounted) {
        _mostrarError('No se pudo crear la categorÃ­a. Intenta nuevamente.');
      }
    }
  }

  Future<void> _mostrarDialogoNuevaCuenta() async {
    final institucion = TextEditingController();
    final cuenta = TextEditingController();
    String? error;
    final resultado = await showDialog<_NuevaCuenta>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, actualizar) => AlertDialog(
          title: const Text('Nueva cuenta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: institucion,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'InstituciÃ³n',
                    hintText: 'Ej: BancoEstado, Tenpo, Mercado Pago',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cuenta,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la cuenta',
                    hintText: 'Ej: CuentaRUT, Tarjeta principal',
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
                if (institucion.text.trim().isEmpty ||
                    cuenta.text.trim().isEmpty) {
                  actualizar(() => error = 'Completa instituciÃ³n y cuenta.');
                  return;
                }
                Navigator.pop(
                  context,
                  _NuevaCuenta(
                    institucion: institucion.text.trim(),
                    cuenta: cuenta.text.trim(),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: teal,
                foregroundColor: const Color(0xFF061013),
              ),
              child: const Text('Crear cuenta'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      institucion.dispose();
      cuenta.dispose();
    });
    if (resultado == null) return;

    try {
      final nuevaCuenta = await _db.crearCuentaConInstitucion(
        nombreInstitucion: resultado.institucion,
        nombreCuenta: resultado.cuenta,
      );
      await _cargarCuentas();
      if (!mounted) return;
      setState(() => _cuentaIdSeleccionada = nuevaCuenta.id ?? 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${nuevaCuenta.nombre} creada y seleccionada')),
      );
    } catch (_) {
      if (mounted) {
        _mostrarError('No se pudo crear la cuenta. Intenta nuevamente.');
      }
    }
  }

  Future<void> _guardar() async {
    final montoTexto = _montoController.text.trim();
    final monto = double.tryParse(montoTexto);

    if (monto == null || monto <= 0) {
      _mostrarError('Ingresa un monto vÃ¡lido');
      return;
    }
    if (_categoriaIdSeleccionada == null) {
      _mostrarError('Selecciona una categorÃ­a');
      return;
    }

    setState(() => _guardando = true);

    CuentaFinanciera? cuentaSeleccionada;
    for (final cuenta in _cuentas) {
      if (cuenta.id == _cuentaIdSeleccionada) {
        cuentaSeleccionada = cuenta;
        break;
      }
    }

    final transaccion = Transaccion(
      categoriaId: _categoriaIdSeleccionada!,
      monto: monto,
      fecha: _fechaIso,
      descripcion: _descripcionController.text.trim(),
      tipo: _tipo,
      origen: 'manual',
      estado: 'confirmado',
      cuentaId: cuentaSeleccionada?.id,
      institucion: cuentaSeleccionada?.institucionNombre,
    );

    try {
      await _db.insertTransaccion(transaccion);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _guardando = false);
        _mostrarError('No se pudo guardar el movimiento. Intenta nuevamente.');
      }
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Nuevo movimiento'),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: GlassSurface(
          padding: const EdgeInsets.all(18),
          borderColor: teal.withValues(alpha: .28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _tipoBoton('Gasto', 'gasto', teal)),
                  const SizedBox(width: 8),
                  Expanded(child: _tipoBoton('Ingreso', 'ingreso', success)),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Monto', style: TextStyle(fontSize: 12, color: muted)),
              TextField(
                controller: _montoController,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFF2FFFC),
                ),
                decoration: const InputDecoration(
                  prefixText: '\$ ',
                  prefixStyle: TextStyle(color: teal, fontSize: 28),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'CategorÃ­a',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey(_categoriaIdSeleccionada),
                      initialValue: _categoriaIdSeleccionada,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: surface,
                        border: OutlineInputBorder(borderSide: BorderSide.none),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: _categorias
                          .map(
                            (c) => DropdownMenuItem<int>(
                              value: c.id,
                              child: Text(c.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: _manejarSeleccionCategoria,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _mostrarDialogoNuevaCategoria,
                    icon: const Icon(Icons.add_circle, color: teal),
                    tooltip: 'Agregar nueva categorÃ­a',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Cuenta',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey(_cuentaIdSeleccionada),
                      initialValue: _cuentaIdSeleccionada,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: surface,
                        border: OutlineInputBorder(borderSide: BorderSide.none),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int>(
                          value: 0,
                          child: Text('Sin cuenta asociada'),
                        ),
                        ..._cuentas.map(
                          (cuenta) => DropdownMenuItem<int>(
                            value: cuenta.id,
                            child: Text(
                              cuenta.institucionNombre == null
                                  ? cuenta.nombre
                                  : '${cuenta.institucionNombre} · ${cuenta.nombre}',
                            ),
                          ),
                        ),
                      ],
                      onChanged: (valor) {
                        setState(() => _cuentaIdSeleccionada = valor ?? 0);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _mostrarDialogoNuevaCuenta,
                    icon: const Icon(
                      Icons.account_balance_outlined,
                      color: teal,
                    ),
                    tooltip: 'Agregar cuenta',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Fecha', style: TextStyle(fontSize: 12, color: muted)),
              const SizedBox(height: 4),
              InkWell(
                onTap: _elegirFecha,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _fechaIso,
                    style: const TextStyle(color: Color(0xFFF2FFFC)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'DescripciÃ³n (opcional)',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              TextField(
                controller: _descripcionController,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: surface,
                  border: OutlineInputBorder(borderSide: BorderSide.none),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  gradient: FinanzasPalette.actionGradient,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: teal.withValues(alpha: .26),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: const Color(0xFF021111),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar movimiento'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipoBoton(String label, String valor, Color colorActivo) {
    final activo = _tipo == valor;
    return OutlinedButton(
      onPressed: () => _cambiarTipo(valor),
      style: OutlinedButton.styleFrom(
        backgroundColor: activo ? colorActivo : surface,
        foregroundColor: activo
            ? const Color(0xFF06201E)
            : const Color(0xFFF2FFFC),
        side: BorderSide(color: activo ? colorActivo : const Color(0xFF22333A)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  @override
  void dispose() {
    _montoController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }
}

class _NuevaCuenta {
  const _NuevaCuenta({required this.institucion, required this.cuenta});

  final String institucion;
  final String cuenta;
}

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/gasto_model.dart';
import '../models/grupo_model.dart';
import '../theme/app_theme.dart';

class GastosScreen extends StatefulWidget {
  const GastosScreen({super.key});

  @override
  State<GastosScreen> createState() => _GastosScreenState();
}

class _GastosScreenState extends State<GastosScreen> {
  final db = DatabaseHelper();
  final uuid = const Uuid();
  List<Gasto> _gastos = [];
  List<Grupo> _grupos = [];
  String? _filtroGrupo;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    try {
      final gastos = await db.getGastos();
      final grupos = await db.getGrupos();
      setState(() {
        _gastos = gastos;
        _grupos = grupos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarMensaje('Error al cargar gastos: $e');
    }
  }

  List<Gasto> get _gastosFiltrados {
    if (_filtroGrupo == null) return _gastos;
    return _gastos.where((g) => g.grupoId == _filtroGrupo).toList();
  }

  double get _totalGastosFiltrados {
    return _gastosFiltrados.fold(0.0, (sum, g) => sum + g.monto);
  }

  Future<void> _agregarGasto() async {
    final result = await _mostrarDialogoGasto(null);
    if (result != null) {
      await db.saveGasto(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Gasto creado exitosamente');
    }
  }

  Future<void> _editarGasto(Gasto gasto) async {
    final result = await _mostrarDialogoGasto(gasto);
    if (result != null) {
      await db.saveGasto(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Gasto actualizado exitosamente');
    }
  }

  Future<void> _eliminarGasto(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text('¿Estás seguro de eliminar este gasto?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      await db.deleteGasto(id);
      await _cargarDatos();
      _mostrarMensaje('🗑️ Gasto eliminado');
    }
  }

  String _getGrupoNombre(String? grupoId) {
    if (grupoId == null) return 'General';
    final grupo = _grupos.firstWhere(
      (g) => g.id == grupoId,
      orElse: () => Grupo(
        id: '',
        nombre: 'Desconocido',
        nombreMaestro: '',
        cantidadNinos: 0,
        cantidadInicial: 0,
        fechaCreacion: DateTime.now(),
      ),
    );
    return grupo.nombre;
  }

  Future<Gasto?> _mostrarDialogoGasto(Gasto? gasto) async {
    final descripcionController = TextEditingController(text: gasto?.descripcion ?? '');
    final montoController = TextEditingController(
      text: gasto?.monto.toString() ?? '',
    );
    String? grupoId = gasto?.grupoId;
    String categoria = gasto?.categoria ?? 'General';

    return showDialog<Gasto>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          gasto == null ? 'Nuevo Gasto' : 'Editar Gasto',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descripcionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoController,
                decoration: const InputDecoration(
                  labelText: 'Monto (\$)',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: grupoId,
                decoration: const InputDecoration(
                  labelText: 'Grupo (opcional)',
                  prefixIcon: Icon(Icons.group),
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('General'),
                  ),
                  ..._grupos.map((g) => DropdownMenuItem(
                    value: g.id,
                    child: Text(g.nombre),
                  )),
                ],
                onChanged: (value) => grupoId = value,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: categoria,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'General', child: Text('General')),
                  DropdownMenuItem(value: 'Materiales', child: Text('Materiales')),
                  DropdownMenuItem(value: 'Alimentos', child: Text('Alimentos')),
                  DropdownMenuItem(value: 'Transporte', child: Text('Transporte')),
                  DropdownMenuItem(value: 'Útiles', child: Text('Útiles')),
                  DropdownMenuItem(value: 'Otros', child: Text('Otros')),
                ],
                onChanged: (value) => categoria = value!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final descripcion = descripcionController.text.trim();
              final monto = double.tryParse(montoController.text.trim());
              
              if (descripcion.isEmpty) {
                _mostrarMensaje('⚠️ Ingresa una descripción');
                return;
              }
              
              if (monto == null || monto <= 0) {
                _mostrarMensaje('⚠️ Ingresa un monto válido');
                return;
              }

              final nuevoGasto = Gasto(
                id: gasto?.id ?? uuid.v4(),
                grupoId: grupoId,
                descripcion: descripcion,
                monto: monto,
                fecha: gasto?.fecha ?? DateTime.now(),
                categoria: categoria,
              );
              Navigator.pop(context, nuevoGasto);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gastos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatos,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filtro y total
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _filtroGrupo,
                              decoration: InputDecoration(
                                labelText: 'Filtrar por grupo',
                                prefixIcon: const Icon(Icons.filter_list),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('Todos los grupos'),
                                ),
                                ..._grupos.map((g) => DropdownMenuItem(
                                  value: g.id,
                                  child: Text(g.nombre),
                                )),
                              ],
                              onChanged: (value) => setState(() => _filtroGrupo = value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '\$${_totalGastosFiltrados.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Lista de gastos
                Expanded(
                  child: _gastosFiltrados.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.money_off,
                                size: 80,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No hay gastos registrados',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Presiona el botón + para agregar',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _gastosFiltrados.length,
                          itemBuilder: (context, index) {
                            final gasto = _gastosFiltrados[index];
                            final grupoNombre = _getGrupoNombre(gasto.grupoId);
                            
                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    // Icono
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: Colors.green.withOpacity(0.1),
                                      child: const Icon(
                                        Icons.receipt,
                                        size: 20,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    // Información
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            gasto.descripcion,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              _buildIconText(
                                                Icons.group,
                                                grupoNombre,
                                                fontSize: 10,
                                              ),
                                              const SizedBox(width: 8),
                                              _buildIconText(
                                                Icons.category,
                                                gasto.categoria,
                                                fontSize: 10,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${gasto.fecha.day}/${gasto.fecha.month}/${gasto.fecha.year}',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Monto y acciones
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '\$${gasto.monto.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit,
                                                size: 16,
                                                color: AppTheme.primaryColor,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => _editarGasto(gasto),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete,
                                                size: 16,
                                                color: Colors.red,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => _eliminarGasto(gasto.id),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _agregarGasto,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildIconText(IconData icon, String text, {double fontSize = 10}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.grey[600]),
        const SizedBox(width: 2),
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            color: Colors.grey[600],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
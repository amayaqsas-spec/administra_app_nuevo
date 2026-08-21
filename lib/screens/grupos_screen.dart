import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/grupo_model.dart';
import '../theme/app_theme.dart';
import 'notas_screen.dart';

class GruposScreen extends StatefulWidget {
  const GruposScreen({super.key});

  @override
  State<GruposScreen> createState() => _GruposScreenState();
}

class _GruposScreenState extends State<GruposScreen> {
  final db = DatabaseHelper();
  final uuid = const Uuid();
  List<Grupo> _grupos = [];
  Map<String, double> _gastosPorGrupo = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    try {
      final grupos = await db.getGrupos();
      final Map<String, double> gastosMap = {};
      
      for (var grupo in grupos) {
        final gastos = await db.getGastosByGrupo(grupo.id);
        final total = gastos.fold(0.0, (sum, g) => sum + g.monto);
        gastosMap[grupo.id] = total;
      }
      
      setState(() {
        _grupos = grupos;
        _gastosPorGrupo = gastosMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarMensaje('Error al cargar grupos: $e');
    }
  }

  Future<void> _agregarGrupo() async {
    final result = await _mostrarDialogoGrupo(null);
    if (result != null) {
      await db.saveGrupo(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Grupo creado exitosamente');
    }
  }

  Future<void> _editarGrupo(Grupo grupo) async {
    final result = await _mostrarDialogoGrupo(grupo);
    if (result != null) {
      await db.saveGrupo(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Grupo actualizado exitosamente');
    }
  }

  Future<void> _eliminarGrupo(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text('¿Estás seguro de eliminar este grupo?'),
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
      await db.deleteGrupo(id);
      await _cargarDatos();
      _mostrarMensaje('🗑️ Grupo eliminado');
    }
  }

  void _navegarANotasPorGrupo(Grupo grupo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NotasScreen(grupoId: grupo.id),
      ),
    );
  }

  Future<Grupo?> _mostrarDialogoGrupo(Grupo? grupo) async {
    final nombreController = TextEditingController(text: grupo?.nombre ?? '');
    final maestroController = TextEditingController(text: grupo?.nombreMaestro ?? '');
    final cantidadController = TextEditingController(
      text: grupo?.cantidadNinos.toString() ?? '',
    );
    final presupuestoController = TextEditingController(
      text: grupo?.cantidadInicial.toString() ?? '',
    );

    return showDialog<Grupo>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          grupo == null ? 'Nuevo Grupo' : 'Editar Grupo',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del grupo',
                  prefixIcon: Icon(Icons.group),
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: maestroController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del maestro/a',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cantidadController,
                decoration: const InputDecoration(
                  labelText: 'Cantidad de niños',
                  prefixIcon: Icon(Icons.people),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: presupuestoController,
                decoration: const InputDecoration(
                  labelText: 'Presupuesto inicial (\$)',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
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
              final nombre = nombreController.text.trim();
              final maestro = maestroController.text.trim();
              final cantidad = int.tryParse(cantidadController.text.trim());
              final presupuesto = double.tryParse(presupuestoController.text.trim());
              
              if (nombre.isEmpty) {
                _mostrarMensaje('⚠️ Ingresa un nombre');
                return;
              }
              
              if (maestro.isEmpty) {
                _mostrarMensaje('⚠️ Ingresa el nombre del maestro');
                return;
              }
              
              if (cantidad == null || cantidad < 0) {
                _mostrarMensaje('⚠️ Ingresa una cantidad válida de niños');
                return;
              }

              if (presupuesto == null || presupuesto < 0) {
                _mostrarMensaje('⚠️ Ingresa un presupuesto válido');
                return;
              }

              final nuevoGrupo = Grupo(
                id: grupo?.id ?? uuid.v4(),
                nombre: nombre,
                nombreMaestro: maestro,
                cantidadNinos: cantidad,
                cantidadInicial: presupuesto,
                fechaCreacion: grupo?.fechaCreacion ?? DateTime.now(),
              );
              Navigator.pop(context, nuevoGrupo);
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
        title: const Text('Grupos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatos,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _grupos.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.group_off,
                        size: 80,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'No hay grupos registrados',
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
                  padding: const EdgeInsets.all(12),
                  itemCount: _grupos.length,
                  itemBuilder: (context, index) {
                    final grupo = _grupos[index];
                    final gastosTotal = _gastosPorGrupo[grupo.id] ?? 0.0;
                    final saldoDisponible = grupo.cantidadInicial - gastosTotal;
                    
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                                  child: Text(
                                    grupo.nombre.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        grupo.nombre,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        'Maestro: ${grupo.nombreMaestro}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Botón de Notas por Grupo
                                IconButton(
                                  icon: const Icon(
                                    Icons.note_add,
                                    color: Colors.orange,
                                    size: 22,
                                  ),
                                  onPressed: () => _navegarANotasPorGrupo(grupo),
                                  tooltip: 'Notas de este grupo',
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: AppTheme.primaryColor,
                                        size: 20,
                                      ),
                                      onPressed: () => _editarGrupo(grupo),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      onPressed: () => _eliminarGrupo(grupo.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildInfoChip(
                                    Icons.people,
                                    '${grupo.cantidadNinos} niños',
                                  ),
                                ),
                                Expanded(
                                  child: _buildInfoChip(
                                    Icons.attach_money,
                                    'Presupuesto: \$${grupo.cantidadInicial.toStringAsFixed(2)}',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildInfoChip(
                                    Icons.shopping_cart,
                                    'Gastos: \$${gastosTotal.toStringAsFixed(2)}',
                                  ),
                                ),
                                Expanded(
                                  child: _buildInfoChip(
                                    Icons.account_balance,
                                    'Saldo: \$${saldoDisponible.toStringAsFixed(2)}',
                                    color: saldoDisponible >= 0 ? Colors.green : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _agregarGrupo,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, {Color? color}) {
    return Container(
      margin: const EdgeInsets.all(2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (color ?? Colors.grey).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color ?? Colors.grey),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color ?? Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
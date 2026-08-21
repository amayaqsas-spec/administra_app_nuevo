import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/nota_model.dart';
import '../models/grupo_model.dart';
import '../theme/app_theme.dart';

class NotasScreen extends StatefulWidget {
  final String? grupoId;

  const NotasScreen({super.key, this.grupoId});

  @override
  State<NotasScreen> createState() => _NotasScreenState();
}

class _NotasScreenState extends State<NotasScreen> {
  final db = DatabaseHelper();
  final uuid = const Uuid();
  List<Nota> _notas = [];
  List<Grupo> _grupos = [];
  bool _mostrarGenerales = true;
  String? _filtroGrupo;
  bool _isLoading = true;
  Grupo? _grupoActual;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    try {
      final notas = await db.getNotas();
      final grupos = await db.getGrupos();

      if (widget.grupoId != null) {
        _grupoActual = grupos.firstWhere(
          (g) => g.id == widget.grupoId,
          orElse: () => Grupo(
            id: '',
            nombre: 'Desconocido',
            nombreMaestro: '',
            cantidadNinos: 0,
            cantidadInicial: 0,
            fechaCreacion: DateTime.now(),
          ),
        );
        _filtroGrupo = widget.grupoId;
        _mostrarGenerales = false;
      }

      setState(() {
        _notas = notas;
        _grupos = grupos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarMensaje('Error al cargar notas: $e');
    }
  }

  List<Nota> get _notasFiltradas {
    var lista = _notas;
    if (_mostrarGenerales) {
      lista = lista.where((n) => n.grupoId == null).toList();
    } else if (_filtroGrupo != null) {
      lista = lista.where((n) => n.grupoId == _filtroGrupo).toList();
    }
    return lista;
  }

  Future<void> _agregarNota() async {
    final grupoIdPredefinido = widget.grupoId;
    final result = await _mostrarDialogoNota(null, grupoIdPredefinido);
    if (result != null) {
      await db.saveNota(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Nota creada exitosamente');
    }
  }

  Future<void> _editarNota(Nota nota) async {
    final result = await _mostrarDialogoNota(nota, null);
    if (result != null) {
      await db.saveNota(result);
      await _cargarDatos();
      _mostrarMensaje('✅ Nota actualizada exitosamente');
    }
  }

  Future<void> _eliminarNota(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text('¿Estás seguro de eliminar esta nota?'),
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
      await db.deleteNota(id);
      await _cargarDatos();
      _mostrarMensaje('🗑️ Nota eliminada');
    }
  }

  Future<Nota?> _mostrarDialogoNota(Nota? nota, String? grupoIdPredefinido) async {
    final tituloController = TextEditingController(text: nota?.titulo ?? '');
    final contenidoController = TextEditingController(text: nota?.contenido ?? '');
    String? grupoId = nota?.grupoId ?? grupoIdPredefinido;

    return showDialog<Nota>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nota == null ? 'Nueva Nota' : 'Editar Nota',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tituloController,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contenidoController,
                decoration: const InputDecoration(
                  labelText: 'Contenido',
                  prefixIcon: Icon(Icons.note),
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              if (grupoIdPredefinido != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.group, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        'Grupo: ${_grupoActual?.nombre ?? 'Cargando...'}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ] else ...[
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
              ],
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
              final titulo = tituloController.text.trim();
              final contenido = contenidoController.text.trim();

              if (titulo.isEmpty) {
                _mostrarMensaje('⚠️ Ingresa un título');
                return;
              }

              if (contenido.isEmpty) {
                _mostrarMensaje('⚠️ Ingresa contenido');
                return;
              }

              final nuevaNota = Nota(
                id: nota?.id ?? uuid.v4(),
                grupoId: grupoId,
                titulo: titulo,
                contenido: contenido,
                fechaCreacion: nota?.fechaCreacion ?? DateTime.now(),
                fechaActualizacion: nota != null ? DateTime.now() : null,
              );
              Navigator.pop(context, nuevaNota);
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

  @override
  Widget build(BuildContext context) {
    final titulo = widget.grupoId != null 
        ? 'Notas: ${_grupoActual?.nombre ?? ''}' 
        : 'Notas';

    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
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
                // Filtros - solo si no viene de un grupo específico
                if (widget.grupoId == null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Column(
                      children: [
                        // Fila de botones
                        Row(
                          children: [
                            // Botón General
                            _buildFiltroBoton(
                              label: 'Generales',
                              icon: Icons.note,
                              isSelected: _mostrarGenerales,
                              onTap: () {
                                setState(() {
                                  _mostrarGenerales = true;
                                  _filtroGrupo = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            // Botón Por Grupo
                            _buildFiltroBoton(
                              label: 'Por Grupo',
                              icon: Icons.group,
                              isSelected: !_mostrarGenerales,
                              onTap: () {
                                setState(() {
                                  _mostrarGenerales = false;
                                  if (_grupos.isNotEmpty) {
                                    _filtroGrupo = _grupos.first.id;
                                  }
                                });
                              },
                            ),
                            const Spacer(),
                          ],
                        ),
                        // Dropdown de grupos - solo si "Por Grupo" está seleccionado
                        if (!_mostrarGenerales && _grupos.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.grey[50],
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _filtroGrupo,
                                hint: const Text('Selecciona un grupo'),
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[800],
                                ),
                                items: _grupos.map((g) {
                                  return DropdownMenuItem(
                                    value: g.id,
                                    child: Text(
                                      g.nombre,
                                      style: const TextStyle(fontSize: 14),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() => _filtroGrupo = value);
                                },
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                // Lista de notas
                Expanded(
                  child: _notasFiltradas.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.note_outlined,
                                size: 80,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No hay notas',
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
                          itemCount: _notasFiltradas.length,
                          itemBuilder: (context, index) {
                            final nota = _notasFiltradas[index];
                            final grupoNombre = _getGrupoNombre(nota.grupoId);
                            final fecha = nota.fechaActualizacion ?? nota.fechaCreacion;

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                                          child: Icon(
                                            Icons.note,
                                            size: 20,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                nota.titulo,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Row(
                                                children: [
                                                  _buildIconText(Icons.group, grupoNombre),
                                                  const SizedBox(width: 8),
                                                  _buildIconText(
                                                    Icons.access_time,
                                                    '${fecha.day}/${fecha.month}/${fecha.year}',
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit,
                                                size: 18,
                                                color: AppTheme.primaryColor,
                                              ),
                                              onPressed: () => _editarNota(nota),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete,
                                                size: 18,
                                                color: Colors.red,
                                              ),
                                              onPressed: () => _eliminarNota(nota.id),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      nota.contenido,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[700],
                                      ),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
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
        onPressed: _agregarNota,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFiltroBoton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconText(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.grey[600]),
        const SizedBox(width: 2),
        Text(
          text,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
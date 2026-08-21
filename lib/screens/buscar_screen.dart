import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/gasto_model.dart';
import '../models/grupo_model.dart';
import '../theme/app_theme.dart';

class BuscarScreen extends StatefulWidget {
  const BuscarScreen({super.key});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  final db = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  List<Gasto> _resultados = [];
  List<Grupo> _grupos = [];
  bool _buscando = false;

  @override
  void initState() {
    super.initState();
    _cargarGrupos();
  }

  Future<void> _cargarGrupos() async {
    _grupos = await db.getGrupos();
  }

  void _buscar(String query) {
    if (query.isEmpty) {
      setState(() => _resultados = []);
      return;
    }

    setState(() => _buscando = true);
    
    db.getGastos().then((gastos) {
      final resultados = gastos.where((g) {
        final queryLower = query.toLowerCase();
        final grupoNombre = _getGrupoNombre(g.grupoId).toLowerCase();
        
        return g.descripcion.toLowerCase().contains(queryLower) ||
            g.categoria.toLowerCase().contains(queryLower) ||
            g.monto.toString().contains(queryLower) ||
            g.fecha.toString().contains(queryLower) ||
            grupoNombre.contains(queryLower);
      }).toList();
      
      setState(() {
        _resultados = resultados;
        _buscando = false;
      });
    });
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

  void _limpiarBusqueda() {
    _searchController.clear();
    setState(() => _resultados = []);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar Gastos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_resultados.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _limpiarBusqueda,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, tipo, monto o fecha...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _limpiarBusqueda,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
              ),
              onChanged: _buscar,
            ),
          ),
          if (_buscando)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          if (!_buscando && _resultados.isEmpty && _searchController.text.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No se encontraron resultados',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Intenta con otros términos',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_buscando && _resultados.isNotEmpty)
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: _resultados.length,
                itemBuilder: (context, index) {
                  final gasto = _resultados[index];
                  final grupoNombre = _getGrupoNombre(gasto.grupoId);
                  
                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.blue.withOpacity(0.1),
                            child: const Icon(
                              Icons.search,
                              size: 20,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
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
                                    _buildIconText(Icons.group, grupoNombre),
                                    const SizedBox(width: 8),
                                    _buildIconText(Icons.category, gasto.categoria),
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
                          Text(
                            '\$${gasto.monto.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (!_buscando && _resultados.isEmpty && _searchController.text.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Busca gastos por:',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildChip('Nombre'),
                        _buildChip('Tipo'),
                        _buildChip('Monto'),
                        _buildChip('Fecha'),
                        _buildChip('Grupo'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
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

  Widget _buildChip(String label) {
    return Chip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 11),
      ),
      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
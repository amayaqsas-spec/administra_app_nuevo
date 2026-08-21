import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../theme/app_theme.dart';
import 'buscar_screen.dart';
import 'notas_screen.dart';
import 'gastos_screen.dart';
import 'reporte_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final db = DatabaseHelper();
  
  int _totalGrupos = 0;
  int _totalAlumnos = 0;
  double _totalRecaudado = 0.0;
  double _totalGastado = 0.0;
  double _montoRestante = 0.0;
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
      _totalGrupos = grupos.length;
      _totalAlumnos = grupos.fold(0, (sum, g) => sum + g.cantidadNinos);
      _totalRecaudado = grupos.fold(0.0, (sum, g) => sum + g.cantidadInicial);
      
      final gastos = await db.getGastos();
      _totalGastado = gastos.fold(0.0, (sum, g) => sum + g.monto);
      _montoRestante = _totalRecaudado - _totalGastado;
      
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      _mostrarMensaje('Error al cargar datos: $e');
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navegarABuscar() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BuscarScreen(),
      ),
    );
  }

  void _navegarANotasGenerales() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotasScreen(),
      ),
    );
  }

  void _navegarAGastos() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GastosScreen(),
      ),
    );
  }

  void _imprimirReporte() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ReporteScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _cargarDatos,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  children: [
                    // Fecha y refresh
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateTime.now().toLocal().toString().split('.')[0],
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 20, color: Colors.black),
                          onPressed: _cargarDatos,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    
                    // Tarjetas de estadísticas - 2x2
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 8.0,
                      mainAxisSpacing: 8.0,
                      childAspectRatio: 1.3,
                      children: [
                        _buildStatCard('Grupos', _totalGrupos.toString(), Icons.group, Colors.blue),
                        _buildStatCard('Alumnos', _totalAlumnos.toString(), Icons.people, Colors.purple),
                        _buildStatCard('Recaudado', '\$${_totalRecaudado.toStringAsFixed(2)}', Icons.attach_money, Colors.green),
                        _buildStatCard('Gastado', '\$${_totalGastado.toStringAsFixed(2)}', Icons.shopping_cart, Colors.red),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Tarjeta de Monto Restante
                    _buildMontoRestanteCard(),
                    
                    const SizedBox(height: 10),
                    
                    // Botones de Acceso Rápido - 2x2
                    Expanded(
                      child: GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 8.0,
                        mainAxisSpacing: 8.0,
                        childAspectRatio: 1.6,
                        children: [
                          _buildBotonAcceso(
                            icon: Icons.search,
                            label: 'Buscar Gasto',
                            color: AppTheme.primaryColor,
                            onTap: _navegarABuscar,
                          ),
                          _buildBotonAcceso(
                            icon: Icons.note_add,
                            label: 'Notas',
                            color: Colors.orange,
                            onTap: _navegarANotasGenerales,
                          ),
                          _buildBotonAcceso(
                            icon: Icons.add_shopping_cart,
                            label: 'Registrar Gasto',
                            color: Colors.green,
                            onTap: _navegarAGastos,
                          ),
                          _buildBotonAcceso(
                            icon: Icons.print,
                            label: 'Reporte',
                            color: Colors.purple,
                            onTap: _imprimirReporte,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMontoRestanteCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance,
                size: 24,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monto Restante',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '\$${_montoRestante.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBotonAcceso({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color,
              color.withOpacity(0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
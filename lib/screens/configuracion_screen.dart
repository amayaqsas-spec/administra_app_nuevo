import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../theme/app_theme.dart';

class ConfiguracionScreen extends StatefulWidget {
  const ConfiguracionScreen({super.key});

  @override
  State<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  final db = DatabaseHelper();
  bool _isLoading = false;

  Future<void> _realizarBackup() async {
    setState(() => _isLoading = true);
    try {
      // 1. Obtener los datos
      final backupData = await db.backupData();
      final jsonString = json.encode(backupData);
      
      // 2. Pedir al usuario dónde guardar
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar Backup',
        fileName: 'backup_administra_${DateTime.now().toIso8601String().split('T').first}.json',
        bytes: utf8.encode(jsonString),
      );
      
      if (outputFile != null) {
        // 3. Guardar el archivo
        final file = File(outputFile);
        await file.writeAsString(jsonString);
        
        _mostrarMensaje('✅ Backup guardado exitosamente en:\n$outputFile');
      } else {
        _mostrarMensaje('❌ Backup cancelado');
      }
    } catch (e) {
      _mostrarMensaje('❌ Error al hacer backup: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _restaurarBackup() async {
    setState(() => _isLoading = true);
    try {
      // 1. Pedir al usuario que seleccione el archivo
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Seleccionar archivo de backup',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (result != null && result.files.single.path != null) {
        // 2. Leer el archivo
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final backupData = json.decode(jsonString);
        
        // 3. Confirmar restauración
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Restaurar Backup'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('¿Estás seguro de restaurar este backup?'),
                const SizedBox(height: 12),
                Text('📊 Grupos: ${(backupData['grupos'] as List).length}'),
                Text('💰 Gastos: ${(backupData['gastos'] as List).length}'),
                Text('📝 Notas: ${(backupData['notas'] as List).length}'),
                const SizedBox(height: 12),
                const Text(
                  '⚠️ Los datos actuales serán reemplazados',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                ),
                child: const Text('Restaurar'),
              ),
            ],
          ),
        );
        
        if (confirm == true) {
          // 4. Restaurar los datos
          await db.restoreData(backupData);
          _mostrarMensaje('✅ Backup restaurado exitosamente');
        } else {
          _mostrarMensaje('❌ Restauración cancelada');
        }
      } else {
        _mostrarMensaje('❌ No se seleccionó ningún archivo');
      }
    } catch (e) {
      _mostrarMensaje('❌ Error al restaurar backup: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _resetDatos() async {
    // Confirmar reset
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Resetear Datos'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Estás seguro de eliminar TODOS los datos?'),
            SizedBox(height: 12),
            Text(
              'Esta acción no se puede deshacer',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Se eliminarán:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            Text('• Todos los grupos'),
            Text('• Todos los gastos'),
            Text('• Todas las notas'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await db.resetData();
        _mostrarMensaje('🔄 Todos los datos fueron eliminados');
      } catch (e) {
        _mostrarMensaje('❌ Error al resetear datos: $e');
      }
      setState(() => _isLoading = false);
    } else {
      _mostrarMensaje('❌ Reset cancelado');
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Procesando...'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildCard(
                  icon: Icons.backup,
                  title: 'Backup',
                  subtitle: 'Exportar todos los datos a un archivo JSON',
                  color: Colors.blue,
                  onTap: _realizarBackup,
                ),
                const SizedBox(height: 12),
                _buildCard(
                  icon: Icons.restore,
                  title: 'Restaurar',
                  subtitle: 'Importar datos desde un archivo JSON',
                  color: Colors.green,
                  onTap: _restaurarBackup,
                ),
                const SizedBox(height: 12),
                _buildCard(
                  icon: Icons.delete_forever,
                  title: 'Resetear Datos',
                  subtitle: 'Eliminar todos los datos de la aplicación',
                  color: Colors.red,
                  onTap: _resetDatos,
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '💡 Información',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• Los backups se guardan en formato JSON',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                        Text(
                          '• Puedes elegir dónde guardar el archivo',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                        Text(
                          '• Para restaurar, selecciona un archivo JSON válido',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                        Text(
                          '• El reset elimina TODOS los datos permanentemente',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.red[400],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
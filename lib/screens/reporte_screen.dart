import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import '../database/database_helper.dart';
import '../models/grupo_model.dart';
import '../models/gasto_model.dart';
import '../theme/app_theme.dart';

class ReporteScreen extends StatefulWidget {
  const ReporteScreen({super.key});

  @override
  State<ReporteScreen> createState() => _ReporteScreenState();
}

class _ReporteScreenState extends State<ReporteScreen> {
  final db = DatabaseHelper();
  List<Grupo> _grupos = [];
  List<Gasto> _gastos = [];
  String? _grupoSeleccionado;
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _incluirLogo = true;
  bool _incluirSaldo = true;
  bool _incluirPresupuesto = true;
  bool _isLoading = true;
  double _totalGastos = 0.0;
  double _saldoRestante = 0.0;
  Grupo? _grupoActual;
  Uint8List? _logoBytes;
  List<Gasto> _gastosFiltrados = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _cargarLogo();
  }

  Future<void> _cargarLogo() async {
    _logoBytes = await _cargarLogoBytes();
  }

  Future<Uint8List?> _cargarLogoBytes() async {
    try {
      final byteData = await rootBundle.load('assets/images/lo.png');
      return byteData.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    try {
      _grupos = await db.getGrupos();
      _gastos = await db.getGastos();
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
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _calcularTotales() {
    if (_grupoSeleccionado == null) {
      _totalGastos = 0.0;
      _saldoRestante = 0.0;
      _gastosFiltrados = [];
      return;
    }

    _gastosFiltrados = _gastos.where((g) {
      final coincideGrupo = g.grupoId == _grupoSeleccionado;
      if (_fechaInicio != null && g.fecha.isBefore(_fechaInicio!)) return false;
      if (_fechaFin != null && g.fecha.isAfter(_fechaFin!)) return false;
      return coincideGrupo;
    }).toList();

    _totalGastos = _gastosFiltrados.fold(0.0, (sum, g) => sum + g.monto);
    
    if (_grupoSeleccionado != null) {
      _grupoActual = _grupos.firstWhere(
        (g) => g.id == _grupoSeleccionado,
        orElse: () => Grupo(
          id: '',
          nombre: 'Desconocido',
          nombreMaestro: '',
          cantidadNinos: 0,
          cantidadInicial: 0,
          fechaCreacion: DateTime.now(),
        ),
      );
      _saldoRestante = (_grupoActual?.cantidadInicial ?? 0) - _totalGastos;
    }
  }

  Future<Uint8List> _generarPDF() async {
    final pdf = pw.Document();
    final logoBytes = _incluirLogo ? _logoBytes : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return [
            _buildReportHeader(logoBytes),
            pw.SizedBox(height: 10),
            _buildReportInfo(),
            pw.SizedBox(height: 10),
            _buildTableHeader(),
            ..._buildGastosList(),
            pw.SizedBox(height: 10),
            _buildTotales(),
            if (_incluirSaldo) ...[
              pw.SizedBox(height: 10),
              _buildSaldoRestante(),
            ],
          ];
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildReportHeader(Uint8List? logoBytes) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        if (logoBytes != null)
          pw.Image(
            pw.MemoryImage(logoBytes),
            width: 60,
            height: 60,
            fit: pw.BoxFit.contain,
          )
        else
          pw.SizedBox(),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Resumen de Gastos',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildReportInfo() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Grupo: ${_grupoActual?.nombre ?? 'N/A'}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.Text(
            'Maestro: ${_grupoActual?.nombreMaestro ?? 'N/A'}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.Text(
            'Rango de fechas: ${DateFormat('dd/MM/yyyy').format(_fechaInicio!)} - ${DateFormat('dd/MM/yyyy').format(_fechaFin!)}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.Text(
            'Total de niños: ${_grupoActual?.cantidadNinos ?? 0}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          if (_incluirPresupuesto) ...[
            pw.Text(
              'Presupuesto: \$${(_grupoActual?.cantidadInicial ?? 0).toStringAsFixed(2)}',
              style: const pw.TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildTableHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey300,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              'Descripción',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'Categoría',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'Fecha',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'Monto',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _buildGastosList() {
    if (_gastosFiltrados.isEmpty) {
      return [
        pw.Padding(
          padding: const pw.EdgeInsets.all(20),
          child: pw.Text(
            'No hay gastos registrados en este período',
            style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey),
          ),
        ),
      ];
    }

    return _gastosFiltrados.map((gasto) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                gasto.descripcion,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                gasto.categoria,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                DateFormat('dd/MM/yyyy').format(gasto.fecha),
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                '\$${gasto.monto.toStringAsFixed(2)}',
                style: const pw.TextStyle(fontSize: 10),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  pw.Widget _buildTotales() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text(
            'Total Gastos: ',
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
          ),
          pw.Text(
            '\$${_totalGastos.toStringAsFixed(2)}',
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSaldoRestante() {
    final color = _saldoRestante >= 0 ? PdfColors.green : PdfColors.red;
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: color),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Saldo Restante:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
          ),
          pw.Text(
            '\$${_saldoRestante.toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _seleccionarFechaManual(bool esInicio) async {
    DateTime? fechaSeleccionada;
    final screenHeight = MediaQuery.of(context).size.height;
    final calendarHeight = screenHeight * 0.45;
    
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            esInicio ? '📅 Fecha Inicio' : '📅 Fecha Fin',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            height: calendarHeight,
            width: double.maxFinite,
            child: CalendarDatePicker(
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              onDateChanged: (DateTime date) {
                fechaSeleccionada = date;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (fechaSeleccionada != null) {
                  Navigator.pop(context, true);
                  setState(() {
                    if (esInicio) {
                      _fechaInicio = fechaSeleccionada;
                    } else {
                      _fechaFin = fechaSeleccionada;
                    }
                    _calcularTotales();
                  });
                } else {
                  _mostrarMensaje('⚠️ Selecciona una fecha');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _verVistaPrevia() async {
    if (_grupoSeleccionado == null) {
      _mostrarMensaje('⚠️ Selecciona un grupo');
      return;
    }

    if (_fechaInicio == null || _fechaFin == null) {
      _mostrarMensaje('⚠️ Selecciona un rango de fechas');
      return;
    }

    setState(() => _isLoading = true);
    _calcularTotales();

    try {
      final pdfBytes = await _generarPDF();
      
      final tempDir = await getTemporaryDirectory();
      final fileName = 'reporte_${_grupoActual?.nombre ?? 'general'}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);
      
      final result = await OpenFile.open(file.path);
      
      if (result.type == ResultType.done) {
        _mostrarMensaje('📄 Reporte abierto en el visor de PDF');
      } else {
        _mostrarMensaje('⚠️ No se pudo abrir el visor de PDF');
      }
    } catch (e) {
      _mostrarMensaje('❌ Error al abrir el PDF: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _imprimirReporte() async {
    if (_grupoSeleccionado == null) {
      _mostrarMensaje('⚠️ Selecciona un grupo');
      return;
    }

    if (_fechaInicio == null || _fechaFin == null) {
      _mostrarMensaje('⚠️ Selecciona un rango de fechas');
      return;
    }

    setState(() => _isLoading = true);
    _calcularTotales();

    try {
      final pdfBytes = await _generarPDF();
      
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'Reporte_Gastos_${_grupoActual?.nombre ?? 'General'}',
      );

      _mostrarMensaje('✅ Reporte generado exitosamente');
    } catch (e) {
      _mostrarMensaje('❌ Error al generar reporte: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Imprimir Reporte'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Selección de Grupo
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Seleccionar Grupo',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _grupoSeleccionado,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            items: _grupos.map((g) {
                              return DropdownMenuItem(
                                value: g.id,
                                child: Text(g.nombre),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _grupoSeleccionado = value;
                                _calcularTotales();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Rango de Fechas
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rango de Fechas',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _buildFechaButton(
                                  label: 'Fecha Inicio',
                                  fecha: _fechaInicio,
                                  onTap: () => _seleccionarFechaManual(true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildFechaButton(
                                  label: 'Fecha Fin',
                                  fecha: _fechaFin,
                                  onTap: () => _seleccionarFechaManual(false),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Opciones de impresión
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Opciones de Impresión',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Checkbox(
                                value: _incluirLogo,
                                onChanged: (value) {
                                  setState(() => _incluirLogo = value!);
                                },
                              ),
                              const Text('Incluir Logo'),
                            ],
                          ),
                          Row(
                            children: [
                              Checkbox(
                                value: _incluirPresupuesto,
                                onChanged: (value) {
                                  setState(() => _incluirPresupuesto = value!);
                                },
                              ),
                              const Text('Incluir Presupuesto'),
                            ],
                          ),
                          Row(
                            children: [
                              Checkbox(
                                value: _incluirSaldo,
                                onChanged: (value) {
                                  setState(() => _incluirSaldo = value!);
                                },
                              ),
                              const Text('Incluir Saldo Restante'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Botones
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _verVistaPrevia,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.visibility),
                              SizedBox(width: 8),
                              Text('Vista Previa'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _imprimirReporte,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.print),
                              SizedBox(width: 8),
                              Text('Imprimir'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildFechaButton({
    required String label,
    required DateTime? fecha,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                fecha != null
                    ? DateFormat('dd/MM/yyyy').format(fecha)
                    : label,
                style: TextStyle(
                  color: fecha != null ? Colors.black : Colors.grey[500],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
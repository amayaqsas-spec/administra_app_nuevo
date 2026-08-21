import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/grupo_model.dart';
import '../models/gasto_model.dart';
import '../models/nota_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  // Keys para SharedPreferences
  static const String _gruposKey = 'grupos';
  static const String _gastosKey = 'gastos';
  static const String _notasKey = 'notas';

  // Obtener instancia de SharedPreferences
  Future<SharedPreferences> _getPrefs() async {
    return await SharedPreferences.getInstance();
  }

  // ============ GRUPOS CRUD ============
  
  Future<List<Grupo>> getGrupos() async {
    final prefs = await _getPrefs();
    final String? jsonString = prefs.getString(_gruposKey);
    if (jsonString == null) return [];
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((json) => Grupo.fromJson(json)).toList();
  }

  Future<void> saveGrupo(Grupo grupo) async {
    final grupos = await getGrupos();
    final index = grupos.indexWhere((g) => g.id == grupo.id);
    if (index >= 0) {
      grupos[index] = grupo;
    } else {
      grupos.add(grupo);
    }
    await _saveGrupos(grupos);
  }

  Future<void> deleteGrupo(String id) async {
    final grupos = await getGrupos();
    grupos.removeWhere((g) => g.id == id);
    await _saveGrupos(grupos);
  }

  Future<void> _saveGrupos(List<Grupo> grupos) async {
    final prefs = await _getPrefs();
    final String jsonString = json.encode(grupos.map((g) => g.toJson()).toList());
    await prefs.setString(_gruposKey, jsonString);
  }

  // ============ GASTOS CRUD ============
  
  Future<List<Gasto>> getGastos() async {
    final prefs = await _getPrefs();
    final String? jsonString = prefs.getString(_gastosKey);
    if (jsonString == null) return [];
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((json) => Gasto.fromJson(json)).toList();
  }

  Future<List<Gasto>> getGastosByGrupo(String grupoId) async {
    final gastos = await getGastos();
    return gastos.where((g) => g.grupoId == grupoId).toList();
  }

  Future<List<Gasto>> getGastosGenerales() async {
    final gastos = await getGastos();
    return gastos.where((g) => g.grupoId == null).toList();
  }

  Future<void> saveGasto(Gasto gasto) async {
    final gastos = await getGastos();
    final index = gastos.indexWhere((g) => g.id == gasto.id);
    if (index >= 0) {
      gastos[index] = gasto;
    } else {
      gastos.add(gasto);
    }
    await _saveGastos(gastos);
  }

  Future<void> deleteGasto(String id) async {
    final gastos = await getGastos();
    gastos.removeWhere((g) => g.id == id);
    await _saveGastos(gastos);
  }

  Future<void> _saveGastos(List<Gasto> gastos) async {
    final prefs = await _getPrefs();
    final String jsonString = json.encode(gastos.map((g) => g.toJson()).toList());
    await prefs.setString(_gastosKey, jsonString);
  }

  // ============ NOTAS CRUD ============
  
  Future<List<Nota>> getNotas() async {
    final prefs = await _getPrefs();
    final String? jsonString = prefs.getString(_notasKey);
    if (jsonString == null) return [];
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((json) => Nota.fromJson(json)).toList();
  }

  Future<List<Nota>> getNotasByGrupo(String grupoId) async {
    final notas = await getNotas();
    return notas.where((n) => n.grupoId == grupoId).toList();
  }

  Future<List<Nota>> getNotasGenerales() async {
    final notas = await getNotas();
    return notas.where((n) => n.grupoId == null).toList();
  }

  Future<void> saveNota(Nota nota) async {
    final notas = await getNotas();
    final index = notas.indexWhere((n) => n.id == nota.id);
    if (index >= 0) {
      notas[index] = nota;
    } else {
      notas.add(nota);
    }
    await _saveNotas(notas);
  }

  Future<void> deleteNota(String id) async {
    final notas = await getNotas();
    notas.removeWhere((n) => n.id == id);
    await _saveNotas(notas);
  }

  Future<void> _saveNotas(List<Nota> notas) async {
    final prefs = await _getPrefs();
    final String jsonString = json.encode(notas.map((n) => n.toJson()).toList());
    await prefs.setString(_notasKey, jsonString);
  }

  // ============ BACKUP / RESTAURAR ============
  
  Future<Map<String, dynamic>> backupData() async {
    final prefs = await _getPrefs();
    return {
      'grupos': json.decode(prefs.getString(_gruposKey) ?? '[]'),
      'gastos': json.decode(prefs.getString(_gastosKey) ?? '[]'),
      'notas': json.decode(prefs.getString(_notasKey) ?? '[]'),
      'fechaBackup': DateTime.now().toIso8601String(),
      'version': '1.0.0',
    };
  }

  Future<void> restoreData(Map<String, dynamic> data) async {
    final prefs = await _getPrefs();
    await prefs.setString(_gruposKey, json.encode(data['grupos'] ?? []));
    await prefs.setString(_gastosKey, json.encode(data['gastos'] ?? []));
    await prefs.setString(_notasKey, json.encode(data['notas'] ?? []));
  }

  Future<void> resetData() async {
    final prefs = await _getPrefs();
    await prefs.remove(_gruposKey);
    await prefs.remove(_gastosKey);
    await prefs.remove(_notasKey);
  }

  // ============ UTILIDADES ============
  
  Future<double> getTotalGastos() async {
    final gastos = await getGastos();
    double total = 0;
    for (var g in gastos) {
      total += g.monto;
    }
    return total;
  }

  Future<double> getTotalGastosByGrupo(String grupoId) async {
    final gastos = await getGastosByGrupo(grupoId);
    double total = 0;
    for (var g in gastos) {
      total += g.monto;
    }
    return total;
  }

  Future<double> getTotalGastosGenerales() async {
    final gastos = await getGastosGenerales();
    double total = 0;
    for (var g in gastos) {
      total += g.monto;
    }
    return total;
  }
}
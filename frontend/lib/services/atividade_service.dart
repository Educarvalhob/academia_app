// lib/services/atividade_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api.dart';
import '../models/atividade.dart';

class AtividadeService {
  final String _endpoint = "$apiBaseUrl/atividades/";

  Future<List<Atividade>> listarAtividades() async {
    final response = await http.get(Uri.parse(_endpoint));

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((a) => Atividade.fromJson(a)).toList();
    } else {
      throw Exception("Erro ao listar atividades");
    }
  }

  Future<void> adicionarAtividade(Atividade atividade) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(atividade.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("Erro ao adicionar atividade");
    }
  }

  Future<void> deletarAtividade(int id) async {
    final response = await http.delete(Uri.parse("$_endpoint$id"));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception("Erro ao deletar atividade");
    }
  }
}

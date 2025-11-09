// lib/services/treino_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api.dart';
import '../models/treino.dart';

class TreinoService {
  final String _endpoint = "$apiBaseUrl/treinos/";

  Future<List<Treino>> listarTreinos() async {
    final response = await http.get(Uri.parse(_endpoint));

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((t) => Treino.fromJson(t)).toList();
    } else {
      throw Exception("Erro ao listar treinos");
    }
  }

  Future<void> adicionarTreino(Treino treino) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(treino.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("Erro ao adicionar treino");
    }
  }

  Future<void> deletarTreino(int id) async {
    final response = await http.delete(Uri.parse("$_endpoint$id"));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception("Erro ao deletar treino");
    }
  }
}

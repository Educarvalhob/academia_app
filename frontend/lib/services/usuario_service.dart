// lib/services/usuario_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api.dart';
import '../models/usuario.dart';

class UsuarioService {
  final String _endpoint = "$apiBaseUrl/usuarios/";

  Future<List<Usuario>> listarUsuarios() async {
    final response = await http.get(Uri.parse(_endpoint));

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((u) => Usuario.fromJson(u)).toList();
    } else {
      throw Exception("Erro ao listar usuários");
    }
  }

  Future<void> adicionarUsuario(Usuario usuario) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(usuario.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("Erro ao adicionar usuário");
    }
  }

  Future<void> deletarUsuario(int id) async {
    final response = await http.delete(Uri.parse("$_endpoint$id"));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception("Erro ao deletar usuário");
    }
  }
}

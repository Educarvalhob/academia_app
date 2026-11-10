import '../core/api_client.dart';
import '../models/usuario.dart';

class UsuarioService {
  UsuarioService(this._api);

  final ApiClient _api;

  /// Alunos em ordem alfabética (só colaborador pode chamar).
  Future<List<Usuario>> listarAlunos() async {
    final dados = await _api.get('/usuarios/', query: {'tipo': 'aluno'});
    return (dados as List)
        .map((u) => Usuario.fromJson(u as Map<String, dynamic>))
        .toList();
  }
}

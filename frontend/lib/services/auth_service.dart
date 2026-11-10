import '../core/api_client.dart';
import '../models/sessao.dart';
import '../models/usuario.dart';

class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<Sessao> login(String email, String senha) async {
    final dados = await _api.postForm('/auth/login', {
      'username': email.trim(),
      'password': senha,
    });
    return Sessao.doLogin(dados as Map<String, dynamic>);
  }

  /// Cadastro público (sempre cria um aluno).
  Future<Usuario> registrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final dados = await _api.post(
      '/auth/registro',
      corpo: {'nome': nome.trim(), 'email': email.trim(), 'senha': senha},
    );
    return Usuario.fromJson(dados as Map<String, dynamic>);
  }

  /// Confere o token atual e devolve os dados atualizados do usuário.
  Future<Usuario> usuarioAtual() async {
    final dados = await _api.get('/auth/me');
    return Usuario.fromJson(dados as Map<String, dynamic>);
  }
}

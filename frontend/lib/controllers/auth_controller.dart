import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/sessao.dart';
import '../services/auth_service.dart';
import '../services/session_store.dart';

enum EstadoAuth { iniciando, deslogado, logado }

/// Estado de login do app. As telas escutam este controller (provider) para
/// decidir entre login e a área logada.
class AuthController extends ChangeNotifier {
  AuthController({
    required ApiClient api,
    required AuthService service,
    required SessionStore store,
  }) : _api = api,
       _service = service,
       _store = store {
    // Qualquer 401 numa chamada autenticada derruba a sessão.
    _api.aoExpirarSessao = _sessaoExpirou;
  }

  final ApiClient _api;
  final AuthService _service;
  final SessionStore _store;

  EstadoAuth _estado = EstadoAuth.iniciando;
  Sessao? _sessao;
  String? _aviso;

  EstadoAuth get estado => _estado;
  Sessao? get sessao => _sessao;

  /// Mensagem para a tela de login (ex.: "sessão expirou").
  String? get aviso => _aviso;

  /// Chamado na abertura do app: recupera a sessão salva, se houver.
  Future<void> iniciar() async {
    final salva = await _store.ler();
    if (salva == null) {
      _definir(EstadoAuth.deslogado, null);
      return;
    }

    _api.token = salva.token;
    try {
      final usuario = await _service.usuarioAtual();
      final atualizada = salva.comUsuario(usuario);
      await _store.salvar(atualizada);
      _definir(EstadoAuth.logado, atualizada);
    } on ApiException catch (e) {
      if (e.status == 401) {
        // Token salvo expirou: espera a limpeza terminar antes de seguir.
        await sair();
        return;
      }
      // Sem internet ou servidor fora: entra com os dados salvos.
      // A primeira chamada que falhar com 401 leva de volta ao login.
      _definir(EstadoAuth.logado, salva);
    }
  }

  Future<void> login(String email, String senha) async {
    final sessao = await _service.login(email, senha);
    _api.token = sessao.token;
    await _store.salvar(sessao);
    _aviso = null;
    _definir(EstadoAuth.logado, sessao);
  }

  /// Cria a conta de aluno e já entra com ela.
  Future<void> registrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    await _service.registrar(nome: nome, email: email, senha: senha);
    await login(email, senha);
  }

  Future<void> sair() async {
    _api.token = null;
    await _store.limpar();
    _definir(EstadoAuth.deslogado, null);
  }

  void _sessaoExpirou() {
    if (_estado == EstadoAuth.deslogado) return;
    _aviso = 'Sua sessão expirou. Entre novamente.';
    sair();
  }

  void _definir(EstadoAuth estado, Sessao? sessao) {
    _estado = estado;
    _sessao = sessao;
    notifyListeners();
  }
}

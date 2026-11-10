import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/sessao.dart';
import '../models/usuario.dart';

/// Guarda a sessão no armazenamento seguro do aparelho
/// (Keystore no Android, Keychain no iOS).
abstract class SessionStore {
  Future<Sessao?> ler();
  Future<void> salvar(Sessao sessao);
  Future<void> limpar();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kToken = 'token';
  static const _kId = 'usuario_id';
  static const _kNome = 'nome';
  static const _kTipo = 'tipo';

  @override
  Future<Sessao?> ler() async {
    try {
      final dados = await _storage.readAll();
      final token = dados[_kToken];
      final id = int.tryParse(dados[_kId] ?? '');
      final nome = dados[_kNome];
      final tipo = dados[_kTipo];
      if (token == null || id == null || nome == null || tipo == null) {
        return null;
      }
      return Sessao(
        token: token,
        usuarioId: id,
        nome: nome,
        tipo: TipoUsuario.deTexto(tipo),
      );
    } catch (_) {
      // Dados corrompidos ou de uma versão antiga: começa sem sessão.
      await limpar();
      return null;
    }
  }

  @override
  Future<void> salvar(Sessao sessao) async {
    await _storage.write(key: _kToken, value: sessao.token);
    await _storage.write(key: _kId, value: sessao.usuarioId.toString());
    await _storage.write(key: _kNome, value: sessao.nome);
    await _storage.write(key: _kTipo, value: sessao.tipo.name);
  }

  @override
  Future<void> limpar() async {
    try {
      await _storage.deleteAll();
    } catch (_) {
      // Nada a limpar.
    }
  }
}

/// Versão em memória, usada nos testes.
class MemorySessionStore implements SessionStore {
  MemorySessionStore([this._sessao]);

  Sessao? _sessao;

  @override
  Future<Sessao?> ler() async => _sessao;

  @override
  Future<void> salvar(Sessao sessao) async => _sessao = sessao;

  @override
  Future<void> limpar() async => _sessao = null;
}

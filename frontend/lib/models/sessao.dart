import 'usuario.dart';

/// Usuário logado e seu token. É o que fica salvo no aparelho.
class Sessao {
  const Sessao({
    required this.token,
    required this.usuarioId,
    required this.nome,
    required this.tipo,
  });

  final String token;
  final int usuarioId;
  final String nome;
  final TipoUsuario tipo;

  bool get ehAluno => tipo == TipoUsuario.aluno;
  bool get ehColaborador => tipo == TipoUsuario.colaborador;

  /// Monta a sessão a partir da resposta de POST /auth/login.
  factory Sessao.doLogin(Map<String, dynamic> json) => Sessao(
    token: json['access_token'] as String,
    usuarioId: json['id'] as int,
    nome: json['nome'] as String,
    tipo: TipoUsuario.deTexto(json['tipo'] as String),
  );

  Sessao comUsuario(Usuario usuario) => Sessao(
    token: token,
    usuarioId: usuario.id,
    nome: usuario.nome,
    tipo: usuario.tipo,
  );
}

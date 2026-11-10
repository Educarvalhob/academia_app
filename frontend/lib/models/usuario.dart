enum TipoUsuario {
  aluno('Aluno'),
  colaborador('Colaborador');

  const TipoUsuario(this.rotulo);

  /// Texto mostrado na tela.
  final String rotulo;

  static TipoUsuario deTexto(String valor) => TipoUsuario.values.firstWhere(
    (t) => t.name == valor,
    orElse: () => throw FormatException('Tipo de usuário inválido: $valor'),
  );
}

class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.tipo,
  });

  final int id;
  final String nome;
  final String email;
  final TipoUsuario tipo;

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'] as int,
    nome: json['nome'] as String,
    email: json['email'] as String,
    tipo: TipoUsuario.deTexto(json['tipo'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'email': email,
    'tipo': tipo.name,
  };
}

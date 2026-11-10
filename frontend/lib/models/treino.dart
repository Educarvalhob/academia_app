class Exercicio {
  const Exercicio({
    this.id,
    required this.nome,
    required this.series,
    required this.repeticoes,
    this.descanso,
    this.ordem = 0,
  });

  final int? id;
  final String nome;
  final int series;
  final String repeticoes; // texto, ex.: "8-12"
  final String? descanso; // texto, ex.: "60s"
  final int ordem;

  factory Exercicio.fromJson(Map<String, dynamic> json) => Exercicio(
    id: json['id'] as int?,
    nome: json['nome'] as String,
    series: json['series'] as int,
    repeticoes: json['repeticoes'] as String,
    descanso: json['descanso'] as String?,
    ordem: json['ordem'] as int? ?? 0,
  );

  /// Corpo enviado à API (a ordem é a posição na lista).
  Map<String, dynamic> toJson() => {
    'nome': nome,
    'series': series,
    'repeticoes': repeticoes,
    'descanso': descanso,
  };
}

class Treino {
  const Treino({
    required this.id,
    required this.nome,
    this.descricao,
    required this.alunoId,
    required this.alunoNome,
    required this.colaboradorId,
    required this.colaboradorNome,
    required this.criadoEm,
    required this.exercicios,
  });

  final int id;
  final String nome;
  final String? descricao;
  final int alunoId;
  final String alunoNome;
  final int colaboradorId;
  final String colaboradorNome;
  final DateTime criadoEm;
  final List<Exercicio> exercicios;

  factory Treino.fromJson(Map<String, dynamic> json) => Treino(
    id: json['id'] as int,
    nome: json['nome'] as String,
    descricao: json['descricao'] as String?,
    alunoId: json['aluno_id'] as int,
    alunoNome: json['aluno_nome'] as String,
    colaboradorId: json['colaborador_id'] as int,
    colaboradorNome: json['colaborador_nome'] as String,
    criadoEm: DateTime.parse(json['criado_em'] as String),
    exercicios: (json['exercicios'] as List)
        .map((e) => Exercicio.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Dados para criar ou editar um treino (POST/PUT /treinos).
class TreinoForm {
  const TreinoForm({
    required this.nome,
    this.descricao,
    required this.alunoId,
    required this.exercicios,
  });

  final String nome;
  final String? descricao;
  final int alunoId;
  final List<Exercicio> exercicios;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'descricao': descricao,
    'aluno_id': alunoId,
    'exercicios': exercicios.map((e) => e.toJson()).toList(),
  };
}

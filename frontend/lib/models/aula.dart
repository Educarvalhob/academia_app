class Aula {
  const Aula({
    required this.id,
    required this.nome,
    this.descricao,
    required this.categoria,
    required this.dataHora,
    required this.duracaoMin,
    required this.local,
    required this.vagas,
    required this.instrutorId,
    required this.instrutorNome,
    this.inscritos = 0,
    int? vagasRestantes,
    this.inscrito = false,
  }) : vagasRestantes = vagasRestantes ?? vagas - inscritos;

  final int id;
  final String nome;
  final String? descricao;
  final String categoria;
  final DateTime dataHora;
  final int duracaoMin;
  final String local;
  final int vagas;
  final int instrutorId;
  final String instrutorNome;

  /// Alunos inscritos e vagas que ainda sobram (calculadas pela API).
  final int inscritos;
  final int vagasRestantes;

  /// Se o usuário logado está inscrito nesta aula.
  final bool inscrito;

  bool get lotada => vagasRestantes <= 0;

  factory Aula.fromJson(Map<String, dynamic> json) => Aula(
    id: json['id'] as int,
    nome: json['nome'] as String,
    descricao: json['descricao'] as String?,
    categoria: json['categoria'] as String,
    dataHora: DateTime.parse(json['data_hora'] as String),
    duracaoMin: json['duracao_min'] as int,
    local: json['local'] as String,
    vagas: json['vagas'] as int,
    instrutorId: json['instrutor_id'] as int,
    instrutorNome: json['instrutor_nome'] as String,
    inscritos: json['inscritos'] as int? ?? 0,
    vagasRestantes: json['vagas_restantes'] as int?,
    inscrito: json['inscrito'] as bool? ?? false,
  );
}

/// Dados para criar ou editar uma aula (POST/PUT /aulas).
class AulaForm {
  const AulaForm({
    required this.nome,
    this.descricao,
    required this.categoria,
    required this.dataHora,
    required this.duracaoMin,
    required this.local,
    required this.vagas,
  });

  final String nome;
  final String? descricao;
  final String categoria;
  final DateTime dataHora;
  final int duracaoMin;
  final String local;
  final int vagas;

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'descricao': descricao,
    'categoria': categoria,
    // Horário local, sem fuso (a API guarda o horário da academia).
    'data_hora': dataHora.toIso8601String().split('.').first,
    'duracao_min': duracaoMin,
    'local': local,
    'vagas': vagas,
  };
}

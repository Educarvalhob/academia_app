// lib/models/atividade.dart
class Atividade {
  final int id;
  final String nome;
  final String descricao;

  Atividade({
    required this.id,
    required this.nome,
    required this.descricao,
  });

  factory Atividade.fromJson(Map<String, dynamic> json) {
    return Atividade(
      id: json['id'],
      nome: json['nome'],
      descricao: json['descricao'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'descricao': descricao,
      };
}

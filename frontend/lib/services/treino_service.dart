import '../core/api_client.dart';
import '../models/treino.dart';

class TreinoService {
  TreinoService(this._api);

  final ApiClient _api;

  List<Treino> _lista(dynamic dados) => (dados as List)
      .map((t) => Treino.fromJson(t as Map<String, dynamic>))
      .toList();

  /// Treinos do aluno logado.
  Future<List<Treino>> meus() async => _lista(await _api.get('/treinos/meus'));

  /// Todos os treinos (colaborador), com filtro opcional por aluno.
  Future<List<Treino>> listar({int? alunoId}) async => _lista(
    await _api.get(
      '/treinos/',
      query: alunoId == null ? null : {'aluno_id': '$alunoId'},
    ),
  );

  Future<Treino> criar(TreinoForm treino) async => Treino.fromJson(
    await _api.post('/treinos/', corpo: treino.toJson())
        as Map<String, dynamic>,
  );

  Future<Treino> atualizar(int id, TreinoForm treino) async => Treino.fromJson(
    await _api.put('/treinos/$id', corpo: treino.toJson())
        as Map<String, dynamic>,
  );

  Future<void> excluir(int id) => _api.delete('/treinos/$id');
}

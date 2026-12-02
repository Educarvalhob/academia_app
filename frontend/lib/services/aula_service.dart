import '../core/api_client.dart';
import '../core/formatos.dart';
import '../models/aula.dart';

class AulaService {
  AulaService(this._api);

  final ApiClient _api;

  /// Aulas em ordem cronológica, com filtro opcional por período (inclusivo).
  Future<List<Aula>> listar({DateTime? de, DateTime? ate}) async {
    final dados = await _api.get(
      '/aulas/',
      query: {
        if (de != null) 'de': Formatos.dataApi(de),
        if (ate != null) 'ate': Formatos.dataApi(ate),
      },
    );
    return (dados as List)
        .map((a) => Aula.fromJson(a as Map<String, dynamic>))
        .toList();
  }

  Future<Aula> criar(AulaForm aula) async => Aula.fromJson(
    await _api.post('/aulas/', corpo: aula.toJson()) as Map<String, dynamic>,
  );

  Future<Aula> atualizar(int id, AulaForm aula) async => Aula.fromJson(
    await _api.put('/aulas/$id', corpo: aula.toJson()) as Map<String, dynamic>,
  );

  Future<void> excluir(int id) => _api.delete('/aulas/$id');

  /// Inscreve o aluno logado; a aula volta com as vagas já atualizadas.
  Future<Aula> inscrever(int id) async => Aula.fromJson(
    await _api.post('/aulas/$id/inscricao') as Map<String, dynamic>,
  );

  /// Cancela a inscrição do aluno logado e devolve a vaga.
  Future<Aula> cancelarInscricao(int id) async => Aula.fromJson(
    await _api.delete('/aulas/$id/inscricao') as Map<String, dynamic>,
  );
}

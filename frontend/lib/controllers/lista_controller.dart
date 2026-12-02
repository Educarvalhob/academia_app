import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/formatos.dart';
import '../models/aula.dart';
import '../models/treino.dart';
import '../models/usuario.dart';
import '../services/aula_service.dart';
import '../services/treino_service.dart';
import '../services/usuario_service.dart';

/// Base dos controllers de lista: guarda os itens, se está carregando e o
/// último erro. As telas só leem esses campos e chamam [carregar].
abstract class ListaController<T> extends ChangeNotifier {
  List<T> _itens = const [];
  bool _carregando = false;
  bool _jaCarregou = false;
  String? _erro;
  bool _descartado = false;

  List<T> get itens => _itens;
  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Primeira carga ainda em andamento (sem nada para mostrar).
  bool get carregandoPrimeiraVez => !_jaCarregou && _erro == null;

  @protected
  Future<List<T>> buscar();

  Future<void> carregar() async {
    if (_carregando) return;
    _carregando = true;
    _avisar();
    try {
      _itens = await buscar();
      _erro = null;
    } on ApiException catch (e) {
      // Mantém os itens que já estavam na tela; só mostra o erro.
      _erro = e.mensagem;
    } finally {
      _jaCarregou = true;
      _carregando = false;
      _avisar();
    }
  }

  /// Troca a lista local sem ir ao servidor (usado após criar/editar/excluir).
  @protected
  void substituirItens(List<T> novos) {
    _itens = novos;
    _avisar();
  }

  /// Remove da tela na hora e só depois chama a API. Se a API falhar,
  /// o item volta para a lista e o erro sobe para a tela mostrar.
  @protected
  Future<void> excluirOtimista(
    bool Function(T) ehOItem,
    Future<void> Function() chamada,
  ) async {
    final antes = _itens;
    substituirItens(_itens.where((i) => !ehOItem(i)).toList());
    try {
      await chamada();
    } catch (_) {
      substituirItens(antes);
      rethrow;
    }
  }

  void _avisar() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}

/// Treinos do aluno logado (GET /treinos/meus).
class TreinosAlunoController extends ListaController<Treino> {
  TreinosAlunoController(this._service);

  final TreinoService _service;

  @override
  Future<List<Treino>> buscar() => _service.meus();
}

/// Treinos de todos os alunos, para o colaborador (GET /treinos).
class TreinosColaboradorController extends ListaController<Treino> {
  TreinosColaboradorController(this._service);

  final TreinoService _service;

  @override
  Future<List<Treino>> buscar() => _service.listar();

  /// Cria e coloca no topo da lista (a lista é do mais novo para o mais antigo).
  Future<Treino> criar(TreinoForm form) async {
    final treino = await _service.criar(form);
    substituirItens([treino, ...itens]);
    return treino;
  }

  Future<Treino> atualizar(int id, TreinoForm form) async {
    final treino = await _service.atualizar(id, form);
    substituirItens([for (final t in itens) t.id == id ? treino : t]);
    return treino;
  }

  Future<void> excluir(int id) =>
      excluirOtimista((t) => t.id == id, () => _service.excluir(id));
}

/// Alunos para o dropdown do formulário de treino (GET /usuarios?tipo=aluno).
class AlunosController extends ListaController<Usuario> {
  AlunosController(this._service);

  final UsuarioService _service;

  @override
  Future<List<Usuario>> buscar() => _service.listarAlunos();
}

/// Calendário: aulas de hoje em diante (GET /aulas?de=hoje).
class AulasController extends ListaController<Aula> {
  AulasController(this._service, {DateTime Function()? agora})
    : _agora = agora ?? DateTime.now;

  final AulaService _service;
  final DateTime Function() _agora;

  @override
  Future<List<Aula>> buscar() => _service.listar(de: _agora());

  /// Aulas agrupadas por dia, na ordem do calendário.
  Map<DateTime, List<Aula>> get porDia {
    final grupos = <DateTime, List<Aula>>{};
    for (final aula in itens) {
      grupos.putIfAbsent(Formatos.soDia(aula.dataHora), () => []).add(aula);
    }
    return grupos;
  }

  Future<Aula> criar(AulaForm form) async {
    final aula = await _service.criar(form);
    _colocarNaLista(aula, semId: null);
    return aula;
  }

  Future<Aula> atualizar(int id, AulaForm form) async {
    final aula = await _service.atualizar(id, form);
    _colocarNaLista(aula, semId: id);
    return aula;
  }

  Future<void> excluir(int id) =>
      excluirOtimista((a) => a.id == id, () => _service.excluir(id));

  /// Aulas com inscrição ou cancelamento em andamento (o botão fica travado).
  final Set<int> _alterandoInscricao = {};

  bool alterandoInscricao(int id) => _alterandoInscricao.contains(id);

  Future<Aula> inscrever(int id) =>
      _mudarInscricao(id, () => _service.inscrever(id));

  Future<Aula> cancelarInscricao(int id) =>
      _mudarInscricao(id, () => _service.cancelarInscricao(id));

  Future<Aula> _mudarInscricao(int id, Future<Aula> Function() chamada) async {
    _alterandoInscricao.add(id);
    _avisar();
    try {
      final aula = await chamada();
      _colocarNaLista(aula, semId: id);
      return aula;
    } on ApiException catch (e) {
      // 409: a aula lotou, já começou ou o estado mudou em outro aparelho.
      // Recarrega para a tela mostrar as vagas de verdade.
      if (e.status == 409 || e.status == 404) unawaited(carregar());
      rethrow;
    } finally {
      _alterandoInscricao.remove(id);
      _avisar();
    }
  }

  /// Insere (ou troca) a aula mantendo a ordem cronológica. Aulas de dias
  /// anteriores a hoje não aparecem no calendário.
  void _colocarNaLista(Aula aula, {required int? semId}) {
    final lista = [
      for (final a in itens)
        if (a.id != semId) a,
    ];
    if (!aula.dataHora.isBefore(Formatos.soDia(_agora()))) lista.add(aula);
    lista.sort((a, b) => a.dataHora.compareTo(b.dataHora));
    substituirItens(lista);
  }
}

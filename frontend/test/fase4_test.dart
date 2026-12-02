import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/lista_controller.dart';
import 'package:frontend/core/api_client.dart';
import 'package:frontend/core/formatos.dart';
import 'package:frontend/main.dart';
import 'package:frontend/models/aula.dart';
import 'package:frontend/models/sessao.dart';
import 'package:frontend/models/treino.dart';
import 'package:frontend/models/usuario.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/services/aula_service.dart';
import 'package:frontend/services/session_store.dart';
import 'package:frontend/services/treino_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object? corpo, [int status = 200]) => http.Response(
  corpo == null ? '' : jsonEncode(corpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _carla = Sessao(
  token: 't',
  usuarioId: 1,
  nome: 'Carla Mendes',
  tipo: TipoUsuario.colaborador,
);

/// API falsa com estado em memória, imitando as regras do backend.
class _ApiFalsa {
  _ApiFalsa({this.falharExclusao = false});

  final bool falharExclusao;
  int _proximoId = 100;

  final treinos = <Map<String, dynamic>>[
    _treino(
      1,
      'Treino da Carla',
      colaboradorId: 1,
      colaboradorNome: 'Carla Mendes',
    ),
    _treino(
      2,
      'Treino do Paulo',
      colaboradorId: 7,
      colaboradorNome: 'Paulo Lima',
    ),
  ];
  final aulas = <Map<String, dynamic>>[];

  static Map<String, dynamic> _treino(
    int id,
    String nome, {
    required int colaboradorId,
    required String colaboradorNome,
  }) => {
    'id': id,
    'nome': nome,
    'descricao': null,
    'aluno_id': 2,
    'aluno_nome': 'Ana Souza',
    'colaborador_id': colaboradorId,
    'colaborador_nome': colaboradorNome,
    'criado_em': '2026-11-0${id}T10:00:00',
    'exercicios': [
      {
        'id': id,
        'nome': 'Supino',
        'series': 3,
        'repeticoes': '10',
        'descanso_seg': 60,
        'ordem': 0,
      },
    ],
  };

  /// Corpos recebidos em PUT /treinos/{id}.
  final corposEdicao = <Map<String, dynamic>>[];

  MockClient get cliente => MockClient((req) async {
    final p = req.url.path;
    if (p == '/auth/me') {
      return _json({
        'id': 1,
        'nome': 'Carla Mendes',
        'email': 'carla@academia.com',
        'tipo': 'colaborador',
        'criado_em': '2026-11-01T10:00:00',
      });
    }
    if (p == '/usuarios/') {
      return _json([
        {
          'id': 2,
          'nome': 'Ana Souza',
          'email': 'ana@a.com',
          'tipo': 'aluno',
          'criado_em': '2026-11-01T10:00:00',
        },
        {
          'id': 3,
          'nome': 'Bruno Lima',
          'email': 'bruno@a.com',
          'tipo': 'aluno',
          'criado_em': '2026-11-01T10:00:00',
        },
      ]);
    }
    if (p == '/treinos/' && req.method == 'GET') return _json(treinos);
    if (p == '/treinos/' && req.method == 'POST') {
      final corpo = jsonDecode(req.body) as Map<String, dynamic>;
      final id = _proximoId++;
      final novo = {
        'id': id,
        'nome': corpo['nome'],
        'descricao': corpo['descricao'],
        'aluno_id': corpo['aluno_id'],
        'aluno_nome': corpo['aluno_id'] == 3 ? 'Bruno Lima' : 'Ana Souza',
        'colaborador_id': 1,
        'colaborador_nome': 'Carla Mendes',
        'criado_em': '2026-11-09T12:00:00',
        'exercicios': [
          for (final (i, e) in (corpo['exercicios'] as List).indexed)
            {...e as Map<String, dynamic>, 'id': id * 10 + i, 'ordem': i},
        ],
      };
      treinos.insert(0, novo);
      return _json(novo, 201);
    }
    if (p.startsWith('/treinos/') && req.method == 'PUT') {
      final corpo = jsonDecode(req.body) as Map<String, dynamic>;
      corposEdicao.add(corpo);
      final i = treinos.indexWhere((t) => '/treinos/${t['id']}' == p);
      treinos[i] = {
        ...treinos[i],
        'nome': corpo['nome'],
        'descricao': corpo['descricao'],
      };
      return _json(treinos[i]);
    }
    if (p.startsWith('/treinos/') && req.method == 'DELETE') {
      if (falharExclusao) return _json({'detail': 'Erro no servidor.'}, 500);
      treinos.removeWhere((t) => '/treinos/${t['id']}' == p);
      return _json(null, 204);
    }
    if (p == '/aulas/' && req.method == 'GET') return _json(aulas);
    if (p == '/aulas/' && req.method == 'POST') {
      final corpo = jsonDecode(req.body) as Map<String, dynamic>;
      final nova = {
        ...corpo,
        'id': _proximoId++,
        'instrutor_id': 1,
        'instrutor_nome': 'Carla Mendes',
      };
      aulas.add(nova);
      return _json(nova, 201);
    }
    return _json({'detail': 'Not Found'}, 404);
  });
}

Future<void> _abrirComoCarla(WidgetTester tester, _ApiFalsa falsa) async {
  // Tela alta para o formulário e a lista caberem sem rolagem.
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final api = ApiClient(baseUrl: 'http://api', httpClient: falsa.cliente);
  final auth = AuthController(
    api: api,
    service: AuthService(api),
    store: MemorySessionStore(_carla),
  );
  await auth.iniciar();
  await tester.pumpWidget(AcademiaApp(api: api, auth: auth));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(Formatos.iniciar);

  group('Controllers', () {
    test('criar coloca o treino no topo da lista', () async {
      final falsa = _ApiFalsa();
      final c = TreinosColaboradorController(
        TreinoService(
          ApiClient(baseUrl: 'http://api', httpClient: falsa.cliente),
        ),
      );
      await c.carregar();
      final novo = await c.criar(
        const TreinoForm(
          nome: 'Novo',
          alunoId: 3,
          exercicios: [
            Exercicio(nome: 'Agachamento', series: 4, repeticoes: '8'),
          ],
        ),
      );
      expect(c.itens.first.id, novo.id);
      expect(c.itens.first.alunoNome, 'Bruno Lima');
    });

    test('exclusão que falha devolve o item para a lista', () async {
      final falsa = _ApiFalsa(falharExclusao: true);
      final c = TreinosColaboradorController(
        TreinoService(
          ApiClient(baseUrl: 'http://api', httpClient: falsa.cliente),
        ),
      );
      await c.carregar();
      await expectLater(c.excluir(1), throwsA(isA<ApiException>()));
      expect(c.itens.map((t) => t.id), [1, 2]);
    });

    test('aula nova entra na ordem; aula no passado não aparece', () async {
      final falsa = _ApiFalsa();
      final c = AulasController(
        AulaService(
          ApiClient(baseUrl: 'http://api', httpClient: falsa.cliente),
        ),
        agora: () => DateTime(2026, 11, 9, 15),
      );
      await c.carregar();
      AulaForm aula(String nome, DateTime quando) => AulaForm(
        nome: nome,
        categoria: 'Yoga',
        dataHora: quando,
        duracaoMin: 60,
        local: 'Sala 1',
        vagas: 10,
      );
      await c.criar(aula('Tarde', DateTime(2026, 11, 12, 18)));
      await c.criar(aula('Manhã', DateTime(2026, 11, 12, 7)));
      await c.criar(aula('Ontem', DateTime(2026, 11, 8, 7)));
      expect(c.itens.map((a) => a.nome), ['Manhã', 'Tarde']);
    });
  });

  group('Colaborador', () {
    testWidgets('editar e excluir só aparecem nos próprios treinos', (
      tester,
    ) async {
      await _abrirComoCarla(tester, _ApiFalsa());

      expect(find.text('Cadastrar Novo Treino'), findsOneWidget);
      expect(find.text('Treino da Carla'), findsOneWidget);
      expect(find.text('Treino do Paulo'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Excluir'), findsOneWidget);
    });

    testWidgets('formulário vazio mostra as validações', (tester) async {
      await _abrirComoCarla(tester, _ApiFalsa());
      await tester.tap(find.text('Cadastrar treino'));
      await tester.pumpAndSettle();

      expect(find.text('Informe o nome do treino.'), findsOneWidget);
      expect(find.text('Selecione o aluno.'), findsOneWidget);
      expect(find.text('Informe o exercício.'), findsOneWidget);
      expect(find.text('Informe as repetições.'), findsOneWidget);
    });

    testWidgets('cria treino com dois exercícios e ele aparece na lista', (
      tester,
    ) async {
      final falsa = _ApiFalsa();
      await _abrirComoCarla(tester, falsa);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome do treino *'),
        'Treino C',
      );
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bruno Lima').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar exercício'));
      await tester.pumpAndSettle();
      final nomes = find.widgetWithText(TextFormField, 'Nome do exercício *');
      final reps = find.widgetWithText(TextFormField, 'Repetições *');
      await tester.enterText(nomes.at(0), 'Agachamento');
      await tester.enterText(reps.at(0), '8-10');
      await tester.enterText(nomes.at(1), 'Leg press');
      await tester.enterText(reps.at(1), '12');

      await tester.tap(find.text('Cadastrar treino'));
      await tester.pumpAndSettle();

      final enviado = falsa.treinos.first;
      expect(enviado['nome'], 'Treino C');
      expect(enviado['aluno_id'], 3);
      expect((enviado['exercicios'] as List).length, 2);
      expect(find.text('Treino C'), findsOneWidget);
      expect(find.text('Aluno: Bruno Lima'), findsOneWidget);
      expect(find.textContaining('criado para Bruno Lima'), findsOneWidget);
      // Formulário limpo para o próximo treino.
      expect(find.widgetWithText(TextFormField, 'Treino C'), findsNothing);
    });

    testWidgets('excluir pede confirmação e remove o card', (tester) async {
      final falsa = _ApiFalsa();
      await _abrirComoCarla(tester, falsa);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir treino?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Treino da Carla'), findsOneWidget);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Excluir').last);
      await tester.pumpAndSettle();
      expect(find.text('Treino da Carla'), findsNothing);
      expect(falsa.treinos.map((t) => t['id']), [2]);
    });

    testWidgets('editar abre o formulário já preenchido', (tester) async {
      await _abrirComoCarla(tester, _ApiFalsa());
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.text('Editar treino'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Treino da Carla'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, 'Supino'), findsOneWidget);
      // O aluno aparece fixo, sem a lista para escolher outro.
      expect(find.widgetWithText(TextFormField, 'Ana Souza'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    });

    testWidgets('editar salva sem enviar o aluno', (tester) async {
      final falsa = _ApiFalsa();
      await _abrirComoCarla(tester, falsa);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Treino da Carla'),
        'Treino editado',
      );
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(falsa.corposEdicao, hasLength(1));
      expect(falsa.corposEdicao.single['nome'], 'Treino editado');
      expect(falsa.corposEdicao.single.containsKey('aluno_id'), isFalse);
    });

    testWidgets('calendário abre o formulário de aula com instrutor fixo', (
      tester,
    ) async {
      await _abrirComoCarla(tester, _ApiFalsa());
      await tester.tap(find.text('Calendário'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cadastrar nova atividade'));
      await tester.pumpAndSettle();
      expect(find.text('Cadastrar Nova Atividade'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Carla Mendes'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cadastrar atividade'));
      await tester.pumpAndSettle();
      expect(find.text('Informe o nome.'), findsOneWidget);
      expect(find.text('Escolha a categoria.'), findsOneWidget);
      expect(find.text('Escolha a data.'), findsOneWidget);
      expect(find.text('Escolha o horário.'), findsOneWidget);
    });
  });
}

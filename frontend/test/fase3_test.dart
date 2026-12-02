import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/lista_controller.dart';
import 'package:frontend/core/api_client.dart';
import 'package:frontend/core/formatos.dart';
import 'package:frontend/main.dart';
import 'package:frontend/models/sessao.dart';
import 'package:frontend/models/usuario.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/services/aula_service.dart';
import 'package:frontend/services/session_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object corpo, [int status = 200]) => http.Response(
  jsonEncode(corpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _ana = Sessao(
  token: 't',
  usuarioId: 2,
  nome: 'Ana Souza',
  tipo: TipoUsuario.aluno,
);

final _treinoJson = {
  'id': 1,
  'nome': 'Treino A - Superiores',
  'descricao': 'Foco em peito.',
  'aluno_id': 2,
  'aluno_nome': 'Ana Souza',
  'colaborador_id': 1,
  'colaborador_nome': 'Carla Mendes',
  'criado_em': '2026-11-09T10:00:00',
  'exercicios': [
    {
      'id': 1,
      'nome': 'Supino reto',
      'series': 4,
      'repeticoes': '8-12',
      'descanso_seg': 90,
      'ordem': 0,
    },
  ],
};

Map<String, dynamic> _aula(int id, String dataHora, String categoria) => {
  'id': id,
  'nome': 'Aula $id',
  'descricao': null,
  'categoria': categoria,
  'data_hora': dataHora,
  'duracao_min': 45,
  'local': 'Sala 2',
  'vagas': 15,
  'instrutor_id': 1,
  'instrutor_nome': 'Carla Mendes',
};

/// API falsa. [treinos] e [aulas] definem o que as listas devolvem.
MockClient _api({
  List<Object> treinos = const [],
  List<Object> aulas = const [],
  List<String>? chamadas,
}) => MockClient((req) async {
  chamadas?.add(req.url.toString());
  switch (req.url.path) {
    case '/auth/me':
      return _json({
        'id': 2,
        'nome': 'Ana Souza',
        'email': 'ana@academia.com',
        'tipo': 'aluno',
        'criado_em': '2026-11-09T10:00:00',
      });
    case '/treinos/meus':
      return _json(treinos);
    case '/aulas/':
      return _json(aulas);
    case '/auth/registro':
      final corpo = jsonDecode(req.body) as Map<String, dynamic>;
      if (corpo['email'] == 'ana@academia.com') {
        return _json({'detail': 'E-mail já cadastrado.'}, 409);
      }
      return _json({
        'id': 9,
        'nome': corpo['nome'],
        'email': corpo['email'],
        'tipo': 'aluno',
        'criado_em': '2026-11-09T10:00:00',
      }, 201);
    case '/auth/login':
      return _json({
        'access_token': 'novo',
        'token_type': 'bearer',
        'id': 9,
        'nome': 'Novo Aluno',
        'tipo': 'aluno',
      });
  }
  return _json({'detail': 'Not Found'}, 404);
});

Future<void> _abrirApp(
  WidgetTester tester,
  MockClient cliente, {
  Sessao? salva,
}) async {
  final api = ApiClient(baseUrl: 'http://api', httpClient: cliente);
  final auth = AuthController(
    api: api,
    service: AuthService(api),
    store: MemorySessionStore(salva),
  );
  await auth.iniciar();
  await tester.pumpWidget(AcademiaApp(api: api, auth: auth));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(Formatos.iniciar);

  group('Formatos', () {
    test('datas e durações em português', () {
      expect(
        Formatos.dia(DateTime(2026, 11, 10)),
        'Terça-feira, 10 de novembro',
      );
      expect(Formatos.data(DateTime(2026, 11, 9)), '09/11/2026');
      expect(Formatos.duracao(45), '45 min');
      expect(Formatos.duracao(60), '1h');
      expect(Formatos.duracao(90), '1h30');
      expect(Formatos.descanso(45), '45s');
      expect(Formatos.descanso(60), '1 min');
      expect(Formatos.descanso(90), '1 min 30s');
    });
  });

  group('AulasController', () {
    test('pede aulas a partir de hoje e agrupa por dia', () async {
      final chamadas = <String>[];
      final api = ApiClient(
        baseUrl: 'http://api',
        httpClient: _api(
          chamadas: chamadas,
          aulas: [
            _aula(1, '2026-11-10T07:00:00', 'Yoga'),
            _aula(2, '2026-11-10T18:30:00', 'Spinning'),
            _aula(3, '2026-11-11T19:00:00', 'CrossFit'),
          ],
        ),
      );
      final c = AulasController(
        AulaService(api),
        agora: () => DateTime(2026, 11, 9, 15),
      );
      await c.carregar();

      expect(chamadas.single, 'http://api/aulas/?de=2026-11-09');
      expect(c.porDia.keys, [DateTime(2026, 11, 10), DateTime(2026, 11, 11)]);
      expect(c.porDia[DateTime(2026, 11, 10)]!.length, 2);
    });
  });

  group('Aluno', () {
    testWidgets('vê o card do treino com exercícios', (tester) async {
      await _abrirApp(tester, _api(treinos: [_treinoJson]), salva: _ana);

      expect(find.text('Meus Treinos'), findsOneWidget);
      expect(find.text('Treino A - Superiores'), findsOneWidget);
      expect(find.text('1 exercício'), findsOneWidget);
      expect(find.text('Criado em 09/11/2026'), findsOneWidget);
      expect(find.text('Por: Carla Mendes'), findsOneWidget);
      expect(find.text('4 séries • 8-12 repetições'), findsOneWidget);
      expect(find.text('1 min 30s'), findsOneWidget);
    });

    testWidgets('sem treinos mostra o estado vazio', (tester) async {
      await _abrirApp(tester, _api(), salva: _ana);
      expect(find.text('Nenhum treino cadastrado ainda.'), findsOneWidget);
    });

    testWidgets('calendário agrupa as aulas por dia', (tester) async {
      await _abrirApp(
        tester,
        _api(
          aulas: [
            _aula(1, '2026-11-10T07:00:00', 'Yoga'),
            _aula(2, '2026-11-11T19:00:00', 'CrossFit'),
          ],
        ),
        salva: _ana,
      );
      await tester.tap(find.text('Calendário'));
      await tester.pumpAndSettle();

      expect(find.text('Calendário de Atividades'), findsOneWidget);
      expect(find.text('Terça-feira, 10 de novembro'), findsOneWidget);
      expect(find.text('Quarta-feira, 11 de novembro'), findsOneWidget);
      expect(find.text('07:00 às 07:45 • 45 min'), findsOneWidget);
      expect(find.text('Yoga'), findsOneWidget);
      expect(find.text('15 vagas disponíveis de 15'), findsNWidgets(2));
    });

    testWidgets('calendário vazio', (tester) async {
      await _abrirApp(tester, _api(), salva: _ana);
      await tester.tap(find.text('Calendário'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nenhuma atividade agendada no momento.'),
        findsOneWidget,
      );
    });
  });

  group('Cadastro', () {
    Future<void> abrirCadastro(WidgetTester tester) async {
      await _abrirApp(tester, _api());
      await tester.tap(find.text('Não tem uma conta? Cadastre-se'));
      await tester.pumpAndSettle();
    }

    Future<void> preencher(
      WidgetTester tester, {
      String email = 'novo@academia.com',
      String confirmar = 'senha123',
    }) async {
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Novo Aluno');
      await tester.enterText(campos.at(1), email);
      await tester.enterText(campos.at(2), 'senha123');
      await tester.enterText(campos.at(3), confirmar);
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
    }

    testWidgets('senhas diferentes não enviam', (tester) async {
      await abrirCadastro(tester);
      await preencher(tester, confirmar: 'outra123');
      expect(find.text('As senhas não coincidem.'), findsOneWidget);
    });

    testWidgets('e-mail repetido mostra o erro da API', (tester) async {
      await abrirCadastro(tester);
      await preencher(tester, email: 'ana@academia.com');
      expect(find.text('E-mail já cadastrado.'), findsOneWidget);
    });

    testWidgets('cadastro certo entra direto na área do aluno', (tester) async {
      await abrirCadastro(tester);
      await preencher(tester);
      expect(find.text('Criar Conta'), findsNothing);
      expect(find.text('Meus Treinos'), findsOneWidget);
      expect(find.text('Aluno'), findsOneWidget);
    });
  });
}

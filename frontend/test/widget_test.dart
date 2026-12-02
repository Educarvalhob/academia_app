import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/core/api_client.dart';
import 'package:frontend/main.dart';
import 'package:frontend/models/sessao.dart';
import 'package:frontend/models/treino.dart';
import 'package:frontend/models/usuario.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/services/session_store.dart';
import 'package:frontend/widgets/badges.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object corpo, int status) => http.Response(
  jsonEncode(corpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _sessaoAluno = Sessao(
  token: 'token-salvo',
  usuarioId: 2,
  nome: 'Ana Souza',
  tipo: TipoUsuario.aluno,
);

/// Servidor falso que imita as rotas de autenticação da API.
MockClient _servidorFalso({bool tokenValido = true}) => MockClient((req) async {
  final auth = req.headers['Authorization'];
  if (req.url.path == '/auth/login') {
    final campos = Uri.splitQueryString(req.body);
    if (campos['password'] != 'senha123') {
      return _json({'detail': 'E-mail ou senha inválidos.'}, 401);
    }
    return _json({
      'access_token': 'novo-token',
      'token_type': 'bearer',
      'id': 1,
      'nome': 'Carla Mendes',
      'tipo': 'colaborador',
    }, 200);
  }
  if (req.url.path == '/auth/me') {
    if (!tokenValido || auth == null) {
      return _json({'detail': 'Token inválido ou expirado.'}, 401);
    }
    return _json({
      'id': 2,
      'nome': 'Ana Souza',
      'email': 'ana@academia.com',
      'tipo': 'aluno',
      'criado_em': '2026-11-09T10:00:00',
    }, 200);
  }
  return _json({'detail': 'Not Found'}, 404);
});

({ApiClient api, AuthController auth, MemorySessionStore store}) _montar(
  MockClient cliente, {
  Sessao? salva,
}) {
  final api = ApiClient(baseUrl: 'http://api', httpClient: cliente);
  final store = MemorySessionStore(salva);
  final auth = AuthController(
    api: api,
    service: AuthService(api),
    store: store,
  );
  return (api: api, auth: auth, store: store);
}

void main() {
  group('ApiClient', () {
    test('envia o token e devolve o JSON', () async {
      String? recebido;
      final api = ApiClient(
        baseUrl: 'http://api',
        httpClient: MockClient((req) async {
          recebido = req.headers['Authorization'];
          return _json([1, 2], 200);
        }),
      )..token = 'abc';
      expect(await api.get('/x'), [1, 2]);
      expect(recebido, 'Bearer abc');
    });

    test('usa o detail da API como mensagem', () async {
      final api = ApiClient(
        baseUrl: 'http://api',
        httpClient: MockClient(
          (_) async => _json({'detail': 'E-mail já cadastrado.'}, 409),
        ),
      );
      expect(
        () => api.post('/auth/registro', corpo: {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.mensagem, 'mensagem', 'E-mail já cadastrado.')
              .having((e) => e.status, 'status', 409),
        ),
      );
    });

    test('traduz erro 422 de validação para o campo', () async {
      final api = ApiClient(
        baseUrl: 'http://api',
        httpClient: MockClient(
          (_) async => _json({
            'detail': [
              {
                'loc': ['body', 'senha'],
                'msg': 'too short',
              },
            ],
          }, 422),
        ),
      );
      expect(
        () => api.post('/auth/registro', corpo: {}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Confira o campo "senha".',
          ),
        ),
      );
    });

    test('falha de rede vira mensagem de conexão', () async {
      final api = ApiClient(
        baseUrl: 'http://api',
        httpClient: MockClient(
          (_) async => throw http.ClientException('offline'),
        ),
      );
      expect(
        () => api.get('/aulas'),
        throwsA(
          isA<ApiException>().having((e) => e.semConexao, 'semConexao', true),
        ),
      );
    });

    test('401 com token avisa que a sessão expirou', () async {
      var expirou = false;
      final api =
          ApiClient(
              baseUrl: 'http://api',
              httpClient: MockClient((_) async => _json({'detail': 'x'}, 401)),
            )
            ..token = 'velho'
            ..aoExpirarSessao = () => expirou = true;
      await expectLater(api.get('/treinos/meus'), throwsA(isA<ApiException>()));
      expect(expirou, isTrue);
    });
  });

  group('AuthController', () {
    test('sem sessão salva vai para o login', () async {
      final t = _montar(_servidorFalso());
      await t.auth.iniciar();
      expect(t.auth.estado, EstadoAuth.deslogado);
    });

    test('sessão salva e válida entra direto', () async {
      final t = _montar(_servidorFalso(), salva: _sessaoAluno);
      await t.auth.iniciar();
      expect(t.auth.estado, EstadoAuth.logado);
      expect(t.api.token, 'token-salvo');
    });

    test('token expirado limpa a sessão e avisa', () async {
      final t = _montar(
        _servidorFalso(tokenValido: false),
        salva: _sessaoAluno,
      );
      await t.auth.iniciar();
      expect(t.auth.estado, EstadoAuth.deslogado);
      expect(await t.store.ler(), isNull);
      expect(t.auth.aviso, contains('expirou'));
    });

    test('servidor fora do ar mantém a sessão salva', () async {
      final t = _montar(
        MockClient((_) async => throw http.ClientException('offline')),
        salva: _sessaoAluno,
      );
      await t.auth.iniciar();
      expect(t.auth.estado, EstadoAuth.logado);
    });

    test('login salva a sessão e sair apaga', () async {
      final t = _montar(_servidorFalso());
      await t.auth.iniciar();
      await t.auth.login('carla@academia.com', 'senha123');
      expect(t.auth.sessao?.ehColaborador, isTrue);
      expect((await t.store.ler())?.token, 'novo-token');

      await t.auth.sair();
      expect(t.auth.estado, EstadoAuth.deslogado);
      expect(await t.store.ler(), isNull);
      expect(t.api.token, isNull);
    });
  });

  group('Models', () {
    test('Treino.fromJson lê exercícios e nomes', () {
      final treino = Treino.fromJson({
        'id': 1,
        'nome': 'Treino A',
        'descricao': null,
        'aluno_id': 2,
        'aluno_nome': 'Ana',
        'colaborador_id': 1,
        'colaborador_nome': 'Carla',
        'criado_em': '2026-11-09T10:00:00',
        'exercicios': [
          {
            'id': 5,
            'nome': 'Supino',
            'series': 4,
            'repeticoes': '8-12',
            'descanso_seg': 90,
            'ordem': 0,
          },
        ],
      });
      expect(treino.exercicios.single.repeticoes, '8-12');
      expect(treino.exercicios.single.descansoSeg, 90);
      expect(treino.colaboradorNome, 'Carla');
    });

    test('cores de categoria seguem o Figma, com cinza como padrão', () {
      expect(BadgeCategoria.coresDe('Yoga'), BadgeCategoria.coresDe('yoga'));
      expect(
        BadgeCategoria.coresDe('natacao'),
        BadgeCategoria.coresDe('natação'),
      );
      expect(BadgeCategoria.coresDe('zumba').$1, const Color(0xFFF3F4F6));
    });
  });

  group('Telas', () {
    testWidgets('aluno logado vê as abas Treinos e Calendário', (tester) async {
      final t = _montar(_servidorFalso(), salva: _sessaoAluno);
      await t.auth.iniciar();
      await tester.pumpWidget(AcademiaApp(api: t.api, auth: t.auth));
      await tester.pumpAndSettle();

      expect(find.text('Meu Treino'), findsOneWidget);
      expect(find.text('Aluno'), findsOneWidget);
      expect(find.text('Treinos'), findsOneWidget);
      expect(find.text('Calendário'), findsOneWidget);
      expect(find.text('Cadastrar Treinos'), findsNothing);
    });

    testWidgets('login errado mostra a mensagem da API', (tester) async {
      final t = _montar(_servidorFalso());
      await t.auth.iniciar();
      await tester.pumpWidget(AcademiaApp(api: t.api, auth: t.auth));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'carla@academia.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'errada');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    });

    testWidgets('login certo abre as abas do colaborador e Sair volta', (
      tester,
    ) async {
      final t = _montar(_servidorFalso());
      await t.auth.iniciar();
      await tester.pumpWidget(AcademiaApp(api: t.api, auth: t.auth));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'carla@academia.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Cadastrar Treinos'), findsOneWidget);
      expect(find.text('Colaborador'), findsOneWidget);

      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Sair'));
      await tester.pumpAndSettle();
      expect(find.text('Entrar'), findsOneWidget);
    });
  });
}

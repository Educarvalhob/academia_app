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
const _carla = Sessao(
  token: 't',
  usuarioId: 1,
  nome: 'Carla Mendes',
  tipo: TipoUsuario.colaborador,
);

/// Amanhã às 7h, para a aula estar sempre no futuro.
final _amanha = DateTime.now()
    .add(const Duration(days: 1))
    .copyWith(hour: 7, minute: 0, second: 0, millisecond: 0, microsecond: 0);

/// API falsa com estado: guarda quem está inscrito em cada aula.
class _ApiAulas {
  _ApiAulas({this.vagas = 15, Set<int>? inscritos, this.sessao = _ana})
    : inscritos = inscritos ?? {};

  final Sessao sessao;

  final int vagas;
  final Set<int> inscritos;
  final int usuarioId = 2;

  /// Quando true, a próxima inscrição responde 409 "lotada".
  bool lotarNaHora = false;
  int listagens = 0;

  Map<String, dynamic> aula() => {
    'id': 1,
    'nome': 'Yoga Matinal',
    'descricao': null,
    'categoria': 'Yoga',
    'data_hora': _amanha.toIso8601String().split('.').first,
    'duracao_min': 60,
    'local': 'Sala 2',
    'vagas': vagas,
    'instrutor_id': 1,
    'instrutor_nome': 'Carla Mendes',
    'inscritos': inscritos.length,
    'vagas_restantes': vagas - inscritos.length,
    'inscrito': inscritos.contains(usuarioId),
  };

  MockClient get cliente => MockClient((req) async {
    final p = req.url.path;
    if (p == '/auth/me') {
      return _json({
        'id': sessao.usuarioId,
        'nome': sessao.nome,
        'email': 'teste@academia.com',
        'tipo': sessao.ehColaborador ? 'colaborador' : 'aluno',
        'criado_em': '2026-11-09T10:00:00',
      });
    }
    if (p == '/aulas/') {
      listagens++;
      return _json([aula()]);
    }
    if (p == '/aulas/1/inscricao' && req.method == 'POST') {
      if (lotarNaHora || inscritos.length >= vagas) {
        lotarNaHora = false;
        // Outro aluno pegou a última vaga.
        inscritos.addAll(List.generate(vagas, (i) => 100 + i));
        return _json({'detail': 'Essa aula está lotada.'}, 409);
      }
      inscritos.add(usuarioId);
      return _json(aula());
    }
    if (p == '/aulas/1/inscricao' && req.method == 'DELETE') {
      inscritos.remove(usuarioId);
      return _json(aula());
    }
    if (p == '/treinos/meus' || p == '/treinos/') return _json([]);
    return _json({'detail': 'Not Found'}, 404);
  });
}

Future<void> _abrirCalendario(
  WidgetTester tester,
  _ApiAulas fake, {
  Sessao salva = _ana,
}) async {
  final api = ApiClient(baseUrl: 'http://api', httpClient: fake.cliente);
  final auth = AuthController(
    api: api,
    service: AuthService(api),
    store: MemorySessionStore(salva),
  );
  await auth.iniciar();
  await tester.pumpWidget(AcademiaApp(api: api, auth: auth));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Calendário'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(Formatos.iniciar);

  group('Aula.fromJson', () {
    test('lê inscritos, vagas restantes e se o usuário está inscrito', () {
      final aula = Aula.fromJson(
        _ApiAulas(vagas: 10, inscritos: {2, 5}).aula(),
      );
      expect(aula.inscritos, 2);
      expect(aula.vagasRestantes, 8);
      expect(aula.inscrito, isTrue);
      expect(aula.lotada, isFalse);
    });

    test('API antiga, sem os campos novos: todas as vagas livres', () {
      final json = _ApiAulas(vagas: 10).aula()
        ..remove('inscritos')
        ..remove('vagas_restantes')
        ..remove('inscrito');
      final aula = Aula.fromJson(json);
      expect(
        (aula.inscritos, aula.vagasRestantes, aula.inscrito),
        (0, 10, false),
      );
    });
  });

  group('AulasController', () {
    test('inscrever e cancelar trocam a aula na lista', () async {
      final fake = _ApiAulas(vagas: 3);
      final c = AulasController(
        AulaService(ApiClient(baseUrl: 'http://api', httpClient: fake.cliente)),
      );
      await c.carregar();

      final depois = await c.inscrever(1);
      expect(depois.vagasRestantes, 2);
      expect(c.itens.single.inscrito, isTrue);
      expect(c.alterandoInscricao(1), isFalse);

      await c.cancelarInscricao(1);
      expect(c.itens.single.vagasRestantes, 3);
      expect(c.itens.single.inscrito, isFalse);
    });

    test('aula lotada no servidor: repassa o erro e recarrega', () async {
      final fake = _ApiAulas(vagas: 3)..lotarNaHora = true;
      final c = AulasController(
        AulaService(ApiClient(baseUrl: 'http://api', httpClient: fake.cliente)),
      );
      await c.carregar();

      await expectLater(
        c.inscrever(1),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(fake.listagens, 2);
      expect(c.itens.single.lotada, isTrue);
    });
  });

  group('Calendário', () {
    testWidgets('aluno se inscreve, a vaga diminui e depois cancela', (
      tester,
    ) async {
      await _abrirCalendario(tester, _ApiAulas(vagas: 15));
      expect(find.text('15 vagas disponíveis de 15'), findsOneWidget);

      await tester.tap(find.text('Inscrever-se'));
      await tester.pumpAndSettle();
      expect(find.text('14 vagas disponíveis de 15'), findsOneWidget);
      expect(find.text('✓ Inscrito'), findsOneWidget);
      expect(
        find.textContaining('Inscrição feita em "Yoga Matinal"'),
        findsOneWidget,
      );

      // Espera o aviso sumir: ele fica por cima do botão.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar inscrição'));
      await tester.pumpAndSettle();
      expect(find.text('Cancelar inscrição?'), findsOneWidget);
      expect(find.text('Voltar'), findsOneWidget);
      // O botão de confirmar do diálogo tem o mesmo texto do botão do card.
      await tester.tap(find.text('Cancelar inscrição').last);
      await tester.pumpAndSettle();
      expect(find.text('15 vagas disponíveis de 15'), findsOneWidget);
      expect(find.text('✓ Inscrito'), findsNothing);
      expect(find.text('Inscrição cancelada.'), findsOneWidget);
    });

    testWidgets('aula lotada trava o botão', (tester) async {
      await _abrirCalendario(tester, _ApiAulas(vagas: 2, inscritos: {7, 8}));
      expect(find.text('Aula lotada • 2 de 2 vagas ocupadas'), findsOneWidget);
      final botao = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Aula lotada'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(botao.onPressed, isNull);
    });

    testWidgets('última vaga pega por outro: mostra o erro e atualiza', (
      tester,
    ) async {
      await _abrirCalendario(tester, _ApiAulas(vagas: 2)..lotarNaHora = true);
      await tester.tap(find.text('Inscrever-se'));
      await tester.pumpAndSettle();
      expect(find.text('Essa aula está lotada.'), findsOneWidget);
      expect(find.text('Aula lotada • 2 de 2 vagas ocupadas'), findsOneWidget);
    });

    testWidgets('colaborador vê as vagas, mas não o botão de inscrição', (
      tester,
    ) async {
      await _abrirCalendario(
        tester,
        _ApiAulas(vagas: 15, inscritos: {3, 4, 5}, sessao: _carla),
        salva: _carla,
      );
      expect(find.text('12 vagas disponíveis de 15'), findsOneWidget);
      expect(find.text('Inscrever-se'), findsNothing);
      expect(find.text('Editar'), findsOneWidget);
    });
  });
}

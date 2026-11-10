import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/lista_controller.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/sessao.dart';
import '../services/aula_service.dart';
import '../services/treino_service.dart';
import '../services/usuario_service.dart';
import '../widgets/badges.dart';
import '../widgets/estados.dart';
import 'aluno/treinos_aluno_tab.dart';
import 'calendario_tab.dart';
import 'colaborador/treinos_colaborador_tab.dart';

/// Uma aba da área logada.
class AbaShell {
  const AbaShell({
    required this.titulo,
    required this.icone,
    required this.conteudo,
  });

  final String titulo;
  final IconData icone;
  final WidgetBuilder conteudo;
}

/// Casca da área logada: cabeçalho com nome, perfil e "Sair", e duas abas
/// que mudam conforme o perfil (como no Figma).
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  /// Abas de cada perfil.
  static List<AbaShell> abasPara(Sessao sessao) {
    final calendario = AbaShell(
      titulo: 'Calendário',
      icone: Icons.calendar_month,
      conteudo: (_) => const CalendarioTab(),
    );
    if (sessao.ehAluno) {
      return [
        AbaShell(
          titulo: 'Treinos',
          icone: Icons.fitness_center,
          conteudo: (_) => const TreinosAlunoTab(),
        ),
        calendario,
      ];
    }
    return [
      AbaShell(
        titulo: 'Cadastrar Treinos',
        icone: Icons.fitness_center,
        conteudo: (_) => const TreinosColaboradorTab(),
      ),
      calendario,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sessao = context.select<AuthController, Sessao?>((c) => c.sessao);
    if (sessao == null) return const Scaffold(body: CarregandoView());

    final abas = abasPara(sessao);
    final estreito = MediaQuery.sizeOf(context).width < 600;
    final api = context.read<ApiClient>();

    // Controllers das abas ficam acima das abas: trocar de aba não recarrega.
    // São criados só quando a aba é aberta pela primeira vez (lazy).
    return MultiProvider(
      key: ValueKey(sessao.usuarioId),
      providers: [
        ChangeNotifierProvider(
          create: (_) => TreinosAlunoController(TreinoService(api))..carregar(),
        ),
        ChangeNotifierProvider(
          create: (_) => AulasController(AulaService(api))..carregar(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              TreinosColaboradorController(TreinoService(api))..carregar(),
        ),
        ChangeNotifierProvider(
          create: (_) => AlunosController(UsuarioService(api))..carregar(),
        ),
      ],
      child: _casca(abas, sessao, estreito),
    );
  }

  Widget _casca(List<AbaShell> abas, Sessao sessao, bool estreito) {
    return DefaultTabController(
      length: abas.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Meu Treino'),
          actions: [
            _Usuario(sessao: sessao, compacto: estreito),
            const SizedBox(width: 8),
            _BotaoSair(compacto: estreito),
            const SizedBox(width: 12),
          ],
          bottom: TabBar(
            tabs: [
              for (final aba in abas)
                Tab(
                  height: 56,
                  icon: Icon(aba.icone, size: 20),
                  iconMargin: const EdgeInsets.only(bottom: 4),
                  text: aba.titulo,
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final aba in abas)
              // Limita a largura em telas grandes, como o max-w do Figma.
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Builder(builder: aba.conteudo),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Usuario extends StatelessWidget {
  const _Usuario({required this.sessao, required this.compacto});

  final Sessao sessao;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final primeiroNome = sessao.nome.split(' ').first;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compacto) ...[
          const Icon(
            Icons.person_outline,
            size: 20,
            color: AppTheme.cinzaTexto,
          ),
          const SizedBox(width: 6),
          Text(primeiroNome, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 8),
        ],
        BadgePerfil(rotulo: sessao.tipo.rotulo),
      ],
    );
  }
}

class _BotaoSair extends StatelessWidget {
  const _BotaoSair({required this.compacto});

  final bool compacto;

  Future<void> _sair(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmar == true && context.mounted) {
      await context.read<AuthController>().sair();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compacto) {
      return IconButton(
        tooltip: 'Sair',
        icon: const Icon(Icons.logout),
        onPressed: () => _sair(context),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => _sair(context),
      icon: const Icon(Icons.logout, size: 18),
      label: const Text('Sair'),
    );
  }
}

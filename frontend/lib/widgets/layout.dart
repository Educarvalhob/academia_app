import 'package:flutter/material.dart';

import '../controllers/lista_controller.dart';
import '../core/app_theme.dart';
import 'estados.dart';

/// Título e subtítulo no topo de cada aba ("Meus Treinos", etc.).
class CabecalhoSecao extends StatelessWidget {
  const CabecalhoSecao({super.key, required this.titulo, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.headlineSmall),
          if (subtitulo != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitulo!,
              style: const TextStyle(color: AppTheme.cinzaTexto),
            ),
          ],
        ],
      ),
    );
  }
}

/// Cards em uma coluna no celular e duas a partir de 600 px de largura.
class GradeResponsiva extends StatelessWidget {
  const GradeResponsiva({super.key, required this.children, this.espaco = 16});

  final List<Widget> children;
  final double espaco;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = constraints.maxWidth >= 600 ? 2 : 1;
        final linhas = <Widget>[];
        for (var i = 0; i < children.length; i += colunas) {
          if (linhas.isNotEmpty) linhas.add(SizedBox(height: espaco));
          if (colunas == 1) {
            linhas.add(children[i]);
            continue;
          }
          linhas.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: children[i]),
                SizedBox(width: espaco),
                Expanded(
                  child: i + 1 < children.length
                      ? children[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
        }
        return Column(children: linhas);
      },
    );
  }
}

/// Aba de lista com "puxar para atualizar" e os estados de carregando,
/// erro e vazio já resolvidos.
class AbaLista<T> extends StatelessWidget {
  const AbaLista({
    super.key,
    required this.controller,
    required this.cabecalho,
    required this.vazio,
    required this.conteudo,
    this.antesDaLista,
  });

  final ListaController<T> controller;
  final Widget cabecalho;
  final Widget vazio;

  /// Monta a lista quando há itens.
  final Widget Function(List<T> itens) conteudo;

  /// Algo fixo entre o cabeçalho e a lista (ex.: formulário na fase 4).
  final Widget? antesDaLista;

  @override
  Widget build(BuildContext context) {
    final Widget corpo;
    if (controller.carregandoPrimeiraVez) {
      corpo = const Padding(
        padding: EdgeInsets.only(top: 48),
        child: CarregandoView(),
      );
    } else if (controller.itens.isEmpty && controller.erro != null) {
      corpo = EstadoErro(
        mensagem: controller.erro!,
        aoTentarDeNovo: controller.carregar,
      );
    } else if (controller.itens.isEmpty) {
      corpo = vazio;
    } else {
      corpo = conteudo(controller.itens);
    }

    return RefreshIndicator(
      onRefresh: controller.carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          cabecalho,
          if (antesDaLista != null) ...[
            antesDaLista!,
            const SizedBox(height: 24),
          ],
          // Falhou ao atualizar, mas ainda há dados antigos na tela.
          if (controller.erro != null && controller.itens.isNotEmpty)
            _AvisoErro(controller.erro!),
          corpo,
        ],
      ),
    );
  }
}

class _AvisoErro extends StatelessWidget {
  const _AvisoErro(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off, color: cores.onErrorContainer, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$mensagem Mostrando os últimos dados carregados.',
              style: TextStyle(color: cores.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Linha "ícone + texto" usada nos cards.
class LinhaInfo extends StatelessWidget {
  const LinhaInfo({super.key, required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icone, size: 16, color: AppTheme.indigo600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(color: Color(0xFF374151)),
            ),
          ),
        ],
      ),
    );
  }
}

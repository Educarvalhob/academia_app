import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Indicador de carregamento centralizado.
class CarregandoView extends StatelessWidget {
  const CarregandoView({super.key, this.mensagem});

  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (mensagem != null) ...[
            const SizedBox(height: 16),
            Text(mensagem!, style: const TextStyle(color: AppTheme.cinzaTexto)),
          ],
        ],
      ),
    );
  }
}

/// Card de lista vazia, como no Figma (ícone grande + texto).
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.mensagem,
    this.detalhe,
  });

  final IconData icone;
  final String mensagem;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    return _CardCentral(
      children: [
        Icon(icone, size: 64, color: AppTheme.cinzaIcone),
        const SizedBox(height: 16),
        Text(
          mensagem,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.cinzaTexto, fontSize: 16),
        ),
        if (detalhe != null) ...[
          const SizedBox(height: 8),
          Text(
            detalhe!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.cinzaTexto),
          ),
        ],
      ],
    );
  }
}

/// Card de erro com botão para tentar de novo.
class EstadoErro extends StatelessWidget {
  const EstadoErro({super.key, required this.mensagem, this.aoTentarDeNovo});

  final String mensagem;
  final VoidCallback? aoTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    final vermelho = Theme.of(context).colorScheme.error;
    return _CardCentral(
      children: [
        Icon(Icons.error_outline, size: 64, color: vermelho),
        const SizedBox(height: 16),
        Text(
          mensagem,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
        if (aoTentarDeNovo != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: aoTentarDeNovo,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
          ),
        ],
      ],
    );
  }
}

class _CardCentral extends StatelessWidget {
  const _CardCentral({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: SizedBox(
          width: double.infinity,
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class TreinosScreen extends StatelessWidget {
  const TreinosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Treinos")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Listagem de Treinos (em breve)"),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              child: const Text("Cadastrar Treino"),
            ),
          ],
        ),
      ),
    );
  }
}

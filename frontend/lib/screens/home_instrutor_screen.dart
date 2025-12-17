import 'package:flutter/material.dart';
import '../widgets/menu_card.dart';

class HomeInstrutorScreen extends StatelessWidget {
  const HomeInstrutorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Área do Instrutor"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/login');
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            MenuCard(
              icon: Icons.people,
              title: "Gerenciar Usuários",
              onTap: () => Navigator.pushNamed(context, '/usuarios'),
            ),
            MenuCard(
              icon: Icons.fitness_center,
              title: "Atividades",
              onTap: () => Navigator.pushNamed(context, '/atividades'),
            ),
            MenuCard(
              icon: Icons.assignment,
              title: "Treinos",
              onTap: () => Navigator.pushNamed(context, '/treinos'),
            ),
          ],
        ),
      ),
    );
  }
}

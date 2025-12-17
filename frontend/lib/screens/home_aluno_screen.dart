import 'package:flutter/material.dart';
import '../widgets/menu_card.dart';

class HomeAlunoScreen extends StatelessWidget {
  const HomeAlunoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Minha Área"),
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
              icon: Icons.assignment,
              title: "Meus Treinos",
              onTap: () {},
            ),
            MenuCard(
              icon: Icons.calendar_month,
              title: "Calendário",
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}

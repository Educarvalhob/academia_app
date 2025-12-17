import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_instrutor_screen.dart';
import 'screens/usuarios_screen.dart';
import 'screens/atividades_screen.dart';
import 'screens/treinos_screen.dart';
import 'core/theme.dart';
import 'screens/home_aluno_screen.dart';
import 'screens/home_instrutor_screen.dart';

void main() {
  runApp(const AcademiaApp());
}

class AcademiaApp extends StatelessWidget {
  const AcademiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Academia App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home_aluno': (_) => const HomeAlunoScreen(),
        '/home_instrutor': (_) => const HomeInstrutorScreen(),
        '/usuarios': (context) => const UsuariosScreen(),
        '/atividades': (context) => const AtividadesScreen(),
        '/treinos': (context) => const TreinosScreen(),
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/usuarios_screen.dart';
import 'screens/atividades_screen.dart';
import 'screens/treinos_screen.dart';
import 'core/theme.dart';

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
      theme: appTheme,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/usuarios': (context) => const UsuariosScreen(),
        '/atividades': (context) => const AtividadesScreen(),
        '/treinos': (context) => const TreinosScreen(),
      },
    );
  }
}

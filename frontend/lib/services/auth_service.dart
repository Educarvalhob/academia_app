import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api.dart';

class LoginResponse {
  final String token;
  final String tipo;

  LoginResponse({required this.token, required this.tipo});
}

class AuthService {
  Future<LoginResponse?> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return LoginResponse(
        token: data['access_token'],
        tipo: data['tipo'],
      );
    }
    return null;
  }
}

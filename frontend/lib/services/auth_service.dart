import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api.dart';

class AuthService {
  Future<String?> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['access_token'];
    } else {
      return null;
    }
  }
}

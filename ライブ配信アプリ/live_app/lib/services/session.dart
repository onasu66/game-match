import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api_client.dart';

class SessionController extends ChangeNotifier {
  SessionController({ApiClient? api}) : api = api ?? ApiClient();

  final ApiClient api;
  User? user;
  bool bootstrapped = false;
  bool ageConfirmed = false;
  String? error;

  static const _prefsAge = 'live_age_confirmed';
  static const _prefsToken = 'live_auth_token';

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    ageConfirmed = prefs.getBool(_prefsAge) ?? false;
    final token = prefs.getString(_prefsToken);
    if (token != null && token.isNotEmpty) {
      api.setToken(token);
      try {
        user = await api.me();
      } catch (_) {
        await prefs.remove(_prefsToken);
        api.setToken(null);
        user = null;
      }
    }
    bootstrapped = true;
    notifyListeners();
  }

  Future<void> confirmAge(bool isOver18) async {
    if (!isOver18) {
      error = '18歳未満は利用できません';
      notifyListeners();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsAge, true);
    ageConfirmed = true;
    error = null;
    notifyListeners();
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String birthDate,
  }) async {
    error = null;
    notifyListeners();
    try {
      final result = await api.register(
        email: email,
        password: password,
        displayName: displayName,
        birthDate: birthDate,
      );
      await _persistAuth(result.token, result.user);
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    error = null;
    notifyListeners();
    try {
      final result = await api.login(email: email, password: password);
      await _persistAuth(result.token, result.user);
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsToken);
    api.setToken(null);
    user = null;
    notifyListeners();
  }

  Future<void> _persistAuth(String token, User next) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsToken, token);
    api.setToken(token);
    user = next;
    ageConfirmed = true;
    await prefs.setBool(_prefsAge, true);
    notifyListeners();
  }
}

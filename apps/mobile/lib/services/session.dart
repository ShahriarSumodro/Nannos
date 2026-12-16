import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

/// Signed-in state. Guest mode lets people play without an account.
class Session extends ChangeNotifier {
  final _secure = const FlutterSecureStorage();
  final api = Api(null);
  User? user;
  bool guest = false;
  bool onboarded = false;
  bool ready = false;

  bool get signedIn => user != null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    onboarded = prefs.getBool('onboarded') ?? false;
    guest = prefs.getBool('guest') ?? false;
    try {
      api.token = await _secure.read(key: 'token');
      final cached = prefs.getString('user');
      if (api.token != null && cached != null) user = User.fromJson(jsonDecode(cached));
    } catch (_) {}
    ready = true;
    notifyListeners();
    // Refresh in the background; drop the session if the server rejected it.
    if (api.token != null) {
      try {
        final fresh = await api.me();
        if (fresh == null) {
          await _clear();
        } else {
          user = fresh;
          await prefs.setString('user', jsonEncode(fresh.toJson()));
        }
        notifyListeners();
      } catch (_) {/* offline: keep cached user */}
    }
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    (await SharedPreferences.getInstance()).setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> _store(User u, String token) async {
    user = u;
    guest = false;
    api.token = token;
    await _secure.write(key: 'token', value: token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(u.toJson()));
    await prefs.setBool('guest', false);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final (u, t) = await api.login(email, password);
    await _store(u, t);
  }

  Future<void> register(String name, String email, String password) async {
    final (u, t) = await api.register(name, email, password);
    await _store(u, t);
  }

  Future<void> continueAsGuest() async {
    guest = true;
    (await SharedPreferences.getInstance()).setBool('guest', true);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {}
    await _clear();
    notifyListeners();
  }

  Future<void> _clear() async {
    user = null;
    guest = false;
    api.token = null;
    await _secure.delete(key: 'token');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user');
    await prefs.setBool('guest', false);
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/env.dart';
import '../models/nannos_config.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class User {
  User(this.id, this.email, this.name, this.role);
  final String id, email, name, role;
  factory User.fromJson(Map<String, dynamic> j) => User(j['id'], j['email'], j['name'], j['role']);
  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name, 'role': role};
}

class Order {
  Order(this.j);
  final Map<String, dynamic> j;
  String get id => j['id'];
  String get code => j['code'];
  String get status => j['status'];
  int get quantity => j['quantity'];
  num get total => j['total'];
  DateTime get createdAt => DateTime.fromMillisecondsSinceEpoch(j['createdAt']);
  NannosConfig get config => NannosConfig.fromJson((j['config'] as Map).cast<String, dynamic>());
  String? get tracking => j['trackingNumber'];
}

class DeviceRecord {
  DeviceRecord(this.j);
  final Map<String, dynamic> j;
  String get id => j['id'];
  String get serial => j['serial'];
  String get name => j['name'];
  String? get firmware => j['firmware'];
  NannosConfig? get config => j['config'] == null ? null : NannosConfig.fromJson((j['config'] as Map).cast<String, dynamic>());
}

/// Thin client for the Nannos API (same backend as the website). Uses Bearer tokens.
class Api {
  Api(this.token);
  String? token;
  final _c = http.Client();

  Future<Map<String, dynamic>> _req(String method, String path, [Object? body]) async {
    final uri = Uri.parse('${Env.apiBase}$path');
    final headers = {'content-type': 'application/json', if (token != null) 'authorization': 'Bearer $token'};
    http.Response r;
    try {
      final req = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      r = await http.Response.fromStream(await _c.send(req).timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw ApiException('No connection. Check your internet and try again.');
    }
    Map<String, dynamic> data = {};
    try {
      data = (jsonDecode(r.body) as Map).cast<String, dynamic>();
    } catch (_) {}
    if (r.statusCode >= 400) throw ApiException(data['error']?.toString() ?? 'Request failed (${r.statusCode})', r.statusCode);
    return data;
  }

  Future<(User, String)> login(String email, String password) async {
    final d = await _req('POST', '/api/auth/login', {'email': email, 'password': password, 'client': 'app'});
    return (User.fromJson(d['user']), d['token'] as String);
  }

  Future<(User, String)> register(String name, String email, String password) async {
    final d = await _req('POST', '/api/auth/register', {'name': name, 'email': email, 'password': password, 'client': 'app'});
    return (User.fromJson(d['user']), d['token'] as String);
  }

  Future<User?> me() async {
    final d = await _req('GET', '/api/auth/me');
    return d['user'] == null ? null : User.fromJson(d['user']);
  }

  Future<void> logout() => _req('POST', '/api/auth/logout');

  Future<List<Order>> orders() async =>
      ((await _req('GET', '/api/orders'))['orders'] as List).map((e) => Order((e as Map).cast<String, dynamic>())).toList();

  Future<(Order, List<Map<String, dynamic>>)> order(String id) async {
    final d = await _req('GET', '/api/orders/$id');
    return (Order((d['order'] as Map).cast<String, dynamic>()), (d['events'] as List).map((e) => (e as Map).cast<String, dynamic>()).toList());
  }

  Future<List<DeviceRecord>> devices() async =>
      ((await _req('GET', '/api/devices'))['devices'] as List).map((e) => DeviceRecord((e as Map).cast<String, dynamic>())).toList();

  Future<DeviceRecord> registerDevice({required String serial, required String name, String? firmware, NannosConfig? config}) async {
    final d = await _req('POST', '/api/devices', {'serial': serial, 'name': name, 'firmware': firmware, if (config != null) 'config': config.toJson()});
    return DeviceRecord((d['device'] as Map).cast<String, dynamic>());
  }

  Future<void> removeDevice(String id) => _req('DELETE', '/api/devices/$id');
}

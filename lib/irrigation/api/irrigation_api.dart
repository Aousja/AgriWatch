import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, {this.code});
  final String message;
  final String? code;
  @override
  String toString() => message;
}

/// Talks to the irrigation agent backend. Login works the same way as the
/// Farmer Advisory chat-bot: Firebase email/password here, or pass
/// [idTokenProvider] when this screen is embedded in the main AgriWatch app.
class IrrigationApi {
  IrrigationApi({
    http.Client? client,
    this.idTokenProvider,
    this.baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000',
    ),
    this.firebaseKey = const String.fromEnvironment('FIREBASE_API_KEY'),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Future<String> Function(bool forceRefresh)? idTokenProvider;
  final String baseUrl;
  final String firebaseKey;
  String? _idToken;
  String? _refreshToken;
  DateTime _expires = DateTime(1970);

  bool get signedIn => idTokenProvider != null || _refreshToken != null;
  bool get configured => idTokenProvider != null || firebaseKey.isNotEmpty;

  Future<void> signIn(String email, String password) async {
    if (!configured) {
      throw const ApiFailure(
        'Firebase login is not configured for this build. See README.',
      );
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.https(
              'identitytoolkit.googleapis.com',
              '/v1/accounts:signInWithPassword',
              {'key': firebaseKey},
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const ApiFailure(
        'Could not reach Firebase. Check your connection.',
      );
    }
    if (response.statusCode != 200) {
      throw const ApiFailure(
        'Could not sign in. Check your email and password.',
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    _store(data['idToken'], data['refreshToken'], data['expiresIn']);
  }

  void _store(dynamic id, dynamic refresh, dynamic expiresIn) {
    _idToken = id as String;
    _refreshToken = refresh as String;
    _expires = DateTime.now().add(
      Duration(seconds: int.parse(expiresIn.toString()) - 60),
    );
  }

  void signOut() {
    _idToken = null;
    _refreshToken = null;
    _expires = DateTime(1970);
  }

  Future<String> _token({bool force = false}) async {
    if (idTokenProvider != null) {
      final token = await idTokenProvider!(force);
      if (token.isEmpty) throw const ApiFailure('Please sign in.');
      return token;
    }
    if (!signedIn) throw const ApiFailure('Please sign in.');
    if (!force && DateTime.now().isBefore(_expires)) return _idToken!;
    final response = await _client
        .post(
          Uri.https('securetoken.googleapis.com', '/v1/token', {
            'key': firebaseKey,
          }),
          body: {
            'grant_type': 'refresh_token',
            'refresh_token': _refreshToken!,
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      signOut();
      throw const ApiFailure('Your session expired. Please sign in again.');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    _store(data['id_token'], data['refresh_token'], data['expires_in']);
    return _idToken!;
  }

  Uri _uri(String path) => Uri.parse(
    '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/api/irrigation$path',
  );

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      for (var attempt = 0; attempt < 2; attempt++) {
        final headers = {
          'Authorization': 'Bearer ${await _token(force: attempt > 0)}',
          'Content-Type': 'application/json',
        };
        final request = http.Request(method, _uri(path))
          ..headers.addAll(headers);
        if (body != null) request.body = jsonEncode(body);
        final response = await http.Response.fromStream(
          await _client.send(request),
        ).timeout(timeout);
        if (response.statusCode == 401 && attempt == 0) continue;
        if (response.statusCode == 401) signOut();
        if (response.statusCode == 204) return null;
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (response.statusCode >= 400) {
          final error = (data is Map) ? data['error'] as Map? : null;
          throw ApiFailure(
            error?['message'] as String? ?? 'The request failed.',
            code: error?['code'] as String?,
          );
        }
        return data;
      }
      throw const ApiFailure('Please sign in again.');
    } on ApiFailure {
      rethrow;
    } catch (_) {
      throw const ApiFailure(
        'Could not reach the irrigation service. Check your connection.',
      );
    }
  }

  Future<List<Farm>> farms() async {
    final data = await _send('GET', '/farms') as List;
    return data.map((f) => Farm.fromJson(f as Map<String, dynamic>)).toList();
  }

  Future<Farm> saveFarm(Map<String, dynamic> profile, {String? id}) async {
    final data = id == null
        ? await _send('POST', '/farms', body: profile)
        : await _send('PUT', '/farms/$id', body: profile);
    return Farm.fromJson(data as Map<String, dynamic>);
  }

  Future<void> logIrrigation(
    String farmId,
    DateTime day, {
    double? amountMm,
    String source = 'unknown',
  }) async {
    await _send(
      'POST',
      '/farms/$farmId/events',
      body: {'date': isoDate(day), 'amount_mm': ?amountMm, 'source': source},
    );
  }

  Future<PlanResult> plan(String farmId) async {
    final data = await _send('GET', '/farms/$farmId/plan');
    return PlanResult.fromJson(data as Map<String, dynamic>);
  }

  Future<AgentResult> askAgent(
    String farmId,
    String message,
    String language,
  ) async {
    final data = await _send(
      'POST',
      '/farms/$farmId/agent',
      body: {'message': message, 'language': language},
      timeout: const Duration(seconds: 120),
    );
    return AgentResult.fromJson(data as Map<String, dynamic>);
  }

  void dispose() => _client.close();
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

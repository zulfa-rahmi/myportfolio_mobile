import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/project.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;

  /// Raw response body returned by the server.
  final String message;

  /// Short text that is safe to show in a SnackBar.
  ///
  /// Understands the DRF error shapes (`{"detail": ...}` and
  /// `{"field": ["error"]}`) and falls back to the status code otherwise.
  String get displayMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'] ?? decoded['message'];
        if (detail is String) return detail;

        final lines = <String>[];
        decoded.forEach((field, errors) {
          final text = errors is List ? errors.join(' ') : errors.toString();
          lines.add('$field: $text');
        });
        if (lines.isNotEmpty) return lines.join('\n');
      }
    } on FormatException {
      // Body is not JSON (for example an HTML error page).
    }
    return 'Request failed with status $statusCode.';
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the MyPortfolio Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _authHeaders(String token, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json; charset=UTF-8',
    'Authorization': 'Token $token',
  };

  // ---------------------------------------------------------------------------
  // Projects
  // ---------------------------------------------------------------------------

  // GET: mengambil semua proyek (publik)
  Future<List<Project>> getProjects() async {
    final response = await _client.get(
      _uri('/api/v1/projects/'),
      headers: const {'Accept': 'application/json'},
    );

    _ensureSuccess(response);

    final decoded = _decode(response) as List<dynamic>;

    return decoded
        .map((item) => Project.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // POST: membuat proyek baru (butuh token)
  Future<Project> createProject(
    Project project, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/projects/'),
      headers: _authHeaders(token, json: true),
      body: jsonEncode(project.toJson()),
    );

    _ensureSuccess(response);

    return Project.fromJson(_decode(response) as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Experiences
  // ---------------------------------------------------------------------------

  // GET: mengambil semua pengalaman (publik)
  Future<List<Experience>> getExperiences() async {
    final response = await _client.get(
      _uri('/api/v1/experiences/'),
      headers: const {'Accept': 'application/json'},
    );

    _ensureSuccess(response);

    final decoded = _decode(response) as List<dynamic>;

    return decoded
        .map((item) => _experienceFromJson(item as Map<String, dynamic>))
        .toList();
  }

  // POST: membuat pengalaman baru (butuh token)
  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/experiences/'),
      headers: _authHeaders(token, json: true),
      body: jsonEncode(experience.toJson()),
    );

    _ensureSuccess(response);

    return _experienceFromJson(_decode(response) as Map<String, dynamic>);
  }

  // DELETE: menghapus pengalaman (butuh token)
  Future<void> deleteExperience(String id, {required String token}) async {
    final response = await _client.delete(
      _uri('/api/v1/experiences/$id/'),
      headers: _authHeaders(token),
    );

    _ensureSuccess(response);
  }

  /// `ExperienceSerializer.to_representation` wraps each entry as
  /// `{"pk": "...", "fields": {...}}` (the format used by the web frontend).
  /// A flat object is accepted too, so the backend can be flattened later.
  Experience _experienceFromJson(Map<String, dynamic> json) {
    final fields = json['fields'];
    if (fields is Map<String, dynamic>) {
      return Experience.fromJson({...fields, 'id': json['pk']});
    }
    return Experience.fromJson(json);
  }

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  // POST: mendapatkan token login
  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );

    _ensureSuccess(response);

    final decoded = _decode(response) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  // POST: logout dan menghapus token di backend
  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _authHeaders(token),
    );

    _ensureSuccess(response);
  }

  /// Decodes the body as UTF-8 regardless of the charset the server declares.
  Object? _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw ApiException(
      response.statusCode,
      utf8.decode(response.bodyBytes, allowMalformed: true),
    );
  }

  void dispose() {
    _client.close();
  }
}

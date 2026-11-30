import 'package:flutter/foundation.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken}) : _token = initialToken;

  final ApiClient _apiClient;
  String? _token;

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    _token = await _apiClient.obtainToken(username, password);
    notifyListeners();
  }

  /// Drops the local session without calling the server.
  ///
  /// Used when the server answers 401: the token is already invalid, so a
  /// logout request would fail with 401 as well.
  void clearSession() {
    if (_token == null) return;

    _token = null;
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;

    try {
      await _apiClient.logout(token: current);
    } on ApiException catch (e) {
      // A 401 means the token is already revoked, which is what we wanted.
      if (e.statusCode != 401) rethrow;
    } finally {
      _token = null;
      notifyListeners();
    }
  }
}

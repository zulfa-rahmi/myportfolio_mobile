import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

/// Ensures the user is authenticated before accessing protected actions.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) {
    return true;
  }

  final loggedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => const LoginScreen()),
  );

  return loggedIn ?? false;
}

/// Handles a 401 response: clears the stored session, tells the user and
/// sends them to the login screen again.
///
/// Callers must check `mounted` before calling this.
Future<void> handleUnauthorized(BuildContext context) async {
  context.read<AuthState>().clearSession();

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Session expired. Please login again.')),
  );

  await ensureLoggedIn(context);
}

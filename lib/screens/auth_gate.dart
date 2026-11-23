import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/repository.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Redireciona entre login e busca conforme a sessão do Supabase.
class AuthGate extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const AuthGate({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final repo = Repository();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final session = snapshot.data!.session;
        if (session != null) {
          return FutureBuilder<bool>(
            future: repo.ehAdmin(),
            builder: (context, admin) => HomeScreen(
              themeMode: themeMode,
              onThemeChanged: onThemeChanged,
              ehAdmin: admin.data ?? false,
            ),
          );
        }
        return const LoginScreen();
      },
    );
  }
}

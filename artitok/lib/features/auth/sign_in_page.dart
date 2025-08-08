import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  bool _loading = false;

  Future<void> _signInWithGoogle() async {
    final scheme = dotenv.env['OAUTH_REDIRECT_SCHEME'] ?? 'com.example.artitok';
    final host = dotenv.env['OAUTH_REDIRECT_HOST'] ?? 'login-callback';
    final redirectTo = '$scheme://$host';

    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        authScreenLaunchMode: LaunchMode.externalApplication,
        redirectTo: redirectTo,
        queryParams: {
          'access_type': 'offline',
          'prompt': 'consent',
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign-in error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('ArtiTok', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Zaloguj się, aby kontynuować'),
            const SizedBox(height: 32),
            SizedBox(
              width: 260,
              child: FilledButton.icon(
                onPressed: _loading ? null : _signInWithGoogle,
                icon: const Icon(Icons.login),
                label: Text(_loading ? 'Logowanie...' : 'Kontynuuj z Google'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
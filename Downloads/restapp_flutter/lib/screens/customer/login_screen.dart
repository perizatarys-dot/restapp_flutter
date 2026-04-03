import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  final void Function(
    BuildContext context,
    String restaurantId,
    String email,
    String password,
  ) onAdminLogin;

  const LoginScreen({
    super.key,
    required this.onAdminLogin,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _restaurantIdController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _showAdminFields = false;

  Future<void> _loginWithEmailPassword() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Please enter email and password');
      return;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _showSnackBar('Login successful');
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (error) {
      _showSnackBar(error.message ?? 'Login failed');
    } catch (_) {
      _showSnackBar('Login failed');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _restaurantIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFF7D5331), Color(0xFFB07A4D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back',
                    style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Sign in to continue your bookings or manage your restaurant.',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (_showAdminFields) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _restaurantIdController,
                decoration: const InputDecoration(
                  labelText: 'Restaurant ID',
                  hintText: 'Enter your restaurant ID',
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loginWithEmailPassword,
              child: const Text('Login as Customer'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                if (!_showAdminFields) {
                  setState(() => _showAdminFields = true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter restaurant ID to continue as admin')),
                  );
                  return;
                }
                widget.onAdminLogin(
                  context,
                  _restaurantIdController.text,
                  _emailController.text,
                  _passwordController.text,
                );
              },
              child: const Text('Login as Restaurant Admin'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/signup'),
              child: const Text('Don\'t have account? Sign Up'),
            ),
          ],
        ),
      ),
    );
  }
}

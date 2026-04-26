import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _role = 'individual';
  bool _loading = false;
  String? _error;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
    });
    try {
      final password = _passwordController.text;
      if (!_isStrongPassword(password)) {
        throw Exception(
          'Password must be at least 10 chars and include upper, lower, number, and symbol.',
        );
      }
      final client = ref.read(supabaseClientProvider);
      await client.auth.signUp(
        email: _emailController.text.trim(),
        password: password,
        data: {'role': _role},
      );
      setState(() {
        _message = 'Signup successful. Verify your email, then login.';
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email')),
            TextField(controller: _passwordController, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _role,
              items: const [
                DropdownMenuItem(value: 'individual', child: Text('Individual')),
                DropdownMenuItem(value: 'sme_business', child: Text('Business Owner')),
                DropdownMenuItem(value: 'tax_agent', child: Text('Tax Agent')),
              ],
              decoration: const InputDecoration(labelText: 'Role'),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _role = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _signup,
                child: Text(_loading ? 'Creating account...' : 'Agree & Sign Up'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(_message!, style: const TextStyle(color: Colors.green)),
            ],
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Password policy: 10+ chars with uppercase, lowercase, number, and symbol.',
              ),
            ),
            const SizedBox(height: 8),
            const Text('By signing up, you agree to our Terms and Privacy Policy.'),
            TextButton(
              onPressed: () => context.go('/auth/login'),
              child: const Text('Already have an account? Login'),
            ),
          ],
        ),
      ),
    );
  }

  bool _isStrongPassword(String value) {
    if (value.length < 10) return false;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasDigit = RegExp(r'\d').hasMatch(value);
    final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(value);
    return hasUpper && hasLower && hasDigit && hasSymbol;
  }
}

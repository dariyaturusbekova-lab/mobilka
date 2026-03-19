import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/app_mode.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLogin = true;
  bool _loading = false;

  bool _validateInputs() {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty) {
      _showSnack('Enter your email address.');
      return false;
    }
    if (!email.contains('@')) {
      _showSnack('Please enter a valid email.');
      return false;
    }
    if (password.length < 6) {
      _showSnack('Password must be at least 6 characters.');
      return false;
    }
    return true;
  }

  void _showSnack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFB94E4E) : AppTheme.primary,
      ),
    );
  }

  String _mapAuthError(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-not-found':
        return 'No account found for this email.';
      case 'wrong-password':
        return 'Incorrect password. Try again.';
      case 'email-already-in-use':
        return 'This email is already in use.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return exception.message ?? 'Authentication failed. Please try again.';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth(Future<String?> Function() action) async {
    setState(() => _loading = true);
    try {
      final uid = await action();
      if (!mounted) return;
      if (uid == null) {
        _showSnack('Authentication cancelled.');
        return;
      }

      final user = await FirestoreService.instance.getUser(uid);
      if (!mounted) return;
      if (user == null || !user.isProfileComplete) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showSnack(_mapAuthError(e));
    } catch (_) {
      if (!mounted) return;
      _showSnack('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                _isLogin ? 'Welcome back' : 'Create your account',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin
                    ? 'Sign in to continue your grant journey.'
                    : 'Join GrantMatch AI and unlock personalized grants.',
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 24),
              if (AppMode.isDemo)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'Demo mode: Firebase not configured. All features use local data.',
                    style: TextStyle(fontSize: 12, color: AppTheme.primary),
                  ),
                ),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 24),
              CustomButton(
                label: _isLogin ? 'Sign In' : 'Register',
                loading: _loading,
                onPressed: () {
                  if (!_validateInputs()) return;
                  final email = _emailController.text.trim();
                  final password = _passwordController.text.trim();
                  if (_isLogin) {
                    _handleAuth(() => AuthService.instance
                        .signInWithEmail(email, password));
                  } else {
                    _handleAuth(() => AuthService.instance
                        .registerWithEmail(email, password));
                  }
                },
              ),
              const SizedBox(height: 16),
              CustomButton(
                label: 'Continue with Google',
                outlined: true,
                loading: false,
                onPressed: () {
                  _handleAuth(() => AuthService.instance.signInWithGoogle());
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isLogin ? 'No account?' : 'Already registered?',
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() => _isLogin = !_isLogin),
                    child: Text(_isLogin ? 'Register' : 'Sign In'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

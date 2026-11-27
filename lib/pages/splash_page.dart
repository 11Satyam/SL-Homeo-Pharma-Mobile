import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import 'field_shell.dart';
import 'login_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  static const Duration displayDuration = Duration(seconds: 3);
  static const Duration sessionCheckTimeout = Duration(seconds: 10);

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _navigateWhenReady();
  }

  Future<void> _navigateWhenReady() async {
    final auth = context.read<AuthProvider>();
    final results = await Future.wait([
      Future<void>.delayed(SplashPage.displayDuration).then((_) => true),
      _checkSession(auth),
    ]);
    if (!mounted) return;

    final isLoggedIn = results[1];
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => isLoggedIn ? const FieldShell() : const LoginPage(),
      ),
    );
  }

  Future<bool> _checkSession(AuthProvider auth) async {
    try {
      return await auth.restoreSession().timeout(
        SplashPage.sessionCheckTimeout,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: AppColors.gradient),
      child: SafeArea(
        child: Center(
          // Scrolls instead of overflowing on short screens / large fonts.
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Image.asset(
                    'asset/images/slpharma-logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'SL HOMOEO PHARMA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Better Health, Brighter Tomorrow',
                  style: TextStyle(color: Color(0xFFE4F5E7), fontSize: 13),
                ),
                const SizedBox(height: 80),
                const SizedBox(
                  width: 100,
                  child: LinearProgressIndicator(
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Welcome to SL Homeo Pharma',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

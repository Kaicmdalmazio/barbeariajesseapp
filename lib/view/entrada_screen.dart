import 'package:flutter/material.dart';

import '../service/auth_service.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Consulta o papel no servidor a cada entrada na área autenticada.
class EntradaScreen extends StatefulWidget {
  const EntradaScreen({super.key});

  @override
  State<EntradaScreen> createState() => _EntradaScreenState();
}

class _EntradaScreenState extends State<EntradaScreen> {
  late Future<PapelUsuario> _papel = AuthService.papel();

  void _tentarNovamente() {
    setState(() => _papel = AuthService.papel());
  }

  Future<void> _sair() async {
    try {
      await AuthService.sair();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível sair da conta.')),
        );
      }
      return;
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.configurado) return const HomeScreen();
    if (!AuthService.autenticado) {
      return const LoginScreen();
    }
    return FutureBuilder<PapelUsuario>(
      future: _papel,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (estado.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível verificar o acesso da conta. Confira a conexão e tente novamente.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _tentarNovamente,
                      child: const Text('Tentar novamente'),
                    ),
                    TextButton(
                      onPressed: _sair,
                      child: const Text('Sair da conta'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return estado.data == PapelUsuario.administrador
            ? const AdminScreen()
            : const HomeScreen();
      },
    );
  }
}

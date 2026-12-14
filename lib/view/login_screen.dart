import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../service/auth_service.dart';
import 'cadastro_screen.dart';
import 'entrada_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Chave utilizada para validar o formulário.
  final _formKey = GlobalKey<FormState>();

  // Controladores dos campos.
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();

  bool _mostrarSenha = false;
  bool _entrando = false;
  bool _recuperandoSenha = false;

  // Método executado ao pressionar Entrar.
  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;
    if (AuthService.configurado) {
      setState(() => _entrando = true);
      try {
        await AuthService.entrar(
          _emailController.text.trim(),
          _senhaController.text,
        );
      } on FirebaseAuthException catch (erro) {
        if (mounted) {
          final mensagem = switch (erro.code) {
            'invalid-email' ||
            'invalid-credential' ||
            'user-not-found' ||
            'wrong-password' => 'E-mail ou senha inválidos.',
            'network-request-failed' => 'Sem conexão. Tente novamente.',
            'too-many-requests' =>
              'Muitas tentativas. Aguarde e tente novamente.',
            _ => 'Não foi possível entrar agora.',
          };
          setState(() => _entrando = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(mensagem)));
        }
        return;
      } catch (_) {
        if (mounted) {
          setState(() => _entrando = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível entrar agora.')),
          );
        }
        return;
      }
      if (mounted) setState(() => _entrando = false);
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const EntradaScreen()),
    );
  }

  Future<void> _recuperarSenha() async {
    if (_recuperandoSenha || _entrando) return;
    if (!AuthService.configurado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Recuperação disponível no aplicativo Android com Firebase.',
          ),
        ),
      );
      return;
    }
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe um e-mail válido para recuperar a senha.'),
        ),
      );
      return;
    }
    setState(() => _recuperandoSenha = true);
    try {
      await AuthService.recuperarSenha(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Se o e-mail estiver cadastrado, você receberá as instruções.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível solicitar a recuperação agora.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _recuperandoSenha = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Form(
              key: _formKey,

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/images/logo_jesse_barbearia.png',
                    height: 210,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'JESSÉ BARBEARIA',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Seu estilo começa aqui.',
                    textAlign: TextAlign.center,
                  ),
                  if (!AuthService.configurado) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Modo demonstração: o acesso ainda não valida uma conta.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],

                  const SizedBox(height: 40),

                  // CAMPO E-MAIL
                  const Text('E-mail'),
                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,

                    decoration: InputDecoration(
                      hintText: 'Digite seu e-mail',
                      prefixIcon: const Icon(Icons.email_outlined),
                      filled: true,
                      fillColor: const Color(0xFF292929),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    validator: (valor) {
                      if (valor == null || valor.trim().isEmpty) {
                        return 'Informe seu e-mail';
                      }

                      final emailValido = RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(valor.trim());

                      if (!emailValido) {
                        return 'Digite um e-mail válido';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // CAMPO SENHA
                  const Text('Senha'),
                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _senhaController,
                    obscureText: !_mostrarSenha,

                    decoration: InputDecoration(
                      hintText: 'Digite sua senha',
                      prefixIcon: const Icon(Icons.lock_outline),
                      filled: true,
                      fillColor: const Color(0xFF292929),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),

                      suffixIcon: IconButton(
                        icon: Icon(
                          _mostrarSenha
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _mostrarSenha = !_mostrarSenha;
                          });
                        },
                      ),
                    ),

                    validator: (valor) {
                      if (valor == null || valor.isEmpty) {
                        return 'Informe sua senha';
                      }

                      if (valor.length < 8) {
                        return 'A senha deve ter no mínimo 8 caracteres';
                      }

                      return null;
                    },
                  ),

                  // ESQUECEU A SENHA
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _recuperandoSenha ? null : _recuperarSenha,
                      child: Text(
                        _recuperandoSenha ? 'Enviando...' : 'Esqueceu a senha?',
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // BOTÃO ENTRAR
                  ElevatedButton(
                    onPressed: _entrando || _recuperandoSenha ? null : _entrar,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD9AB62),
                      foregroundColor: const Color(0xFF171717),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),

                    child: const Text('ENTRAR'),
                  ),

                  const SizedBox(height: 20),

                  // BOTÃO CADASTRAR
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Não tem uma conta?'),

                      TextButton(
                        onPressed: () async {
                          final confirmar = await Navigator.push<bool>(
                            this.context,
                            MaterialPageRoute(
                              builder: (context) => const CadastroScreen(),
                            ),
                          );
                          if (mounted && confirmar == true) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Confira seu e-mail para confirmar o cadastro.',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Cadastre-se'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

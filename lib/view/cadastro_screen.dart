import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../core/celular.dart';
import '../service/auth_service.dart';
import 'entrada_screen.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nomeController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  bool _mostrarSenha = false;
  bool _mostrarConfirmacao = false;
  bool _cadastrando = false;

  static const _dourado = Color(0xFFD9AB62);

  // Configuração visual reutilizada nos campos.
  InputDecoration _decoracao(
    String dica,
    IconData icone, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: dica,
      prefixIcon: Icon(icone),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFF292929),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  // Valida os dados antes de criar a conta no Firebase.
  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) return;
    if (!AuthService.configurado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cadastro disponível no aplicativo Android com Firebase.',
          ),
        ),
      );
      return;
    }
    setState(() => _cadastrando = true);
    try {
      final resultado = await AuthService.cadastrar(
        nome: _nomeController.text.trim(),
        telefone: Celular.somenteDigitos(_telefoneController.text),
        email: _emailController.text.trim(),
        senha: _senhaController.text,
      );
      if (!mounted) return;
      final mensagens = ScaffoldMessenger.of(context);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const EntradaScreen()),
        (_) => false,
      );
      if (resultado == ResultadoCadastro.perfilPendente) {
        mensagens.showSnackBar(
          const SnackBar(
            content: Text(
              'Conta criada. Abra Meu Perfil para concluir seus dados.',
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (erro) {
      if (mounted) {
        final mensagem = switch (erro.code) {
          'email-already-in-use' => 'Este e-mail já possui uma conta.',
          'invalid-email' => 'Informe um e-mail válido.',
          'weak-password' => 'Escolha uma senha mais forte.',
          'network-request-failed' => 'Sem conexão. Tente novamente.',
          _ => 'Não foi possível criar a conta agora.',
        };
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagem)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível criar a conta agora.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cadastrando = false);
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar conta'),
        backgroundColor: const Color(0xFF171717),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.person_add_alt_1, size: 70, color: _dourado),

                const SizedBox(height: 16),

                const Text(
                  'Cadastre-se para agendar seu corte',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 32),

                // NOME
                const Text('Nome completo'),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _nomeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoracao(
                    'Digite seu nome',
                    Icons.person_outline,
                  ),
                  validator: (valor) {
                    if (valor == null || valor.trim().length < 3) {
                      return 'Informe seu nome completo';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // TELEFONE
                const Text('Celular com DDD'),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _telefoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                  decoration: _decoracao(
                    '27999999999 (11 dígitos)',
                    Icons.phone_outlined,
                  ),
                  validator: Celular.validar,
                ),

                const SizedBox(height: 20),

                // E-MAIL
                const Text('E-mail'),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoracao(
                    'exemplo@email.com',
                    Icons.email_outlined,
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

                // SENHA
                const Text('Senha'),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _senhaController,
                  obscureText: !_mostrarSenha,
                  decoration: _decoracao(
                    'Mínimo de 8 caracteres',
                    Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _mostrarSenha ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _mostrarSenha = !_mostrarSenha;
                        });
                      },
                    ),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.length < 8) {
                      return 'A senha deve ter no mínimo 8 caracteres';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // CONFIRMAR SENHA
                const Text('Confirmar senha'),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _confirmarSenhaController,
                  obscureText: !_mostrarConfirmacao,
                  decoration: _decoracao(
                    'Digite novamente sua senha',
                    Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _mostrarConfirmacao
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _mostrarConfirmacao = !_mostrarConfirmacao;
                        });
                      },
                    ),
                  ),
                  validator: (valor) {
                    if (valor != _senhaController.text) {
                      return 'As senhas não coincidem';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 32),

                // BOTÃO CADASTRAR
                ElevatedButton(
                  onPressed: _cadastrando ? null : _cadastrar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _dourado,
                    foregroundColor: const Color(0xFF171717),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('CRIAR CONTA'),
                ),

                const SizedBox(height: 12),

                // VOLTAR AO LOGIN
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Já tenho conta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

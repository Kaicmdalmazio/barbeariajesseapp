import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../service/auth_service.dart';
import 'editar_perfil_screen.dart';
import 'login_screen.dart';
import 'meus_agendamentos_screen.dart';
import 'servicos_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  // Valores exibidos apenas nas plataformas ainda não conectadas ao Firebase.
  String _nome = 'Perfil de demonstração';
  String _email = 'Não informado';
  String _telefone = 'Não informado';
  bool _carregandoPerfil = false;
  bool _erroPerfil = false;
  bool _enviandoSenha = false;

  @override
  void initState() {
    super.initState();
    if (AuthService.configurado) {
      _nome = AuthService.usuario?.displayName ?? '';
      _email = AuthService.usuario?.email ?? '';
      _telefone = '';
      _carregandoPerfil = true;
      _carregarPerfil();
    }
  }

  Future<void> _carregarPerfil() async {
    if (mounted && (!_carregandoPerfil || _erroPerfil)) {
      setState(() {
        _carregandoPerfil = true;
        _erroPerfil = false;
      });
    }
    try {
      final perfil = await AuthService.perfil();
      if (!mounted || perfil == null) return;
      setState(() {
        _nome = perfil['nome'] as String? ?? '';
        _telefone = perfil['telefone'] as String? ?? '';
      });
    } catch (_) {
      if (mounted) setState(() => _erroPerfil = true);
    } finally {
      if (mounted) setState(() => _carregandoPerfil = false);
    }
  }

  Future<void> _alterarSenha() async {
    if (_enviandoSenha) return;
    if (!AuthService.configurado) {
      _avisar(context, 'Alteração de senha disponível no aplicativo Android.');
      return;
    }
    final email = AuthService.usuario?.email;
    if (email == null || email.isEmpty) {
      _avisar(context, 'Não foi possível identificar o e-mail da conta.');
      return;
    }
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alterar senha'),
        content: Text('Enviar um link de redefinição para $email?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('ENVIAR'),
          ),
        ],
      ),
    );
    if (!mounted || confirmou != true) return;
    setState(() => _enviandoSenha = true);
    try {
      await AuthService.recuperarSenha(email);
      if (mounted) {
        _avisar(context, 'Confira seu e-mail para redefinir a senha.');
      }
    } on FirebaseAuthException catch (erro) {
      if (mounted) {
        _avisar(
          context,
          erro.code == 'network-request-failed'
              ? 'Sem conexão. Tente novamente.'
              : 'Não foi possível enviar o e-mail agora.',
        );
      }
    } catch (_) {
      if (mounted) _avisar(context, 'Não foi possível enviar o e-mail agora.');
    } finally {
      if (mounted) setState(() => _enviandoSenha = false);
    }
  }

  // Abre a edição e aguarda os dados atualizados.
  // O mesmo histórico pode ser aberto pela Home ou pelo Perfil.
  void _abrirMeusAgendamentos() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MeusAgendamentosScreen()),
    );
  }

  Future<void> _abrirEdicao() async {
    final resultado = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (context) => EditarPerfilScreen(
          nome: _nome,
          email: _email,
          telefone: _telefone,
          emailEditavel: !AuthService.configurado,
        ),
      ),
    );

    // Verifica se a tela continua ativa e se houve salvamento.
    if (!mounted || resultado == null) {
      return;
    }

    if (AuthService.configurado) {
      try {
        await AuthService.atualizarPerfil(
          nome: resultado['nome'] ?? _nome,
          telefone: resultado['telefone'] ?? _telefone,
        );
      } catch (_) {
        if (mounted) _avisar(context, 'Não foi possível salvar o perfil.');
        return;
      }
    }

    // Atualiza os dados exibidos no Perfil.
    setState(() {
      _nome = resultado['nome'] ?? _nome;
      _email = resultado['email'] ?? _email;
      _telefone = resultado['telefone'] ?? _telefone;
    });
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Widget _informacao(IconData icone, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icone, color: _dourado),
          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(valor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcao(IconData icone, String titulo, VoidCallback aoClicar) {
    return Card(
      color: _cartao,
      child: ListTile(
        leading: Icon(icone, color: _dourado),
        title: Text(titulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: aoClicar,
      ),
    );
  }

  Future<void> _confirmarSaida() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sair da conta'),
          content: const Text('Deseja realmente voltar para o Login?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Sair'),
            ),
          ],
        );
      },
    );

    if (confirmou == true && mounted) {
      try {
        await AuthService.sair();
      } catch (_) {
        if (mounted) _avisar(context, 'Não foi possível sair da conta.');
        return;
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,

      appBar: AppBar(title: const Text('Meu Perfil'), backgroundColor: _fundo),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_carregandoPerfil) ...[
                const LinearProgressIndicator(color: _dourado),
                const SizedBox(height: 16),
              ],
              if (_erroPerfil) ...[
                Card(
                  color: _cartao,
                  child: ListTile(
                    title: const Text('Não foi possível carregar seu perfil.'),
                    subtitle: const Text(
                      'Confira a conexão e tente novamente.',
                    ),
                    trailing: TextButton(
                      onPressed: _carregarPerfil,
                      child: const Text('TENTAR'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              const CircleAvatar(
                radius: 45,
                backgroundColor: Color(0xFF362C20),
                child: Icon(Icons.person, size: 55, color: _dourado),
              ),

              const SizedBox(height: 16),

              // Nome agora é dinâmico.
              Text(
                _nome,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                'Cliente da Jessé Barbearia',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 30),

              Card(
                color: _cartao,
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INFORMAÇÕES PESSOAIS',
                        style: TextStyle(
                          color: _dourado,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      _informacao(Icons.person_outline, 'Nome', _nome),

                      const Divider(),

                      _informacao(Icons.email_outlined, 'E-mail', _email),

                      const Divider(),

                      _informacao(Icons.phone_outlined, 'Telefone', _telefone),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // EDITAR PERFIL
              ElevatedButton.icon(
                onPressed: _carregandoPerfil ? null : _abrirEdicao,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('EDITAR PERFIL'),

                style: ElevatedButton.styleFrom(
                  backgroundColor: _dourado,
                  foregroundColor: _fundo,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'MINHA CONTA',
                style: TextStyle(color: _dourado, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              _opcao(
                Icons.calendar_month_outlined,
                'Meus Agendamentos',
                _abrirMeusAgendamentos,
              ),

              _opcao(
                Icons.lock_outline,
                _enviandoSenha ? 'Enviando e-mail...' : 'Alterar Senha',
                _alterarSenha,
              ),

              const SizedBox(height: 25),

              OutlinedButton.icon(
                onPressed: _confirmarSaida,
                icon: const Icon(Icons.logout),
                label: const Text('SAIR DA CONTA'),

                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: 3,
        backgroundColor: const Color(0xFF222222),
        indicatorColor: _dourado,

        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.pop(context);
          } else if (index == 2) {
            _abrirMeusAgendamentos();
          } else if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ServicosScreen()),
            );
          }
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.content_cut),
            label: 'Serviços',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Reservas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

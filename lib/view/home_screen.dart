import 'package:flutter/material.dart';
import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../model/barbeiro_model.dart';
import '../service/auth_service.dart';
import '../service/catalogo_service.dart';
import '../service/whatsapp_service.dart';

import 'servicos_screen.dart';
import 'perfil_screen.dart';
import 'localizacao_screen.dart';
import 'barbeiros_screen.dart';
import 'agendamento_screen.dart';
import 'meus_agendamentos_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (AuthService.autenticado) _atualizarCatalogo();
  }

  Future<void> _atualizarCatalogo() async {
    try {
      final catalogo = await CatalogoService.buscar().timeout(
        const Duration(seconds: 6),
      );
      if (!mounted || !AuthService.autenticado) return;
      CatalogoService.aplicar(catalogo);
      setState(() {});
    } catch (erro) {
      // O catálogo local já carregado permanece disponível enquanto o
      // Firestore não possui os documentos ou as regras publicadas.
      debugPrint('Catálogo remoto indisponível: $erro');
    }
  }

  // Cores utilizadas na tela.
  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  // Exibe mensagens para funcionalidades ainda não implementadas.
  void _avisar(BuildContext context, String funcionalidade) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$funcionalidade será implementado em breve.')),
    );
  }

  // Abre a tela de perfil.
  void _abrirPerfil(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PerfilScreen()),
    );
  }

  // Abre a tela de serviços.
  void _abrirServicos(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ServicosScreen()),
    );
  }

  // Abre a tela de localização.
  void _abrirLocalizacao(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LocalizacaoScreen()),
    );
  }

  // Abre a tela de barbeiros.
  void _abrirBarbeiros(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BarbeirosScreen()),
    );
  }

  // Abre a tela das reservas feitas nesta execução do app.
  void _abrirMeusAgendamentos(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MeusAgendamentosScreen()),
    );
  }

  // Cria um botão de acesso rápido.
  Widget _acessoRapido(
    BuildContext context,
    IconData icone,
    String titulo, {
    VoidCallback? aoClicar,
  }) {
    return Expanded(
      child: InkWell(
        onTap: aoClicar ?? () => _avisar(context, titulo),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 92,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _cartao,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: _dourado, size: 27),
              const SizedBox(height: 8),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Cria um cartão com o nome e preço de um serviço.
  Widget _cardServico(String nome, String preco, IconData icone) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cartao,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icone, color: _dourado, size: 36),
            const SizedBox(height: 12),
            Text(
              nome,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              preco,
              style: const TextStyle(
                color: _dourado,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Cria um cartão para representar um barbeiro.
  Widget _cardBarbeiro(BuildContext context, BarbeiroModel barbeiro) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cartao,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Color(0xFF3A3023),
            backgroundImage: barbeiro.fotoUrl.isNotEmpty
                ? NetworkImage(barbeiro.fotoUrl)
                : null,
            child: barbeiro.fotoUrl.isEmpty
                ? const Icon(Icons.person, color: _dourado, size: 30)
                : null,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  barbeiro.nome,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  barbeiro.descricao.isEmpty
                      ? 'Barbeiro profissional'
                      : barbeiro.descricao,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Contato pelo WhatsApp',
            icon: const Icon(Icons.chat_outlined, color: Colors.greenAccent),
            onPressed: () async {
              if (WhatsAppService.link(barbeiro.whatsapp) == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'WhatsApp de ${barbeiro.nome} ainda não cadastrado.',
                    ),
                  ),
                );
                return;
              }
              try {
                final abriu = await WhatsAppService.abrirConversa(
                  barbeiro.whatsapp,
                );
                if (context.mounted && !abriu) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Não foi possível abrir o WhatsApp.'),
                    ),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Não foi possível abrir o WhatsApp.'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final servicosDestaque = ServicoController.listarServicos()
        .take(2)
        .toList();
    final barbeiros = BarbeiroController.listarBarbeiros();
    return Scaffold(
      backgroundColor: _fundo,

      // BARRA SUPERIOR
      appBar: AppBar(
        backgroundColor: _fundo,
        title: Row(
          children: [
            SizedBox(
              height: 44,
              width: 44,
              child: Image.asset(
                'assets/images/logo_jesse_barbearia.png',
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'JESSÉ BARBEARIA',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: _dourado),
            onPressed: () {
              _abrirPerfil(context);
            },
          ),
        ],
      ),

      // CONTEÚDO PRINCIPAL
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SAUDAÇÃO
              const Text(
                'Olá, cliente! 👋',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              const Text(
                'Pronto para renovar o visual?',
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 24),

              // BANNER DE AGENDAMENTO
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF49351F), Color(0xFF26211B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Seu próximo corte começa aqui.',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text('Escolha seu barbeiro e reserve seu horário.'),

                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AgendamentoScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('AGENDAR HORÁRIO'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dourado,
                        foregroundColor: _fundo,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ACESSO RÁPIDO
              const Text(
                'Acesso rápido',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 14),

              // PRIMEIRA LINHA: SERVIÇOS E RESERVAS
              Row(
                children: [
                  _acessoRapido(
                    context,
                    Icons.content_cut,
                    'Serviços',
                    aoClicar: () {
                      _abrirServicos(context);
                    },
                  ),

                  const SizedBox(width: 10),

                  _acessoRapido(
                    context,
                    Icons.calendar_today,
                    'Reservas',
                    aoClicar: () => _abrirMeusAgendamentos(context),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // SEGUNDA LINHA: LOCALIZAÇÃO E BARBEIROS
              Row(
                children: [
                  _acessoRapido(
                    context,
                    Icons.location_on_outlined,
                    'Localização',
                    aoClicar: () {
                      _abrirLocalizacao(context);
                    },
                  ),

                  const SizedBox(width: 10),

                  _acessoRapido(
                    context,
                    Icons.person_outline,
                    'Barbeiros',
                    aoClicar: () {
                      _abrirBarbeiros(context);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // SERVIÇOS EM DESTAQUE
              const Text(
                'Nossos serviços',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 14),

              if (servicosDestaque.isEmpty)
                const Text('Nenhum serviço disponível no momento.')
              else
                Row(
                  children: [
                    for (var i = 0; i < servicosDestaque.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      _cardServico(
                        servicosDestaque[i].nome,
                        servicosDestaque[i].precoFormatado,
                        i == 0 ? Icons.content_cut : Icons.face,
                      ),
                    ],
                  ],
                ),

              const SizedBox(height: 28),

              // BARBEIROS
              const Text(
                'Nossos barbeiros',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 14),

              for (final barbeiro in barbeiros)
                _cardBarbeiro(context, barbeiro),
              if (barbeiros.isEmpty)
                const Text('Nenhum barbeiro disponível no momento.'),
            ],
          ),
        ),
      ),

      // MENU INFERIOR
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF222222),
        indicatorColor: _dourado,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            _abrirServicos(context);
          } else if (index == 3) {
            _abrirPerfil(context);
          } else if (index == 2) {
            _abrirMeusAgendamentos(context);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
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

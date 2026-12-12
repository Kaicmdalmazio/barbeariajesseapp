import 'package:flutter/material.dart';

import '../controller/barbeiro_controller.dart';
import '../service/admin_service.dart';
import '../service/auth_service.dart';
import 'gerenciar_barbeiros_screen.dart';
import 'gerenciar_agendamentos_screen.dart';
import 'gerenciar_horarios_screen.dart';
import 'gerenciar_servicos_screen.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  static const _dourado = Color(0xFFD9AB62);
  late Future<ResumoAdmin> _resumo = AdminService.resumo();

  void _atualizar() => setState(() => _resumo = AdminService.resumo());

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

  Widget _indicador(String titulo, int quantidade) => Card(
    color: const Color(0xFF292929),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            '$quantidade',
            style: const TextStyle(
              color: _dourado,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administração'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _atualizar,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sair da conta',
            onPressed: _sair,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<ResumoAdmin>(
        future: _resumo,
        builder: (context, estado) {
          if (estado.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (estado.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível carregar os dados administrativos. Confira a conexão e as permissões.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _atualizar,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }
          final resumo = estado.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Visão geral',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _indicador('Agendamentos de hoje', resumo.agendamentosHoje),
              _indicador('Confirmados', resumo.confirmados),
              _indicador('Cancelados', resumo.cancelados),
              _indicador('Barbeiros ativos', resumo.barbeirosAtivos),
              const SizedBox(height: 16),
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  leading: const Icon(Icons.event_note, color: _dourado),
                  title: const Text('Gerenciar agendamentos'),
                  subtitle: const Text(
                    'Filtrar, cancelar e concluir atendimentos',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GerenciarAgendamentosScreen(),
                      ),
                    );
                    if (mounted) _atualizar();
                  },
                ),
              ),
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  leading: const Icon(Icons.people, color: _dourado),
                  title: const Text('Gerenciar barbeiros'),
                  subtitle: const Text('Cadastro, contato, serviços e status'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GerenciarBarbeirosScreen(),
                      ),
                    );
                    if (mounted) _atualizar();
                  },
                ),
              ),
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  leading: const Icon(Icons.content_cut, color: _dourado),
                  title: const Text('Gerenciar serviços'),
                  subtitle: const Text('Cadastro, preço, duração e status'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GerenciarServicosScreen(),
                      ),
                    );
                    if (mounted) _atualizar();
                  },
                ),
              ),
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  leading: const Icon(Icons.schedule, color: _dourado),
                  title: const Text('Gerenciar horários'),
                  subtitle: const Text('Consultar vagas e editar expediente'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GerenciarHorariosScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Próximos atendimentos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (resumo.proximos.isEmpty)
                const Text('Nenhum atendimento futuro confirmado.'),
              for (final atendimento in resumo.proximos)
                Card(
                  color: const Color(0xFF292929),
                  child: ListTile(
                    leading: const Icon(Icons.event, color: _dourado),
                    title: Text(
                      BarbeiroController.obterPorId(
                            atendimento.barbeiroId,
                          )?.nome ??
                          atendimento.barbeiroId,
                    ),
                    subtitle: Text(
                      '${atendimento.inicio.day.toString().padLeft(2, '0')}/'
                      '${atendimento.inicio.month.toString().padLeft(2, '0')}/'
                      '${atendimento.inicio.year} às '
                      '${atendimento.inicio.hour.toString().padLeft(2, '0')}:'
                      '${atendimento.inicio.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

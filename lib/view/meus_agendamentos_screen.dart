import 'package:flutter/material.dart';

import '../model/agendamento_model.dart';
import '../service/agenda_service.dart';
import '../service/agenda_remota_service.dart';
import '../service/auth_service.dart';
import 'agendamento_screen.dart';

// Tela do protótipo: a autenticação ainda não identifica o cliente.
// Portanto, esta lista mostra todas as reservas locais de demonstração.
class MeusAgendamentosScreen extends StatefulWidget {
  const MeusAgendamentosScreen({super.key});

  @override
  State<MeusAgendamentosScreen> createState() =>
      _MeusAgendamentosScreenState();
}

class _MeusAgendamentosScreenState extends State<MeusAgendamentosScreen> {
  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  // false = próximas reservas; true = histórico (passadas ou canceladas).
  bool _mostrarHistorico = false;
  List<AgendamentoModel> _reservas = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarReservas();
  }

  Future<void> _carregarReservas() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final reservas = AuthService.configurado
          ? await AgendaRemotaService.minhasReservas()
          : AgendaService.listarReservas();
      if (mounted) setState(() => _reservas = reservas);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar as reservas.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  String _data(DateTime data) {
    String dois(int numero) => numero.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year}';
  }

  String _hora(DateTime data) {
    String dois(int numero) => numero.toString().padLeft(2, '0');
    return '${dois(data.hour)}:${dois(data.minute)}';
  }

  String _preco(double preco) {
    return 'R\$ ${preco.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> _novoAgendamento() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AgendamentoScreen(),
      ),
    );

    // Atualiza a lista quando voltar do fluxo de confirmação.
    if (!mounted) return;
    await _carregarReservas();
  }

  Future<void> _cancelar(AgendamentoModel reserva) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar agendamento?'),
        content: Text(
          'Deseja cancelar a reserva de ${_data(reserva.inicio)} '
          'às ${_hora(reserva.inicio)}, com ${reserva.barbeiro.nome}?\n\n'
          '${AuthService.configurado ? 'A reserva será cancelada para todos os dispositivos.' : 'Esta ação é apenas uma simulação local.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('VOLTAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('CANCELAR RESERVA'),
          ),
        ],
      ),
    );

    if (!mounted || confirmado != true) return;

    bool cancelou;
    try {
      cancelou = AuthService.configurado
          ? await AgendaRemotaService.cancelar(reserva.id)
          : AgendaService.cancelar(reserva.id);
      await _carregarReservas();
    } catch (_) {
      cancelou = false;
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cancelou
              ? 'Reserva cancelada. O horário está livre novamente.'
              : 'Não foi possível cancelar. Atualize sua lista.',
        ),
      ),
    );
  }

  Widget _linha(IconData icone, String valor) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 19, color: _dourado),
          const SizedBox(width: 10),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }

  Widget _cardReserva(AgendamentoModel reserva, DateTime agora) {
    final futura = reserva.inicio.isAfter(agora);
    final podeCancelar = futura && !reserva.estaCancelado;
    final statusTexto = reserva.estaCancelado
        ? 'Cancelado'
        : futura
            ? 'Confirmado'
            : reserva.fim.isAfter(agora)
                ? 'Em andamento'
                : 'Concluído';

    return Card(
      color: _cartao,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month, color: _dourado),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _data(reserva.inicio),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  statusTexto,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: reserva.estaCancelado
                        ? Colors.redAccent
                        : _dourado,
                  ),
                ),
              ],
            ),
            _linha(
              Icons.access_time,
              '${_hora(reserva.inicio)} às ${_hora(reserva.fim)} '
              '(${reserva.duracaoMinutos} min)',
            ),
            _linha(Icons.person_outline, reserva.barbeiro.nome),
            _linha(
              Icons.content_cut,
              reserva.servicos.map((s) => s.nome).join(', '),
            ),
            const Divider(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Valor total'),
                Text(
                  _preco(reserva.precoTotal),
                  style: const TextStyle(
                    color: _dourado,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (podeCancelar) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _cancelar(reserva),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('CANCELAR AGENDAMENTO'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final todas = _reservas;

    final proximas = todas.where((reserva) {
      return !reserva.estaCancelado && reserva.fim.isAfter(agora);
    }).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));

    final historico = todas.where((reserva) {
      return reserva.estaCancelado || !reserva.fim.isAfter(agora);
    }).toList()
      ..sort((a, b) => b.inicio.compareTo(a.inicio));

    final exibidas = _mostrarHistorico ? historico : proximas;

    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        title: const Text('Meus Agendamentos'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Suas reservas',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Consulte seus horários e avalie os atendimentos concluídos.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _novoAgendamento,
                icon: const Icon(Icons.add),
                label: const Text('NOVO AGENDAMENTO'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _dourado,
                  foregroundColor: _fundo,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Próximos (${proximas.length})'),
                  selected: !_mostrarHistorico,
                  selectedColor: _dourado,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: !_mostrarHistorico ? _fundo : Colors.white,
                  ),
                  onSelected: (_) => setState(() => _mostrarHistorico = false),
                ),
                ChoiceChip(
                  label: Text('Histórico (${historico.length})'),
                  selected: _mostrarHistorico,
                  selectedColor: _dourado,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _mostrarHistorico ? _fundo : Colors.white,
                  ),
                  onSelected: (_) => setState(() => _mostrarHistorico = true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_carregando)
              const Center(child: CircularProgressIndicator())
            else if (_erro != null)
              TextButton(
                onPressed: _carregarReservas,
                child: Text('$_erro TENTAR NOVAMENTE'),
              )
            else if (exibidas.isEmpty)
              Card(
                color: _cartao,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.event_note,
                        size: 42,
                        color: _dourado,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _mostrarHistorico
                            ? 'Nenhuma reserva no histórico.'
                            : 'Você não possui reservas futuras nesta demonstração.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final reserva in exibidas) _cardReserva(reserva, agora),
            const SizedBox(height: 12),
            Text(
              AuthService.configurado
                  ? 'Reservas vinculadas à sua conta.'
                  : 'Aviso: os agendamentos ficam salvos neste aparelho e ainda '
                      'não estão associados a um usuário autenticado.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

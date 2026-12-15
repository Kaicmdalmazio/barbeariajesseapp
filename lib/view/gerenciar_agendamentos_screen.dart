import 'package:flutter/material.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../service/admin_service.dart';
import '../service/catalogo_service.dart';

class GerenciarAgendamentosScreen extends StatefulWidget {
  const GerenciarAgendamentosScreen({super.key});

  @override
  State<GerenciarAgendamentosScreen> createState() =>
      _GerenciarAgendamentosScreenState();
}

class _GerenciarAgendamentosScreenState
    extends State<GerenciarAgendamentosScreen> {
  static const _dourado = Color(0xFFD9AB62);
  late Future<List<ReservaAdmin>> _reservas = _carregar();
  DateTime? _data;
  String? _barbeiroId;
  String? _status;
  bool _alterando = false;

  Future<List<ReservaAdmin>> _carregar() async {
    try {
      final catalogo = await CatalogoService.buscar().timeout(
        const Duration(seconds: 6),
      );
      CatalogoService.aplicar(catalogo);
    } catch (_) {
      // A lista de reservas continua útil com o último catálogo disponível.
    }
    return AdminService.listarReservas();
  }

  void _atualizar() => setState(() => _reservas = _carregar());

  String _dataHora(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year} '
      '${data.hour.toString().padLeft(2, '0')}:'
      '${data.minute.toString().padLeft(2, '0')}';

  Future<void> _alterar(ReservaAdmin reserva, String acao) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          acao == 'cancelar' ? 'Cancelar reserva?' : 'Concluir atendimento?',
        ),
        content: Text('${reserva.cliente} • ${_dataHora(reserva.inicio)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(acao == 'cancelar' ? 'Cancelar' : 'Concluir'),
          ),
        ],
      ),
    );
    if (confirma != true || !mounted) return;
    setState(() => _alterando = true);
    try {
      final alterou = acao == 'cancelar'
          ? await AdminService.cancelarReserva(reserva.id)
          : await AdminService.concluirReserva(reserva.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            alterou
                ? 'Reserva atualizada.'
                : 'A reserva mudou. Atualize a lista.',
          ),
        ),
      );
      _atualizar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível atualizar a reserva.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _alterando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Agendamentos'),
      actions: [
        IconButton(
          onPressed: _atualizar,
          icon: const Icon(Icons.refresh),
          tooltip: 'Atualizar',
        ),
      ],
    ),
    body: FutureBuilder<List<ReservaAdmin>>(
      future: _reservas,
      builder: (context, estado) {
        if (!estado.hasData && !estado.hasError) {
          return const Center(child: CircularProgressIndicator());
        }
        if (estado.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível carregar os agendamentos.'),
                TextButton(
                  onPressed: _atualizar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final lista = estado.data!.where((item) {
          final dia = item.inicio;
          return (_data == null ||
                  (dia.year == _data!.year &&
                      dia.month == _data!.month &&
                      dia.day == _data!.day)) &&
              (_barbeiroId == null || item.barbeiroId == _barbeiroId) &&
              (_status == null || item.status == _status);
        }).toList();
        final idsBarbeiros = estado.data!
            .map((item) => item.barbeiroId)
            .toSet();
        idsBarbeiros.addAll(
          BarbeiroController.listarBarbeiros().map((item) => item.id),
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final data = await showDatePicker(
                      context: context,
                      initialDate: _data ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (data != null && mounted) setState(() => _data = data);
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _data == null
                        ? 'Todas as datas'
                        : _dataHora(_data!).split(' ').first,
                  ),
                ),
                if (_data != null)
                  TextButton(
                    onPressed: () => setState(() => _data = null),
                    child: const Text('Limpar data'),
                  ),
              ],
            ),
            DropdownButtonFormField<String?>(
              initialValue: _barbeiroId,
              hint: const Text('Todos'),
              decoration: const InputDecoration(labelText: 'Barbeiro'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos'),
                ),
                for (final id in idsBarbeiros)
                  DropdownMenuItem<String?>(
                    value: id,
                    child: Text(BarbeiroController.obterPorId(id)?.nome ?? id),
                  ),
              ],
              onChanged: (valor) => setState(() => _barbeiroId = valor),
            ),
            DropdownButtonFormField<String?>(
              initialValue: _status,
              hint: const Text('Todos'),
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem<String?>(value: null, child: Text('Todos')),
                DropdownMenuItem<String?>(
                  value: 'confirmado',
                  child: Text('Confirmados'),
                ),
                DropdownMenuItem<String?>(
                  value: 'cancelado',
                  child: Text('Cancelados'),
                ),
                DropdownMenuItem<String?>(
                  value: 'concluido',
                  child: Text('Concluídos'),
                ),
              ],
              onChanged: (valor) => setState(() => _status = valor),
            ),
            const SizedBox(height: 16),
            if (estado.data!.any((item) => item.perfil.isEmpty))
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Os dados de alguns clientes não estão disponíveis. As reservas continuam visíveis.',
                ),
              ),
            if (lista.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Nenhuma reserva para os filtros escolhidos.'),
                ),
              ),
            for (final reserva in lista)
              Card(
                color: const Color(0xFF292929),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dataHora(reserva.inicio),
                        style: const TextStyle(
                          color: _dourado,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('${reserva.cliente} • ${reserva.telefone}'),
                      Text(
                        BarbeiroController.obterPorId(
                              reserva.barbeiroId,
                            )?.nome ??
                            reserva.barbeiroId,
                      ),
                      Text(
                        reserva.servicoIds
                            .map(
                              (id) =>
                                  ServicoController.obterPorId(id)?.nome ?? id,
                            )
                            .join(', '),
                      ),
                      Text(
                        'Até ${_dataHora(reserva.fim).split(' ').last} • ${reserva.status}',
                      ),
                      if (reserva.status == 'confirmado')
                        Wrap(
                          spacing: 8,
                          children: [
                            if (reserva.inicio.isAfter(DateTime.now()))
                              TextButton(
                                onPressed: _alterando
                                    ? null
                                    : () => _alterar(reserva, 'cancelar'),
                                child: const Text('Cancelar'),
                              ),
                            if (!reserva.fim.isAfter(DateTime.now()))
                              FilledButton(
                                onPressed: _alterando
                                    ? null
                                    : () => _alterar(reserva, 'concluir'),
                                child: const Text('Marcar concluído'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

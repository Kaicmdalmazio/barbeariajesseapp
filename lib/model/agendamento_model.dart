import 'barbeiro_model.dart';
import 'servico_model.dart';

// Um registro pode ser confirmado ou cancelado (protótipo local).
enum StatusAgendamento { confirmado, cancelado }

class AgendamentoModel {
  final String id;
  final String? clienteId;
  final BarbeiroModel barbeiro;
  final List<ServicoModel> servicos;
  final DateTime inicio;
  final DateTime fim;
  final double precoTotal;
  final StatusAgendamento status;

  AgendamentoModel({
    required this.id,
    this.clienteId,
    required this.barbeiro,
    required List<ServicoModel> servicos,
    required this.inicio,
    required this.fim,
    required this.precoTotal,
    this.status = StatusAgendamento.confirmado,
  }) : servicos = List<ServicoModel>.unmodifiable(servicos);

  int get duracaoMinutos => fim.difference(inicio).inMinutes;

  bool get estaCancelado => status == StatusAgendamento.cancelado;

  // Cria outro objeto preservando os dados da reserva original.
  AgendamentoModel comStatus(StatusAgendamento novoStatus) {
    return AgendamentoModel(
      id: id,
      clienteId: clienteId,
      barbeiro: barbeiro,
      servicos: servicos,
      inicio: inicio,
      fim: fim,
      precoTotal: precoTotal,
      status: novoStatus,
    );
  }
}

import 'barbeiro_model.dart';
import 'servico_model.dart';

// Representa uma reserva feita pelo cliente.
class AgendamentoModel {
  final String id;
  final BarbeiroModel barbeiro;
  final List<ServicoModel> servicos;
  final DateTime inicio;
  final DateTime fim;
  final double precoTotal;

  AgendamentoModel({
    required this.id,
    required this.barbeiro,
    required List<ServicoModel> servicos,
    required this.inicio,
    required this.fim,
    required this.precoTotal,
  }) : servicos = List<ServicoModel>.unmodifiable(servicos);

  int get duracaoMinutos => fim.difference(inicio).inMinutes;
}

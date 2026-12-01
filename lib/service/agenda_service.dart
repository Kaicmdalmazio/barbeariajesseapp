import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';

// Serviço de demonstração: os dados ficam apenas na memória do aplicativo.
// Substituiremos este armazenamento por um backend/banco de dados futuramente.
class AgendaService {
  static final List<AgendamentoModel> _reservas = [];

  static List<AgendamentoModel> listarReservas() {
    return List<AgendamentoModel>.unmodifiable(_reservas);
  }

  // Cancela SOMENTE uma reserva futura e confirmada.
  // A reserva fica registrada no histórico, mas libera o horário.
  static bool cancelar(String id) {
    final indice = _reservas.indexWhere((reserva) => reserva.id == id);
    if (indice < 0) return false;

    final reserva = _reservas[indice];
    if (reserva.estaCancelado || !reserva.inicio.isAfter(DateTime.now())) {
      return false;
    }

    _reservas[indice] = reserva.comStatus(StatusAgendamento.cancelado);
    return true;
  }

  // Horários de EXEMPLO, ainda não confirmados com a barbearia:
  // segunda a sexta 09:00-18:00; sábado 09:00-14:00; domingo fechado.
  static DateTime? _fechamento(DateTime dia) {
    if (dia.weekday == DateTime.sunday) return null;
    final hora = dia.weekday == DateTime.saturday ? 14 : 18;
    return DateTime(dia.year, dia.month, dia.day, hora);
  }

  static DateTime _abertura(DateTime dia) {
    return DateTime(dia.year, dia.month, dia.day, 9);
  }

  // A coincidência ocorre quando os intervalos se sobrepõem:
  // novo início < fim existente E novo fim > início existente.
  static bool _temConflito({
    required String barbeiroId,
    required DateTime inicio,
    required DateTime fim,
  }) {
    return _reservas.any((reserva) {
      return !reserva.estaCancelado &&
          reserva.barbeiro.id == barbeiroId &&
          inicio.isBefore(reserva.fim) &&
          fim.isAfter(reserva.inicio);
    });
  }

  static bool _horarioLivre({
    required String barbeiroId,
    required DateTime inicio,
    required int duracaoMinutos,
  }) {
    if (duracaoMinutos <= 0) return false;

    final fechamento = _fechamento(inicio);
    if (fechamento == null) return false;

    final fim = inicio.add(Duration(minutes: duracaoMinutos));
    final agora = DateTime.now();

    // Não aceita passado, horários antes da abertura ou depois do fechamento.
    if (!inicio.isAfter(agora) ||
        inicio.isBefore(_abertura(inicio)) ||
        fim.isAfter(fechamento)) {
      return false;
    }

    return !_temConflito(
      barbeiroId: barbeiroId,
      inicio: inicio,
      fim: fim,
    );
  }

  // Gera horários de 15 em 15 minutos, respeitando a duração total.
  static List<DateTime> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) {
    final fechamento = _fechamento(data);
    if (fechamento == null || duracaoMinutos <= 0) return [];

    final horarios = <DateTime>[];
    var inicio = _abertura(data);

    while (!inicio.add(Duration(minutes: duracaoMinutos))
        .isAfter(fechamento)) {
      if (_horarioLivre(
        barbeiroId: barbeiroId,
        inicio: inicio,
        duracaoMinutos: duracaoMinutos,
      )) {
        horarios.add(inicio);
      }
      inicio = inicio.add(const Duration(minutes: 15));
    }

    return horarios;
  }

  // Verifica novamente no momento da confirmação para não sobrepor reservas.
  // Retorna null se o horário já não estiver disponível.
  static AgendamentoModel? confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) {
    if (servicos.isEmpty || !barbeiro.realizaTodos(servicos)) {
      return null;
    }

    final minutos = servicos.fold<int>(
      0,
      (total, servico) => total + servico.duracaoMinutos,
    );

    // Apenas inícios nos intervalos de 15 minutos oferecidos ao usuário.
    if (inicio.minute % 15 != 0 || inicio.second != 0) return null;

    if (!_horarioLivre(
      barbeiroId: barbeiro.id,
      inicio: inicio,
      duracaoMinutos: minutos,
    )) {
      return null;
    }

    final preco = servicos.fold<double>(
      0,
      (total, servico) => total + servico.preco,
    );

    final reserva = AgendamentoModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      barbeiro: barbeiro,
      servicos: servicos,
      inicio: inicio,
      fim: inicio.add(Duration(minutes: minutos)),
      precoTotal: preco,
    );

    _reservas.add(reserva);
    return reserva;
  }
}

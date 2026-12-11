import 'agenda_regras.dart';

/// Índices de intervalos de cinco minutos a partir da abertura da barbearia.
class AgendaSlots {
  static List<int> doHorario(DateTime inicio, int duracaoMinutos) {
    if (duracaoMinutos <= 0 || duracaoMinutos % 5 != 0) {
      throw ArgumentError('A duração deve ser múltipla de cinco minutos.');
    }
    final minutos = inicio.difference(AgendaRegras.abertura(inicio)).inMinutes;
    if (minutos < 0 || minutos % 5 != 0) {
      throw ArgumentError('Horário fora da grade de cinco minutos.');
    }
    final primeiro = minutos ~/ 5;
    return List<int>.generate(duracaoMinutos ~/ 5, (i) => primeiro + i);
  }

  static bool livres(Iterable<int> ocupados, Iterable<int> solicitados) {
    final conjunto = ocupados.toSet();
    return !solicitados.any(conjunto.contains);
  }
}

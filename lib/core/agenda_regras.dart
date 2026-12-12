class IntervaloOcupado {
  final DateTime inicio;
  final DateTime fim;

  const IntervaloOcupado(this.inicio, this.fim);
}

class AgendaRegras {
  static DateTime abertura(DateTime dia) => dia.isUtc
      ? DateTime.utc(dia.year, dia.month, dia.day, 8, 30)
      : DateTime(dia.year, dia.month, dia.day, 8, 30);

  static DateTime? fechamento(DateTime dia) {
    if (dia.weekday == DateTime.sunday) return null;
    final hora = dia.weekday == DateTime.saturday ? 14 : 19;
    return dia.isUtc
        ? DateTime.utc(dia.year, dia.month, dia.day, hora)
        : DateTime(dia.year, dia.month, dia.day, hora);
  }

  static bool inicioNaGrade(DateTime inicio, int duracaoMinutos) {
    if (duracaoMinutos <= 0 ||
        inicio.second != 0 ||
        inicio.millisecond != 0 ||
        inicio.microsecond != 0) {
      return false;
    }
    final diferenca = inicio.difference(abertura(inicio)).inMinutes;
    return diferenca >= 0 && diferenca % duracaoMinutos == 0;
  }

  static bool horarioLivre({
    required DateTime inicio,
    required int duracaoMinutos,
    required Iterable<IntervaloOcupado> ocupacoes,
    DateTime? agora,
  }) {
    if (!inicioNaGrade(inicio, duracaoMinutos)) return false;
    final fecha = fechamento(inicio);
    if (fecha == null) return false;
    final fim = inicio.add(Duration(minutes: duracaoMinutos));
    if (!inicio.isAfter(agora ?? DateTime.now()) || fim.isAfter(fecha)) {
      return false;
    }
    return !ocupacoes.any(
      (ocupacao) =>
          inicio.isBefore(ocupacao.fim) && fim.isAfter(ocupacao.inicio),
    );
  }

  static List<DateTime> horariosDisponiveis({
    required DateTime data,
    required int duracaoMinutos,
    required Iterable<IntervaloOcupado> ocupacoes,
    DateTime? agora,
  }) {
    final fecha = fechamento(data);
    if (fecha == null || duracaoMinutos <= 0) return [];
    final horarios = <DateTime>[];
    var inicio = abertura(data);
    while (!inicio.add(Duration(minutes: duracaoMinutos)).isAfter(fecha)) {
      if (horarioLivre(
        inicio: inicio,
        duracaoMinutos: duracaoMinutos,
        ocupacoes: ocupacoes,
        agora: agora,
      )) {
        horarios.add(inicio);
      }
      inicio = inicio.add(Duration(minutes: duracaoMinutos));
    }
    return horarios;
  }
}

class IntervaloOcupado {
  final DateTime inicio;
  final DateTime fim;

  const IntervaloOcupado(this.inicio, this.fim);
}

class AgendaRegras {
  static DateTime abertura(DateTime dia, {int aberturaMinutos = 510}) =>
      dia.isUtc
      ? DateTime.utc(
          dia.year,
          dia.month,
          dia.day,
          aberturaMinutos ~/ 60,
          aberturaMinutos % 60,
        )
      : DateTime(
          dia.year,
          dia.month,
          dia.day,
          aberturaMinutos ~/ 60,
          aberturaMinutos % 60,
        );

  static DateTime? fechamento(DateTime dia, {int? fechamentoMinutos}) {
    if (dia.weekday == DateTime.sunday) return null;
    final minutos =
        fechamentoMinutos ?? (dia.weekday == DateTime.saturday ? 840 : 1140);
    return dia.isUtc
        ? DateTime.utc(
            dia.year,
            dia.month,
            dia.day,
            minutos ~/ 60,
            minutos % 60,
          )
        : DateTime(dia.year, dia.month, dia.day, minutos ~/ 60, minutos % 60);
  }

  static bool inicioNaGrade(
    DateTime inicio,
    int duracaoMinutos, {
    int aberturaMinutos = 510,
  }) {
    if (duracaoMinutos <= 0 ||
        inicio.second != 0 ||
        inicio.millisecond != 0 ||
        inicio.microsecond != 0) {
      return false;
    }
    final diferenca = inicio
        .difference(abertura(inicio, aberturaMinutos: aberturaMinutos))
        .inMinutes;
    return diferenca >= 0 && diferenca % duracaoMinutos == 0;
  }

  static bool horarioLivre({
    required DateTime inicio,
    required int duracaoMinutos,
    required Iterable<IntervaloOcupado> ocupacoes,
    DateTime? agora,
    int aberturaMinutos = 510,
    int? fechamentoMinutos,
  }) {
    if (!inicioNaGrade(
      inicio,
      duracaoMinutos,
      aberturaMinutos: aberturaMinutos,
    )) {
      return false;
    }
    final fecha = fechamento(inicio, fechamentoMinutos: fechamentoMinutos);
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
    int aberturaMinutos = 510,
    int? fechamentoMinutos,
  }) {
    final fecha = fechamento(data, fechamentoMinutos: fechamentoMinutos);
    if (fecha == null || duracaoMinutos <= 0) return [];
    final horarios = <DateTime>[];
    var inicio = abertura(data, aberturaMinutos: aberturaMinutos);
    while (!inicio.add(Duration(minutes: duracaoMinutos)).isAfter(fecha)) {
      if (horarioLivre(
        inicio: inicio,
        duracaoMinutos: duracaoMinutos,
        ocupacoes: ocupacoes,
        agora: agora,
        aberturaMinutos: aberturaMinutos,
        fechamentoMinutos: fechamentoMinutos,
      )) {
        horarios.add(inicio);
      }
      inicio = inicio.add(Duration(minutes: duracaoMinutos));
    }
    return horarios;
  }
}

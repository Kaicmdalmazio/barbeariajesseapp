/// Horário de Colatina usado pelas regras publicadas do Firestore (UTC−3).
///
/// Os valores de parede usam DateTime.utc para preservar dia e hora em qualquer
/// aparelho. Antes de gravar no Firestore, converta para o instante real.
class HorarioBarbearia {
  static const _diferencaUtc = Duration(hours: 3);

  static DateTime data(DateTime data) =>
      DateTime.utc(data.year, data.month, data.day);

  static DateTime agora() => horario(DateTime.now());

  static DateTime horario(DateTime instante) =>
      instante.toUtc().subtract(_diferencaUtc);

  static DateTime instante(DateTime horario) {
    if (!horario.isUtc) {
      throw ArgumentError('O horário da barbearia deve usar DateTime.utc.');
    }
    return horario.add(_diferencaUtc);
  }
}

class FuncionamentoModel {
  final Map<int, List<int>> horarios;
  final Set<int> feriados;

  static const Map<int, List<int>> padrao = {
    1: [510, 1140],
    2: [510, 1140],
    3: [510, 1140],
    4: [510, 1140],
    5: [510, 1140],
    6: [510, 840],
  };

  const FuncionamentoModel({this.horarios = padrao, this.feriados = const {}});

  List<int>? expediente(DateTime data) {
    final codigo = data.year * 10000 + data.month * 100 + data.day;
    return feriados.contains(codigo) ? null : horarios[data.weekday];
  }

  bool permite(DateTime inicio, int minutos) {
    final faixa = expediente(inicio);
    if (faixa == null) return false;
    final comeco = inicio.hour * 60 + inicio.minute;
    return comeco >= faixa[0] && comeco + minutos <= faixa[1];
  }

  static FuncionamentoModel interpretar(Map<String, dynamic>? dados) {
    if (dados == null) return const FuncionamentoModel();
    final bruto = dados['horarios'];
    final feriadosBrutos = dados['feriados'];
    if (bruto is! Map ||
        feriadosBrutos is! List ||
        feriadosBrutos.any((item) => item is! int)) {
      throw const FormatException('Funcionamento inválido');
    }
    final horarios = <int, List<int>>{};
    for (final entrada in bruto.entries) {
      final dia = int.tryParse(entrada.key.toString());
      final faixa = entrada.value;
      if (dia == null ||
          dia < 1 ||
          dia > 6 ||
          faixa is! List ||
          faixa.length != 2 ||
          faixa[0] is! int ||
          faixa[1] is! int ||
          faixa[0] < 510 ||
          faixa[0] >= faixa[1] ||
          faixa[1] > (dia == 6 ? 840 : 1140) ||
          faixa[0] % 5 != 0 ||
          faixa[1] % 5 != 0) {
        throw const FormatException('Horários gerais inválidos');
      }
      horarios[dia] = [faixa[0] as int, faixa[1] as int];
    }
    final feriados = feriadosBrutos.cast<int>().toSet();
    if (feriados.length != feriadosBrutos.length ||
        feriados.length > 100 ||
        feriados.any((dia) => dia < 20000101 || dia > 21001231)) {
      throw const FormatException('Feriados inválidos');
    }
    return FuncionamentoModel(horarios: horarios, feriados: feriados);
  }
}

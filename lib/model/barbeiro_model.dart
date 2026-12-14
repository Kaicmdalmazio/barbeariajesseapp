import 'servico_model.dart';

class BarbeiroModel {
  final String id;
  final String nome;
  final String especialidade;
  final String telefone;
  final String whatsapp;
  final String descricao;
  final String fotoUrl;
  final double avaliacao;
  final Set<String> idsServicos;
  final bool ativo;
  final Map<int, List<int>> horarios;
  final Map<int, List<int>> pausas;
  final Set<int> folgas;
  final Map<int, Set<int>> bloqueios;

  static const Map<int, List<int>> horarioPadrao = {
    1: [510, 1140],
    2: [510, 1140],
    3: [510, 1140],
    4: [510, 1140],
    5: [510, 1140],
    6: [510, 840],
  };

  const BarbeiroModel({
    required this.id,
    required this.nome,
    required this.especialidade,
    required this.telefone,
    this.whatsapp = '',
    this.descricao = '',
    this.fotoUrl = '',
    required this.avaliacao,
    required this.idsServicos,
    this.ativo = true,
    this.horarios = horarioPadrao,
    this.pausas = const {},
    this.folgas = const {},
    this.bloqueios = const {},
  });

  static int codigoData(DateTime dia) =>
      dia.year * 10000 + dia.month * 100 + dia.day;

  bool trabalhaNoHorario(DateTime inicio, int duracaoMinutos) {
    final faixa = horarios[inicio.weekday];
    if (!ativo || faixa == null || folgas.contains(codigoData(inicio))) {
      return false;
    }
    final minutoInicial = inicio.hour * 60 + inicio.minute;
    final minutoFinal = minutoInicial + duracaoMinutos;
    if (minutoInicial < faixa[0] || minutoFinal > faixa[1]) return false;
    final slotsBloqueados = bloqueios[codigoData(inicio)] ?? const <int>{};
    for (var minuto = minutoInicial; minuto < minutoFinal; minuto += 5) {
      if (slotsBloqueados.contains((minuto - 510) ~/ 5)) return false;
    }
    final pausa = pausas[inicio.weekday];
    return pausa == null ||
        minutoFinal <= pausa[0] ||
        minutoInicial >= pausa[1];
  }

  bool realizaTodos(List<ServicoModel> servicos) {
    final idsNecessarios = servicos
        .expand((servico) => servico.idsBasicos)
        .toSet();
    return idsServicos.containsAll(idsNecessarios);
  }
}

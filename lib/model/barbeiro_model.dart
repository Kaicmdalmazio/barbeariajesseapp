import 'servico_model.dart';

class BarbeiroModel {
  final String id;
  final String nome;
  final String especialidade;
  final String telefone;
  final double avaliacao;
  final Set<String> idsServicos;

  const BarbeiroModel({
    required this.id,
    required this.nome,
    required this.especialidade,
    required this.telefone,
    required this.avaliacao,
    required this.idsServicos,
  });

  bool realizaTodos(List<ServicoModel> servicos) {
    final idsNecessarios = servicos
        .expand((servico) => servico.idsBasicos)
        .toSet();
    return idsServicos.containsAll(idsNecessarios);
  }
}

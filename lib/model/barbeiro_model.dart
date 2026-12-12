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
  });

  bool realizaTodos(List<ServicoModel> servicos) {
    final idsNecessarios = servicos
        .expand((servico) => servico.idsBasicos)
        .toSet();
    return idsServicos.containsAll(idsNecessarios);
  }
}

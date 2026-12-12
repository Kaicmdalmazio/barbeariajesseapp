class ServicoModel {
  final String id;
  final String nome;
  final String descricao;
  final double preco;
  final String duracao; // Texto exibido na tela Serviços.
  final int duracaoMinutos; // Tempo usado na reserva.
  final List<String> idsComponentes; // Serviços que formam um combo.
  final String categoria;
  final bool ativo;

  const ServicoModel({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.preco,
    required this.duracao,
    required this.duracaoMinutos,
    this.idsComponentes = const [],
    this.categoria = 'Geral',
    this.ativo = true,
  });

  Set<String> get idsBasicos =>
      idsComponentes.isEmpty ? {id} : idsComponentes.toSet();

  String get precoFormatado =>
      'R\$ ${preco.toStringAsFixed(2).replaceAll('.', ',')}';
}

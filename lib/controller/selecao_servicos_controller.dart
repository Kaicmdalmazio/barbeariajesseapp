import '../model/servico_model.dart';

class SelecaoServicosController {
  final List<ServicoModel> _selecionados = [];

  List<ServicoModel> get selecionados => List.unmodifiable(_selecionados);
  int get quantidade => _selecionados.length;

  bool estaSelecionado(ServicoModel servico) {
    return _selecionados.any((item) => item.id == servico.id);
  }

  double get precoTotal => _selecionados.fold<double>(
        0,
        (total, item) => total + item.preco,
      );

  int get duracaoTotal => _selecionados.fold<int>(
        0,
        (total, item) => total + item.duracaoMinutos,
      );

  // Devolve null quando a operação é válida; caso contrário, uma mensagem.
  String? alternar(ServicoModel servico) {
    if (estaSelecionado(servico)) {
      _selecionados.removeWhere((item) => item.id == servico.id);
      return null;
    }

    for (final atual in _selecionados) {
      final repetidos = atual.idsBasicos.intersection(servico.idsBasicos);
      if (repetidos.isNotEmpty) {
        return 'Não é possível selecionar ${servico.nome} junto com '
            '${atual.nome}: existe um serviço repetido. '
            'Remova uma das opções primeiro.';
      }
    }

    _selecionados.add(servico);
    return null;
  }
}

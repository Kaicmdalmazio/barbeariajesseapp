import '../model/servico_model.dart';

class ServicoController {
  static List<ServicoModel>? _remotos;

  static void usarCatalogoRemoto(List<ServicoModel> servicos) {
    _remotos = List.unmodifiable(servicos);
  }

  static ServicoModel? obterPorId(String id) {
    for (final servico in _remotos ?? listarServicos()) {
      if (servico.id == id) return servico;
    }
    return null;
  }

  // Os mesmos dados serão usados pelo catálogo e pelo agendamento.
  static List<ServicoModel> listarServicos() {
    if (_remotos != null) return _remotos!.where((item) => item.ativo).toList();
    return [
      const ServicoModel(
        id: 'corte',
        nome: 'Corte de Cabelo',
        descricao: 'Corte tradicional ou degradê',
        preco: 35.00,
        duracao: '30 a 40 minutos',
        duracaoMinutos: 40,
      ),
      const ServicoModel(
        id: 'barba',
        nome: 'Barba',
        descricao: 'Modelagem e acabamento',
        preco: 25.00,
        duracao: '20 minutos',
        duracaoMinutos: 20,
      ),
      const ServicoModel(
        id: 'combo_corte_barba',
        nome: 'Corte + Barba',
        descricao: 'Combo completo',
        preco: 55.00,
        duracao: '50 a 60 minutos',
        duracaoMinutos: 60,
        idsComponentes: ['corte', 'barba'],
      ),
      const ServicoModel(
        id: 'sobrancelha',
        nome: 'Sobrancelha',
        descricao: 'Limpeza e acabamento',
        preco: 15.00,
        duracao: '15 minutos',
        duracaoMinutos: 15,
      ),
      const ServicoModel(
        id: 'pigmentacao',
        nome: 'Pigmentação',
        descricao: 'Pigmentação capilar',
        preco: 20.00,
        duracao: '20 minutos',
        duracaoMinutos: 20,
      ),
    ];
  }
}

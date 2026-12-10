import '../model/barbeiro_model.dart';

class BarbeiroController {
  static List<BarbeiroModel>? _remotos;
  static const List<BarbeiroModel> _historicos = [
    BarbeiroModel(
      id: 'carlos',
      nome: 'Carlos Silva',
      especialidade: '',
      telefone: '',
      avaliacao: 0,
      idsServicos: {},
      ativo: false,
    ),
    BarbeiroModel(
      id: 'pedro',
      nome: 'Pedro Santos',
      especialidade: '',
      telefone: '',
      avaliacao: 0,
      idsServicos: {},
      ativo: false,
    ),
    BarbeiroModel(
      id: 'lucas',
      nome: 'Lucas Oliveira',
      especialidade: '',
      telefone: '',
      avaliacao: 0,
      idsServicos: {},
      ativo: false,
    ),
  ];

  static void usarCatalogoRemoto(List<BarbeiroModel> barbeiros) {
    _remotos = List.unmodifiable(barbeiros);
  }

  static BarbeiroModel? obterPorId(String id) {
    for (final barbeiro in _historicos) {
      if (barbeiro.id == id) return barbeiro;
    }
    for (final barbeiro in _remotos ?? listarBarbeiros()) {
      if (barbeiro.id == id) return barbeiro;
    }
    return null;
  }

  static List<BarbeiroModel> listarBarbeiros() {
    if (_remotos != null) return _remotos!.where((item) => item.ativo).toList();
    return [
      const BarbeiroModel(
        id: 'jesse',
        nome: 'Jessé Antônio de Jesus',
        especialidade: 'Todos os serviços',
        telefone: '',
        avaliacao: 0,
        idsServicos: {'corte', 'barba', 'sobrancelha', 'pigmentacao'},
      ),
      const BarbeiroModel(
        id: 'joao_lucas',
        nome: 'João Lucas de Souza',
        especialidade: 'Todos os serviços',
        telefone: '',
        avaliacao: 0,
        idsServicos: {'corte', 'barba', 'sobrancelha', 'pigmentacao'},
      ),
    ];
  }
}

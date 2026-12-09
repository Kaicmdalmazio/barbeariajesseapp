import '../model/barbeiro_model.dart';

class BarbeiroController {
  static List<BarbeiroModel>? _remotos;

  static void usarCatalogoRemoto(List<BarbeiroModel> barbeiros) {
    _remotos = List.unmodifiable(barbeiros);
  }

  static BarbeiroModel? obterPorId(String id) {
    for (final barbeiro in _remotos ?? listarBarbeiros()) {
      if (barbeiro.id == id) return barbeiro;
    }
    return null;
  }

  static List<BarbeiroModel> listarBarbeiros() {
    if (_remotos != null) return _remotos!.where((item) => item.ativo).toList();
    return [
      const BarbeiroModel(
        id: 'carlos',
        nome: 'Carlos Silva',
        especialidade: 'Especialista em degradê e cortes modernos',
        telefone: '5500000000000',
        avaliacao: 4.9,
        // ATENÇÃO: capacidades fictícias. Confirme com a barbearia.
        idsServicos: {'corte', 'barba', 'sobrancelha', 'pigmentacao'},
      ),
      const BarbeiroModel(
        id: 'pedro',
        nome: 'Pedro Santos',
        especialidade: 'Especialista em barba e acabamento',
        telefone: '5500000000000',
        avaliacao: 4.8,
        idsServicos: {'corte', 'barba', 'sobrancelha'},
      ),
      const BarbeiroModel(
        id: 'lucas',
        nome: 'Lucas Oliveira',
        especialidade: 'Especialista em cortes clássicos',
        telefone: '5500000000000',
        avaliacao: 4.9,
        idsServicos: {'corte', 'sobrancelha'},
      ),
    ];
  }
}

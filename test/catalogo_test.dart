import 'package:flutter_test/flutter_test.dart';
import 'package:barbeshop/controller/barbeiro_controller.dart';
import 'package:barbeshop/controller/servico_controller.dart';
import 'package:barbeshop/model/barbeiro_model.dart';
import 'package:barbeshop/model/servico_model.dart';

void main() {
  test('itens inativos saem da seleção e permanecem no histórico', () {
    const servico = ServicoModel(
      id: 'antigo',
      nome: 'Serviço antigo',
      descricao: '',
      preco: 20,
      duracao: '20 minutos',
      duracaoMinutos: 20,
      ativo: false,
    );
    const barbeiro = BarbeiroModel(
      id: 'inativo',
      nome: 'Profissional antigo',
      especialidade: '',
      telefone: '',
      avaliacao: 0,
      idsServicos: {'antigo'},
      ativo: false,
    );

    ServicoController.usarCatalogoRemoto([servico]);
    BarbeiroController.usarCatalogoRemoto([barbeiro]);

    expect(ServicoController.listarServicos(), isEmpty);
    expect(BarbeiroController.listarBarbeiros(), isEmpty);
    expect(ServicoController.obterPorId('antigo'), same(servico));
    expect(BarbeiroController.obterPorId('inativo'), same(barbeiro));
  });
}

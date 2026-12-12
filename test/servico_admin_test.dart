import 'package:barbeshop/service/servico_admin_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('preço em reais e duração geram dados válidos para reserva', () {
    final dados = ServicoAdminService.prepararDados(
      nome: ' Corte ',
      descricao: ' Degradê ',
      preco: '45,50',
      duracao: '30 a 40 minutos',
      duracaoMinutos: '40',
      ativo: true,
    );
    expect(dados['nome'], 'Corte');
    expect(dados['preco'], 45.5);
    expect(dados['duracaoMinutos'], 40);
    expect(dados['idsComponentes'], isEmpty);
  });

  test('duração incompatível com a grade e preço inválido são recusados', () {
    Map<String, Object> dados(String preco, String minutos) =>
        ServicoAdminService.prepararDados(
          nome: 'Corte',
          descricao: '',
          preco: preco,
          duracao: '40 minutos',
          duracaoMinutos: minutos,
          ativo: true,
        );

    expect(() => dados('45,00', '37'), throwsArgumentError);
    expect(() => dados('45,00', '100'), throwsArgumentError);
    expect(() => dados('0', '40'), throwsArgumentError);
    expect(() => dados('45,999', '40'), throwsArgumentError);
  });
}

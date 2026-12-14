import 'package:barbeshop/service/servico_admin_service.dart';
import 'package:barbeshop/service/catalogo_service.dart';
import 'package:barbeshop/controller/selecao_servicos_controller.dart';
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

  test('combo usa componentes, categoria e impede seleção duplicada', () {
    final basico = ServicoAdminService.prepararDados(
      nome: 'Corte',
      descricao: '',
      preco: '45',
      duracao: '40 minutos',
      duracaoMinutos: '40',
      ativo: true,
      categoria: 'Cabelo',
    );
    final barba = ServicoAdminService.prepararDados(
      nome: 'Barba',
      descricao: '',
      preco: '40',
      duracao: '20 minutos',
      duracaoMinutos: '20',
      ativo: true,
      categoria: 'Barba',
    );
    final combo = ServicoAdminService.prepararDados(
      nome: 'Combo teste',
      descricao: '',
      preco: '80',
      duracao: '60 minutos',
      duracaoMinutos: '60',
      ativo: true,
      categoria: 'Combos',
      idsComponentes: ['corte', 'barba'],
    );
    final catalogo = CatalogoService.interpretar(
      servicos: {'corte': basico, 'barba': barba, 'combo': combo},
      barbeiros: {
        'jesse': {
          'nome': 'Jessé',
          'especialidade': '',
          'telefone': '',
          'avaliacao': 0,
          'idsServicos': ['corte', 'barba'],
          'ativo': true,
        },
      },
    );
    final selecao = SelecaoServicosController();
    expect(
      catalogo.barbeiros.single.realizaTodos([catalogo.servicos.last]),
      isTrue,
    );
    expect(selecao.alternar(catalogo.servicos.last), isNull);
    expect(selecao.alternar(catalogo.servicos.first), isNotNull);
    expect(selecao.precoTotal, 80);
    expect(selecao.duracaoTotal, 60);
    expect(catalogo.servicos.last.categoria, 'Combos');
  });
}

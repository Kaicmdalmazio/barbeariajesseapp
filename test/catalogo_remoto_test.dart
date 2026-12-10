import 'package:barbeshop/service/catalogo_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catálogo remoto preserva preço, duração e capacidade do barbeiro', () {
    final catalogo = CatalogoService.interpretar(
      servicos: {
        'corte': {
          'nome': 'Corte',
          'descricao': 'Corte de cabelo',
          'preco': 35,
          'duracao': '40 minutos',
          'duracaoMinutos': 40,
          'idsComponentes': <String>[],
          'ativo': true,
        },
      },
      barbeiros: {
        'jesse': {
          'nome': 'Jessé',
          'especialidade': 'Cortes',
          'telefone': '5500000000000',
          'avaliacao': 0,
          'idsServicos': ['corte'],
          'ativo': true,
        },
      },
    );

    expect(catalogo.servicos.single.preco, 35);
    expect(catalogo.servicos.single.duracaoMinutos, 40);
    expect(catalogo.barbeiros.single.realizaTodos(catalogo.servicos), isTrue);
  });

  test('catálogo remoto incompleto não substitui dados atuais', () {
    expect(
      () => CatalogoService.interpretar(servicos: {}, barbeiros: {}),
      throwsFormatException,
    );
  });
}

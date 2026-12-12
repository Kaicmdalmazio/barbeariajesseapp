import 'dart:convert';
import 'dart:io';

import 'package:barbeshop/service/catalogo_service.dart';
import 'package:barbeshop/controller/barbeiro_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catálogo inicial usa os valores e barbeiros confirmados', () {
    final dados =
        jsonDecode(File('tool/catalogo_inicial.json').readAsStringSync())
            as Map<String, dynamic>;
    Map<String, Map<String, dynamic>> documentos(String colecao) =>
        (dados[colecao] as Map<String, dynamic>).map(
          (id, valor) => MapEntry(id, valor as Map<String, dynamic>),
        );
    final catalogo = CatalogoService.interpretar(
      servicos: documentos('servicos'),
      barbeiros: documentos('barbeiros'),
    );

    expect(
      catalogo.servicos.map((s) => s.preco).toList(),
      containsAll([45, 40, 10, 30]),
    );
    expect(
      catalogo.barbeiros.map((b) => b.nome),
      containsAll(['Jessé Antônio de Jesus', 'João Lucas de Souza']),
    );
    expect(catalogo.barbeiros.every((b) => b.telefone.isEmpty), isTrue);
  });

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

  test('edição remota aparece no contato e inativo sai da seleção', () {
    final catalogo = CatalogoService.interpretar(
      servicos: {
        'corte': {
          'nome': 'Corte',
          'descricao': 'Corte de cabelo',
          'preco': 45,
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
          'descricao': 'Especialista em cortes',
          'telefone': '27999999999',
          'whatsapp': '5527999999999',
          'fotoUrl': 'https://example.com/foto.jpg',
          'avaliacao': 0,
          'idsServicos': ['corte'],
          'ativo': false,
        },
      },
    );
    CatalogoService.aplicar(catalogo);
    expect(catalogo.barbeiros.single.whatsapp, '5527999999999');
    expect(catalogo.barbeiros.single.descricao, 'Especialista em cortes');
    expect(catalogo.barbeiros.single.fotoUrl, 'https://example.com/foto.jpg');
    expect(catalogo.barbeiros.single.ativo, isFalse);
    expect(BarbeiroController.listarBarbeiros(), isEmpty);
    expect(BarbeiroController.obterPorId('jesse')?.nome, 'Jessé');
  });

  test('horário individual do Firestore altera a disponibilidade', () {
    final catalogo = CatalogoService.interpretar(
      servicos: {
        'corte': {
          'nome': 'Corte',
          'descricao': 'Corte de cabelo',
          'preco': 45,
          'duracao': '40 minutos',
          'duracaoMinutos': 40,
          'idsComponentes': <String>[],
          'ativo': true,
        },
      },
      barbeiros: {
        'jesse': {
          'nome': 'Jessé',
          'especialidade': 'Barbeiro',
          'descricao': '',
          'telefone': '',
          'whatsapp': '',
          'fotoUrl': '',
          'avaliacao': 0,
          'idsServicos': ['corte'],
          'ativo': true,
          'horarios': {
            '1': [600, 1080],
          },
          'pausas': {
            '1': [720, 780],
          },
          'folgas': [20261221],
          'bloqueios': {
            '20261214': [18, 19, 20, 21],
          },
        },
      },
    );
    final barbeiro = catalogo.barbeiros.single;
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 10), 40),
      isFalse,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 9), 40),
      isFalse,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 21, 10), 40),
      isFalse,
    );
  });
}

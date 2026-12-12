import 'package:barbeshop/model/barbeiro_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('horário individual respeita expediente, pausa e folga', () {
    const barbeiro = BarbeiroModel(
      id: 'jesse',
      nome: 'Jessé',
      especialidade: '',
      telefone: '',
      avaliacao: 0,
      idsServicos: {'corte'},
      horarios: {
        1: [540, 1080],
        6: [510, 840],
      },
      pausas: {
        1: [720, 780],
      },
      folgas: {20261219},
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 9), 40),
      isTrue,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 8, 30), 40),
      isFalse,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 11, 40), 40),
      isFalse,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 13), 40),
      isTrue,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 15, 9), 40),
      isFalse,
    );
    expect(
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 19, 9), 40),
      isFalse,
    );
  });
}

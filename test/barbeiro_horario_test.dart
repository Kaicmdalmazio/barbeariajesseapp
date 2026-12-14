import 'package:barbeshop/model/barbeiro_model.dart';
import 'package:barbeshop/core/agenda_regras.dart';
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
      bloqueios: {
        20261214: {18, 19, 20, 21, 22, 23},
      },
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
      barbeiro.trabalhaNoHorario(DateTime.utc(2026, 12, 14, 9, 40), 40),
      isFalse,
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

  test('grade começa na abertura individual do barbeiro', () {
    final horarios = AgendaRegras.horariosDisponiveis(
      data: DateTime.utc(2026, 12, 14),
      duracaoMinutos: 40,
      ocupacoes: const [],
      aberturaMinutos: 540,
      agora: DateTime.utc(2026, 12, 13),
    );
    expect(horarios.first, DateTime.utc(2026, 12, 14, 9));
    expect(
      AgendaRegras.horarioLivre(
        inicio: horarios.first,
        duracaoMinutos: 40,
        ocupacoes: const [],
        aberturaMinutos: 540,
        agora: DateTime.utc(2026, 12, 13),
      ),
      isTrue,
    );
  });
}

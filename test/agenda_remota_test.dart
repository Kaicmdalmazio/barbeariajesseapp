import 'package:barbeshop/core/agenda_regras.dart';
import 'package:barbeshop/core/agenda_slots.dart';
import 'package:barbeshop/core/horario_barbearia.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('intervalos sobrepostos compartilham os mesmos slots', () {
    final corte = AgendaSlots.doHorario(DateTime(2026, 12, 16, 9, 10), 40);
    final barba = AgendaSlots.doHorario(DateTime(2026, 12, 16, 9, 30), 20);
    final proximo = AgendaSlots.doHorario(DateTime(2026, 12, 16, 9, 50), 40);

    expect(corte, hasLength(8));
    expect(AgendaSlots.livres(corte, barba), isFalse);
    expect(AgendaSlots.livres(corte, proximo), isTrue);
    expect(AgendaSlots.livres(<int>[], barba), isTrue);
  });

  test('grade de cinco minutos acompanha o funcionamento', () {
    final inicio = DateTime(2026, 12, 16, 8, 30);
    expect(AgendaSlots.doHorario(inicio, 15), [0, 1, 2]);
    expect(
      AgendaRegras.horarioLivre(
        inicio: inicio,
        duracaoMinutos: 15,
        ocupacoes: const [],
        agora: DateTime(2026, 12, 15),
      ),
      isTrue,
    );
    expect(
      () => AgendaSlots.doHorario(DateTime(2026, 12, 16, 8, 32), 15),
      throwsArgumentError,
    );
  });

  test('horário da barbearia não depende do fuso do aparelho', () {
    final data = HorarioBarbearia.data(DateTime(2027, 1, 6));
    final opcoes = AgendaRegras.horariosDisponiveis(
      data: data,
      duracaoMinutos: 40,
      ocupacoes: const [],
      agora: HorarioBarbearia.horario(DateTime.utc(2027, 1, 5, 12)),
    );
    expect(opcoes.first, DateTime.utc(2027, 1, 6, 8, 30));
    expect(
      HorarioBarbearia.instante(opcoes.first),
      DateTime.utc(2027, 1, 6, 11, 30),
    );
    expect(
      HorarioBarbearia.horario(DateTime.utc(2027, 1, 6, 11, 30)),
      opcoes.first,
    );
    expect(
      () => HorarioBarbearia.instante(DateTime(2027, 1, 6, 8, 30)),
      throwsArgumentError,
    );
  });
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:barbeshop/controller/barbeiro_controller.dart';
import 'package:barbeshop/controller/selecao_servicos_controller.dart';
import 'package:barbeshop/controller/servico_controller.dart';
import 'package:barbeshop/service/agenda_service.dart';

void main() {
  test('corte e barba separados somam preço e duração atuais', () {
    final servicos = ServicoController.listarServicos();
    final corte = servicos.firstWhere((item) => item.id == 'corte');
    final barba = servicos.firstWhere((item) => item.id == 'barba');
    final sobrancelha = servicos.firstWhere((item) => item.id == 'sobrancelha');
    final selecao = SelecaoServicosController();

    expect(servicos.any((item) => item.id == 'combo_corte_barba'), isFalse);
    expect(selecao.alternar(corte), isNull);
    expect(selecao.alternar(barba), isNull);
    expect(selecao.alternar(sobrancelha), isNull);
    expect(selecao.precoTotal, 95);
    expect(selecao.duracaoTotal, 75);
    expect(BarbeiroController.listarBarbeiros(), hasLength(2));
    expect(
      BarbeiroController.listarBarbeiros().every(
        (barbeiro) => barbeiro.realizaTodos(selecao.selecionados),
      ),
      isTrue,
    );
  });

  test('reserva conflitante é rejeitada e cancelamento libera horário', () {
    final barbeiro = BarbeiroController.listarBarbeiros().first;
    final servico = ServicoController.listarServicos().firstWhere(
      (item) => item.id == 'corte',
    );
    final barba = ServicoController.listarServicos().firstWhere(
      (item) => item.id == 'barba',
    );
    var dia = DateTime.now().add(const Duration(days: 7));
    while (dia.weekday == DateTime.sunday) {
      dia = dia.add(const Duration(days: 1));
    }
    final inicio = DateTime(dia.year, dia.month, dia.day, 9, 50);

    final primeira = AgendaService.confirmar(
      barbeiro: barbeiro,
      servicos: [servico],
      inicio: inicio,
    );
    expect(primeira, isNotNull);
    expect(
      AgendaService.confirmar(
        barbeiro: barbeiro,
        servicos: [barba],
        inicio: inicio.add(const Duration(minutes: 20)),
      ),
      isNull,
    );
    expect(AgendaService.cancelar(primeira!.id), isTrue);
    expect(
      AgendaService.confirmar(
        barbeiro: barbeiro,
        servicos: [servico],
        inicio: inicio,
      ),
      isNotNull,
    );
  });

  test('opções começam conforme a duração total do atendimento', () {
    final barbeiro = BarbeiroController.listarBarbeiros().first;
    var dia = DateTime.now().add(const Duration(days: 14));
    while (dia.weekday == DateTime.sunday) {
      dia = dia.add(const Duration(days: 1));
    }

    final corte = AgendaService.horariosDisponiveis(
      data: dia,
      barbeiroId: barbeiro.id,
      duracaoMinutos: 40,
    );
    final barba = AgendaService.horariosDisponiveis(
      data: dia,
      barbeiroId: barbeiro.id,
      duracaoMinutos: 20,
    );

    expect(corte.take(3).map((hora) => [hora.hour, hora.minute]), [
      [8, 30],
      [9, 10],
      [9, 50],
    ]);
    expect(barba.take(3).map((hora) => [hora.hour, hora.minute]), [
      [8, 30],
      [8, 50],
      [9, 10],
    ]);
    expect(
      AgendaService.confirmar(
        barbeiro: barbeiro,
        servicos: [ServicoController.listarServicos().first],
        inicio: DateTime(dia.year, dia.month, dia.day, 9, 15),
      ),
      isNull,
    );
  });

  test('agenda respeita o fechamento de dias úteis e sábado', () {
    final barbeiroId = BarbeiroController.listarBarbeiros().first.id;
    final hoje = DateTime.now().add(const Duration(days: 14));
    final segunda = hoje.add(
      Duration(days: (DateTime.monday - hoje.weekday + 7) % 7),
    );
    final sabado = hoje.add(
      Duration(days: (DateTime.saturday - hoje.weekday + 7) % 7),
    );
    final domingo = hoje.add(
      Duration(days: (DateTime.sunday - hoje.weekday + 7) % 7),
    );

    final diasUteis = AgendaService.horariosDisponiveis(
      data: segunda,
      barbeiroId: barbeiroId,
      duracaoMinutos: 40,
    );
    final fimDeSemana = AgendaService.horariosDisponiveis(
      data: sabado,
      barbeiroId: barbeiroId,
      duracaoMinutos: 40,
    );

    expect([diasUteis.first.hour, diasUteis.first.minute], [8, 30]);
    expect([fimDeSemana.first.hour, fimDeSemana.first.minute], [8, 30]);
    expect(
      diasUteis.last
          .add(const Duration(minutes: 40))
          .isAfter(DateTime(segunda.year, segunda.month, segunda.day, 19)),
      isFalse,
    );
    expect(
      fimDeSemana.last
          .add(const Duration(minutes: 40))
          .isAfter(DateTime(sabado.year, sabado.month, sabado.day, 14)),
      isFalse,
    );
    expect(
      AgendaService.horariosDisponiveis(
        data: domingo,
        barbeiroId: barbeiroId,
        duracaoMinutos: 40,
      ),
      isEmpty,
    );
  });

  test('reserva de outra conta fica oculta e não pode ser cancelada', () async {
    final barbeiro = BarbeiroController.listarBarbeiros().first;
    final servico = ServicoController.listarServicos().first;
    final inicio = DateTime.now().add(const Duration(days: 7));
    final registro = {
      'id': 'reserva-outra-conta',
      'clienteId': 'cliente-de-outra-conta',
      'barbeiroId': barbeiro.id,
      'servicoIds': [servico.id],
      'inicio': inicio.toIso8601String(),
      'fim': inicio.add(const Duration(minutes: 30)).toIso8601String(),
      'precoTotal': servico.preco,
      'cancelado': false,
    };
    SharedPreferences.setMockInitialValues({
      'agendamentos_v1': jsonEncode([registro]),
    });

    await AgendaService.inicializar();

    expect(AgendaService.listarReservas(), isEmpty);
    expect(AgendaService.cancelar('reserva-outra-conta'), isFalse);
  });

  test(
    'reserva antiga com combo e barbeiro fictício mantém histórico',
    () async {
      final inicio = DateTime.now().subtract(const Duration(days: 2));
      SharedPreferences.setMockInitialValues({
        'agendamentos_v1': jsonEncode([
          {
            'id': 'reserva-antiga',
            'barbeiroId': 'carlos',
            'servicoIds': ['combo_corte_barba'],
            'inicio': inicio.toIso8601String(),
            'fim': inicio.add(const Duration(minutes: 60)).toIso8601String(),
            'precoTotal': 55,
            'cancelado': false,
          },
        ]),
      });

      await AgendaService.inicializar();

      final antiga = AgendaService.listarReservas().single;
      expect(antiga.barbeiro.nome, 'Carlos Silva');
      expect(antiga.servicos.single.id, 'combo_corte_barba');
      expect(antiga.precoTotal, 55);
      expect(BarbeiroController.listarBarbeiros().length, 2);
    },
  );
}

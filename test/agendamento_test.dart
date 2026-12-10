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
    final servico = ServicoController.listarServicos().first;
    var dia = DateTime.now().add(const Duration(days: 7));
    while (dia.weekday == DateTime.sunday) {
      dia = dia.add(const Duration(days: 1));
    }
    final inicio = DateTime(dia.year, dia.month, dia.day, 10);

    final primeira = AgendaService.confirmar(
      barbeiro: barbeiro,
      servicos: [servico],
      inicio: inicio,
    );
    expect(primeira, isNotNull);
    expect(
      AgendaService.confirmar(
        barbeiro: barbeiro,
        servicos: [servico],
        inicio: inicio.add(const Duration(minutes: 15)),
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

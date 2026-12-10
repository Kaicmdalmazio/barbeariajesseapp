import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:barbeshop/controller/barbeiro_controller.dart';
import 'package:barbeshop/controller/selecao_servicos_controller.dart';
import 'package:barbeshop/controller/servico_controller.dart';
import 'package:barbeshop/service/agenda_service.dart';

void main() {
  test('combo impede serviço duplicado e calcula preço e duração', () {
    final servicos = ServicoController.listarServicos();
    final combo = servicos.firstWhere((item) => item.id == 'combo_corte_barba');
    final corte = servicos.firstWhere((item) => item.id == 'corte');
    final sobrancelha = servicos.firstWhere((item) => item.id == 'sobrancelha');
    final selecao = SelecaoServicosController();

    expect(selecao.alternar(combo), isNull);
    expect(selecao.alternar(corte), isNotNull);
    expect(selecao.alternar(sobrancelha), isNull);
    expect(selecao.precoTotal, 70);
    expect(selecao.duracaoTotal, 75);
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
}

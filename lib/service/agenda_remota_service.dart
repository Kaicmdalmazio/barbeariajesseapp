import 'package:supabase_flutter/supabase_flutter.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'agenda_service.dart';

class AgendaRemotaService {
  static SupabaseClient get _client => Supabase.instance.client;

  static AgendamentoModel _converter(Map<String, dynamic> dados) {
    final barbeiro = BarbeiroController.obterPorId(dados['barbeiro_id'] as String);
    if (barbeiro == null) throw StateError('Barbeiro não encontrado no catálogo');
    final ids = (dados['servico_ids'] as List<dynamic>).cast<String>();
    final servicos = ids
        .map(ServicoController.obterPorId)
        .whereType<ServicoModel>()
        .toList();
    return AgendamentoModel(
      id: dados['id'] as String,
      barbeiro: barbeiro,
      servicos: servicos,
      inicio: DateTime.parse(dados['inicio'] as String).toLocal(),
      fim: DateTime.parse(dados['fim'] as String).toLocal(),
      precoTotal: (dados['preco_total'] as num).toDouble(),
      status: dados['status'] == 'cancelado'
          ? StatusAgendamento.cancelado
          : StatusAgendamento.confirmado,
    );
  }

  static Future<List<AgendamentoModel>> minhasReservas() async {
    final dados = await _client
        .from('agendamentos')
        .select()
        .order('inicio', ascending: false);
    return dados.map((item) => _converter(item)).toList();
  }

  static Future<List<DateTime>> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) async {
    final candidatos = AgendaService.horariosDisponiveis(
      data: data,
      barbeiroId: barbeiroId,
      duracaoMinutos: duracaoMinutos,
    );
    final dia = '${data.year.toString().padLeft(4, '0')}-'
        '${data.month.toString().padLeft(2, '0')}-'
        '${data.day.toString().padLeft(2, '0')}';
    final dados = await _client.rpc('listar_ocupacao', params: {
      'p_barbeiro_id': barbeiroId,
      'p_dia': dia,
    }) as List<dynamic>;
    final ocupados = dados.cast<Map<String, dynamic>>().map((item) => (
      DateTime.parse(item['inicio'] as String).toLocal(),
      DateTime.parse(item['fim'] as String).toLocal(),
    ));
    return candidatos.where((inicio) {
      final fim = inicio.add(Duration(minutes: duracaoMinutos));
      return !ocupados.any((intervalo) =>
          inicio.isBefore(intervalo.$2) && fim.isAfter(intervalo.$1));
    }).toList();
  }

  static Future<AgendamentoModel> confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) async {
    final dados = await _client.rpc('criar_agendamento', params: {
      'p_barbeiro_id': barbeiro.id,
      'p_servico_ids': servicos.map((item) => item.id).toList(),
      'p_inicio': inicio.toUtc().toIso8601String(),
    }) as Map<String, dynamic>;
    return _converter(dados);
  }

  static Future<bool> cancelar(String id) async {
    return await _client.rpc('cancelar_agendamento', params: {
      'p_id': id,
    }) as bool;
  }
}

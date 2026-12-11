import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'agenda_remota_service.dart';
import 'agenda_service.dart';
import 'auth_service.dart';

/// Ponto único usado pelas telas. A agenda remota só é ativada depois que as
/// regras de escrita forem publicadas e verificadas no projeto Firebase.
class AgendaAppService {
  static const _agendaRemotaLiberada = bool.fromEnvironment('AGENDA_REMOTA');
  static bool get remotaAtiva =>
      _agendaRemotaLiberada && AuthService.configurado;

  static Future<List<DateTime>> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) async {
    if (remotaAtiva) {
      return AgendaRemotaService.horariosDisponiveis(
        data: data,
        barbeiroId: barbeiroId,
        duracaoMinutos: duracaoMinutos,
      );
    }
    return AgendaService.horariosDisponiveis(
      data: data,
      barbeiroId: barbeiroId,
      duracaoMinutos: duracaoMinutos,
    );
  }

  static Future<AgendamentoModel?> confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) async {
    if (remotaAtiva) {
      return AgendaRemotaService.confirmar(
        barbeiro: barbeiro,
        servicos: servicos,
        inicio: inicio,
      );
    }
    return AgendaService.confirmar(
      barbeiro: barbeiro,
      servicos: servicos,
      inicio: inicio,
    );
  }

  static Future<List<AgendamentoModel>> listarReservas() async {
    if (remotaAtiva) return AgendaRemotaService.listarReservas();
    return AgendaService.listarReservas();
  }

  static Future<bool> cancelar(String id) async {
    if (remotaAtiva) return AgendaRemotaService.cancelar(id);
    return AgendaService.cancelar(id);
  }
}

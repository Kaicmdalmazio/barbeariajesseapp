import '../model/agendamento_model.dart';
import '../controller/barbeiro_controller.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'agenda_remota_service.dart';
import 'agenda_service.dart';
import 'auth_service.dart';

/// Ponto único usado pelas telas. No Android, a agenda compartilhada usa o
/// Firestore; a demonstração local pode ser ligada por dart-define.
class AgendaAppService {
  static const _agendaRemotaLiberada = bool.fromEnvironment(
    'AGENDA_REMOTA',
    defaultValue: true,
  );
  static bool get remotaAtiva =>
      _agendaRemotaLiberada && AuthService.configurado;

  static Future<List<DateTime>> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) async {
    final barbeiro = BarbeiroController.obterPorId(barbeiroId);
    if (barbeiro == null || !barbeiro.ativo) return [];
    final horarios = remotaAtiva
        ? await AgendaRemotaService.horariosDisponiveis(
            data: data,
            barbeiroId: barbeiroId,
            duracaoMinutos: duracaoMinutos,
          )
        : AgendaService.horariosDisponiveis(
            data: data,
            barbeiroId: barbeiroId,
            duracaoMinutos: duracaoMinutos,
          );
    return horarios
        .where((inicio) => barbeiro.trabalhaNoHorario(inicio, duracaoMinutos))
        .toList();
  }

  static Future<AgendamentoModel?> confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) async {
    if (!barbeiro.trabalhaNoHorario(
      inicio,
      servicos.fold<int>(0, (total, servico) => total + servico.duracaoMinutos),
    )) {
      return null;
    }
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

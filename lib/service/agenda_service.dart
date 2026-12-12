import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/agenda_regras.dart';
import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'auth_service.dart';

class AgendaService {
  static final List<AgendamentoModel> _reservas = [];
  static SharedPreferences? _preferencias;
  static const _chave = 'agendamentos_v1';

  static Future<void> inicializar() async {
    _preferencias = await SharedPreferences.getInstance();
    _reservas.clear();
    final dados = _preferencias?.getString(_chave);
    if (dados == null) return;
    try {
      for (final item in jsonDecode(dados) as List<dynamic>) {
        final registro = item as Map<String, dynamic>;
        final barbeiro = BarbeiroController.obterPorId(
          registro['barbeiroId'] as String,
        );
        final selecionados = (registro['servicoIds'] as List<dynamic>)
            .map((id) => ServicoController.obterPorId(id as String))
            .whereType<ServicoModel>()
            .toList();
        if (barbeiro == null || selecionados.isEmpty) continue;
        _reservas.add(
          AgendamentoModel(
            id: registro['id'] as String,
            clienteId: registro['clienteId'] as String?,
            barbeiro: barbeiro,
            servicos: selecionados,
            inicio: DateTime.parse(registro['inicio'] as String),
            fim: DateTime.parse(registro['fim'] as String),
            precoTotal: (registro['precoTotal'] as num).toDouble(),
            status: registro['cancelado'] == true
                ? StatusAgendamento.cancelado
                : StatusAgendamento.confirmado,
          ),
        );
      }
    } catch (_) {
      _reservas.clear();
    }
  }

  static Future<void> _salvar() async {
    final dados = _reservas
        .map(
          (reserva) => {
            'id': reserva.id,
            'clienteId': reserva.clienteId,
            'barbeiroId': reserva.barbeiro.id,
            'servicoIds': reserva.servicos
                .map((servico) => servico.id)
                .toList(),
            'inicio': reserva.inicio.toIso8601String(),
            'fim': reserva.fim.toIso8601String(),
            'precoTotal': reserva.precoTotal,
            'cancelado': reserva.estaCancelado,
          },
        )
        .toList();
    await _preferencias?.setString(_chave, jsonEncode(dados));
  }

  static List<AgendamentoModel> listarReservas() {
    final clienteId = AuthService.usuario?.uid;
    return List<AgendamentoModel>.unmodifiable(
      _reservas.where((reserva) => reserva.clienteId == clienteId),
    );
  }

  // Cancela SOMENTE uma reserva futura e confirmada.
  // A reserva fica registrada no histórico, mas libera o horário.
  static bool cancelar(String id) {
    final indice = _reservas.indexWhere((reserva) => reserva.id == id);
    if (indice < 0) return false;

    final reserva = _reservas[indice];
    if (reserva.clienteId != AuthService.usuario?.uid ||
        reserva.estaCancelado ||
        !reserva.inicio.isAfter(DateTime.now())) {
      return false;
    }

    _reservas[indice] = reserva.comStatus(StatusAgendamento.cancelado);
    _salvar();
    return true;
  }

  static Iterable<IntervaloOcupado> _ocupacoes(String barbeiroId) => _reservas
      .where(
        (reserva) =>
            reserva.barbeiro.id == barbeiroId && !reserva.estaCancelado,
      )
      .map((reserva) => IntervaloOcupado(reserva.inicio, reserva.fim));

  // O intervalo entre opções acompanha a duração dos serviços escolhidos.
  static List<DateTime> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) {
    final abertura =
        BarbeiroController.obterPorId(barbeiroId)?.horarios[data.weekday]?[0] ??
        510;
    return AgendaRegras.horariosDisponiveis(
      data: data,
      duracaoMinutos: duracaoMinutos,
      ocupacoes: _ocupacoes(barbeiroId),
      aberturaMinutos: abertura,
    );
  }

  // Verifica novamente no momento da confirmação para não sobrepor reservas.
  // Retorna null se o horário já não estiver disponível.
  static AgendamentoModel? confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) {
    if (servicos.isEmpty || !barbeiro.realizaTodos(servicos)) {
      return null;
    }

    final minutos = servicos.fold<int>(
      0,
      (total, servico) => total + servico.duracaoMinutos,
    );

    if (!barbeiro.trabalhaNoHorario(inicio, minutos)) return null;

    if (!AgendaRegras.horarioLivre(
      inicio: inicio,
      duracaoMinutos: minutos,
      ocupacoes: _ocupacoes(barbeiro.id),
      aberturaMinutos: barbeiro.horarios[inicio.weekday]?[0] ?? 510,
    )) {
      return null;
    }

    final preco = servicos.fold<double>(
      0,
      (total, servico) => total + servico.preco,
    );

    final reserva = AgendamentoModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      clienteId: AuthService.usuario?.uid,
      barbeiro: barbeiro,
      servicos: servicos,
      inicio: inicio,
      fim: inicio.add(Duration(minutes: minutos)),
      precoTotal: preco,
    );

    _reservas.add(reserva);
    _salvar();
    return reserva;
  }
}

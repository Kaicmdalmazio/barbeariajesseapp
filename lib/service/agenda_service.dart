import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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
    final barbeiros = {
      for (final barbeiro in BarbeiroController.listarBarbeiros())
        barbeiro.id: barbeiro,
    };
    final servicos = {
      for (final servico in ServicoController.listarServicos())
        servico.id: servico,
    };
    try {
      for (final item in jsonDecode(dados) as List<dynamic>) {
        final registro = item as Map<String, dynamic>;
        final barbeiro = barbeiros[registro['barbeiroId']];
        final selecionados = (registro['servicoIds'] as List<dynamic>)
            .map((id) => servicos[id])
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

  // Horários de EXEMPLO, ainda não confirmados com a barbearia:
  // segunda a sexta 09:00-18:00; sábado 09:00-14:00; domingo fechado.
  static DateTime? _fechamento(DateTime dia) {
    if (dia.weekday == DateTime.sunday) return null;
    final hora = dia.weekday == DateTime.saturday ? 14 : 18;
    return DateTime(dia.year, dia.month, dia.day, hora);
  }

  static DateTime _abertura(DateTime dia) {
    return DateTime(dia.year, dia.month, dia.day, 9);
  }

  // A coincidência ocorre quando os intervalos se sobrepõem:
  // novo início < fim existente E novo fim > início existente.
  static bool _temConflito({
    required String barbeiroId,
    required DateTime inicio,
    required DateTime fim,
  }) {
    return _reservas.any((reserva) {
      return !reserva.estaCancelado &&
          reserva.barbeiro.id == barbeiroId &&
          inicio.isBefore(reserva.fim) &&
          fim.isAfter(reserva.inicio);
    });
  }

  static bool _horarioLivre({
    required String barbeiroId,
    required DateTime inicio,
    required int duracaoMinutos,
  }) {
    if (duracaoMinutos <= 0) return false;

    final fechamento = _fechamento(inicio);
    if (fechamento == null) return false;

    final fim = inicio.add(Duration(minutes: duracaoMinutos));
    final agora = DateTime.now();

    // Não aceita passado, horários antes da abertura ou depois do fechamento.
    if (!inicio.isAfter(agora) ||
        inicio.isBefore(_abertura(inicio)) ||
        fim.isAfter(fechamento)) {
      return false;
    }

    return !_temConflito(barbeiroId: barbeiroId, inicio: inicio, fim: fim);
  }

  // Gera horários de 15 em 15 minutos, respeitando a duração total.
  static List<DateTime> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) {
    final fechamento = _fechamento(data);
    if (fechamento == null || duracaoMinutos <= 0) return [];

    final horarios = <DateTime>[];
    var inicio = _abertura(data);

    while (!inicio.add(Duration(minutes: duracaoMinutos)).isAfter(fechamento)) {
      if (_horarioLivre(
        barbeiroId: barbeiroId,
        inicio: inicio,
        duracaoMinutos: duracaoMinutos,
      )) {
        horarios.add(inicio);
      }
      inicio = inicio.add(const Duration(minutes: 15));
    }

    return horarios;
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

    // Apenas inícios nos intervalos de 15 minutos oferecidos ao usuário.
    if (inicio.minute % 15 != 0 || inicio.second != 0) return null;

    if (!_horarioLivre(
      barbeiroId: barbeiro.id,
      inicio: inicio,
      duracaoMinutos: minutos,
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

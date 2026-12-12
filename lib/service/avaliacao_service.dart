import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/horario_barbearia.dart';
import '../model/agendamento_model.dart';
import 'agenda_app_service.dart';
import 'agenda_service.dart';
import 'auth_service.dart';

class AvaliacaoService {
  static const _chave = 'avaliacoes_v1';
  static SharedPreferences? _preferencias;
  static final Map<String, int> _notasPorReserva = {};
  static List<AgendamentoModel> _reservasRemotas = [];
  static String? _reservasDoUsuario;

  static Future<void> atualizarReservas() async {
    if (!AgendaAppService.remotaAtiva) return;
    final usuarioId = AuthService.usuario?.uid;
    _reservasRemotas = [];
    _reservasDoUsuario = null;
    final reservas = await AgendaAppService.listarReservas();
    if (usuarioId == AuthService.usuario?.uid) {
      _reservasRemotas = reservas;
      _reservasDoUsuario = usuarioId;
    }
  }

  static List<AgendamentoModel> _reservasParaAvaliacao() =>
      AgendaAppService.remotaAtiva
      ? (_reservasDoUsuario == AuthService.usuario?.uid ? _reservasRemotas : [])
      : AgendaService.listarReservas();

  static Future<void> inicializar() async {
    _preferencias = await SharedPreferences.getInstance();
    final dados = _preferencias?.getString(_chave);
    if (dados == null) return;
    try {
      final salvas = jsonDecode(dados) as Map<String, dynamic>;
      for (final entrada in salvas.entries) {
        final nota = entrada.value;
        if (nota is int && nota >= 1 && nota <= 5) {
          _notasPorReserva[entrada.key] = nota;
        }
      }
    } catch (_) {
      _notasPorReserva.clear();
    }
  }

  static AgendamentoModel? reservaPendente(String barbeiroId) {
    final agora = AgendaAppService.remotaAtiva
        ? HorarioBarbearia.agora()
        : DateTime.now();
    for (final reserva in _reservasParaAvaliacao().reversed) {
      if (reserva.barbeiro.id == barbeiroId &&
          !reserva.estaCancelado &&
          !reserva.fim.isAfter(agora) &&
          !_notasPorReserva.containsKey(reserva.id)) {
        return reserva;
      }
    }
    return null;
  }

  static double? media(String barbeiroId) {
    final ids = _reservasParaAvaliacao()
        .where((reserva) => reserva.barbeiro.id == barbeiroId)
        .map((reserva) => reserva.id)
        .toSet();
    final notas = ids
        .map((id) => _notasPorReserva[id])
        .whereType<int>()
        .toList();
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a + b) / notas.length;
  }

  static Future<bool> registrar(AgendamentoModel reserva, int nota) async {
    final agora = AgendaAppService.remotaAtiva
        ? HorarioBarbearia.agora()
        : DateTime.now();
    if (nota < 1 ||
        nota > 5 ||
        reserva.estaCancelado ||
        reserva.fim.isAfter(agora) ||
        _notasPorReserva.containsKey(reserva.id)) {
      return false;
    }
    _notasPorReserva[reserva.id] = nota;
    try {
      final salva =
          await _preferencias?.setString(
            _chave,
            jsonEncode(_notasPorReserva),
          ) ??
          false;
      if (salva) return true;
    } catch (_) {
      // Permite uma nova tentativa se o armazenamento local falhar.
    }
    _notasPorReserva.remove(reserva.id);
    return false;
  }
}

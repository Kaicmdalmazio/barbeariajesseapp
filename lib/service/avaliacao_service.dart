import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/agendamento_model.dart';
import 'agenda_service.dart';

class AvaliacaoService {
  static const _chave = 'avaliacoes_v1';
  static SharedPreferences? _preferencias;
  static final Map<String, int> _notasPorReserva = {};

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
    final agora = DateTime.now();
    for (final reserva in AgendaService.listarReservas().reversed) {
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
    final ids = AgendaService.listarReservas()
        .where((reserva) => reserva.barbeiro.id == barbeiroId)
        .map((reserva) => reserva.id)
        .toSet();
    final notas = ids.map((id) => _notasPorReserva[id]).whereType<int>().toList();
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a + b) / notas.length;
  }

  static Future<bool> registrar(AgendamentoModel reserva, int nota) async {
    if (nota < 1 || nota > 5 ||
        reserva.estaCancelado ||
        reserva.fim.isAfter(DateTime.now()) ||
        _notasPorReserva.containsKey(reserva.id)) {
      return false;
    }
    _notasPorReserva[reserva.id] = nota;
    try {
      final salva = await _preferencias?.setString(
        _chave,
        jsonEncode(_notasPorReserva),
      ) ?? false;
      if (salva) return true;
    } catch (_) {
      // Permite uma nova tentativa se o armazenamento local falhar.
    }
    _notasPorReserva.remove(reserva.id);
    return false;
  }
}

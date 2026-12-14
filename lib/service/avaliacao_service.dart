import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  static final Map<String, List<int>> _notasPorBarbeiro = {};
  static List<AgendamentoModel> _reservasRemotas = [];
  static String? _reservasDoUsuario;

  static Future<void> atualizarReservas() async {
    if (!AgendaAppService.remotaAtiva) return;
    final usuarioId = AuthService.usuario?.uid;
    _reservasRemotas = [];
    _reservasDoUsuario = null;
    final reservas = await AgendaAppService.listarReservas();
    final avaliacoes = await FirebaseFirestore.instance
        .collection('avaliacoes')
        .get(const GetOptions(source: Source.server));
    if (usuarioId == AuthService.usuario?.uid) {
      _reservasRemotas = reservas;
      _reservasDoUsuario = usuarioId;
      _notasPorReserva.clear();
      _notasPorBarbeiro.clear();
      for (final documento in avaliacoes.docs) {
        final dados = documento.data();
        final nota = dados['nota'];
        final barbeiroId = dados['barbeiroId'];
        if (nota is int && nota >= 1 && nota <= 5 && barbeiroId is String) {
          _notasPorReserva[documento.id] = nota;
          _notasPorBarbeiro.putIfAbsent(barbeiroId, () => []).add(nota);
        }
      }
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
          (!AgendaAppService.remotaAtiva ||
              reserva.status == StatusAgendamento.concluido) &&
          !reserva.fim.isAfter(agora) &&
          !_notasPorReserva.containsKey(reserva.id)) {
        return reserva;
      }
    }
    return null;
  }

  static double? media(String barbeiroId) {
    if (AgendaAppService.remotaAtiva) {
      final notas = _notasPorBarbeiro[barbeiroId] ?? const <int>[];
      return notas.isEmpty
          ? null
          : notas.reduce((a, b) => a + b) / notas.length;
    }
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
        (AgendaAppService.remotaAtiva &&
            reserva.status != StatusAgendamento.concluido) ||
        reserva.fim.isAfter(agora) ||
        _notasPorReserva.containsKey(reserva.id)) {
      return false;
    }
    if (AgendaAppService.remotaAtiva) {
      final clienteId = AuthService.usuario?.uid;
      if (clienteId == null || reserva.clienteId != clienteId) return false;
      await FirebaseFirestore.instance
          .collection('avaliacoes')
          .doc(reserva.id)
          .set({
            'clienteId': clienteId,
            'barbeiroId': reserva.barbeiro.id,
            'nota': nota,
            'criadoEm': FieldValue.serverTimestamp(),
          });
      _notasPorReserva[reserva.id] = nota;
      _notasPorBarbeiro.putIfAbsent(reserva.barbeiro.id, () => []).add(nota);
      return true;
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

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/horario_barbearia.dart';
import 'auth_service.dart';

class ProximoAtendimento {
  final String barbeiroId;
  final DateTime inicio;

  const ProximoAtendimento(this.barbeiroId, this.inicio);
}

class ResumoAdmin {
  final int agendamentosHoje;
  final int confirmados;
  final int cancelados;
  final int barbeirosAtivos;
  final List<ProximoAtendimento> proximos;

  const ResumoAdmin({
    required this.agendamentosHoje,
    required this.confirmados,
    required this.cancelados,
    required this.barbeirosAtivos,
    required this.proximos,
  });
}

class AdminService {
  static Future<ResumoAdmin> resumo() async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
    final resultados = await Future.wait([
      FirebaseFirestore.instance
          .collection('reservas')
          .get(const GetOptions(source: Source.server)),
      FirebaseFirestore.instance
          .collection('barbeiros')
          .get(const GetOptions(source: Source.server)),
    ]);
    final reservas = resultados[0].docs.map((doc) => doc.data());
    final barbeiros = resultados[1].docs.map((doc) => doc.data());
    return calcularResumo(reservas, barbeiros, HorarioBarbearia.agora());
  }

  static ResumoAdmin calcularResumo(
    Iterable<Map<String, dynamic>> reservas,
    Iterable<Map<String, dynamic>> barbeiros,
    DateTime agora,
  ) {
    var hoje = 0;
    var confirmados = 0;
    var cancelados = 0;
    final proximos = <ProximoAtendimento>[];
    for (final reserva in reservas) {
      final status = reserva['status'];
      final inicioBruto = reserva['inicio'];
      if (inicioBruto is! Timestamp) continue;
      final inicio = HorarioBarbearia.horario(inicioBruto.toDate());
      if (status == 'cancelado') {
        cancelados++;
      } else if (status == 'confirmado') {
        confirmados++;
        if (inicio.year == agora.year &&
            inicio.month == agora.month &&
            inicio.day == agora.day) {
          hoje++;
        }
        if (!inicio.isBefore(agora) && reserva['barbeiroId'] is String) {
          proximos.add(
            ProximoAtendimento(reserva['barbeiroId'] as String, inicio),
          );
        }
      }
    }
    proximos.sort((a, b) => a.inicio.compareTo(b.inicio));
    return ResumoAdmin(
      agendamentosHoje: hoje,
      confirmados: confirmados,
      cancelados: cancelados,
      barbeirosAtivos: barbeiros
          .where((dados) => dados['ativo'] == true)
          .length,
      proximos: proximos.take(5).toList(),
    );
  }
}

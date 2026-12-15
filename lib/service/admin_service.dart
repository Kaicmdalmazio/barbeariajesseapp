import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/horario_barbearia.dart';
import 'agenda_remota_service.dart';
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
  static Future<List<ReservaAdmin>> listarReservas() async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
    final banco = FirebaseFirestore.instance;
    final retrato = await banco
        .collection('reservas')
        .get(const GetOptions(source: Source.server));
    final ids = retrato.docs
        .map((doc) => doc.data()['clienteId'])
        .whereType<String>()
        .toSet();
    final perfis = <String, Map<String, dynamic>>{};
    await Future.wait(
      ids.map((id) async {
        try {
          final perfil = await banco
              .collection('perfis')
              .doc(id)
              .get(const GetOptions(source: Source.server));
          if (perfil.data() != null) perfis[id] = perfil.data()!;
        } on FirebaseException catch (erro) {
          // As reservas ainda podem ser gerenciadas se a leitura de perfis
          // estiver bloqueada pelas regras publicadas no Firebase.
          if (erro.code != 'permission-denied') rethrow;
        }
      }),
    );
    final lista = retrato.docs
        .map(
          (doc) => ReservaAdmin(
            id: doc.id,
            dados: doc.data(),
            perfil: perfis[doc.data()['clienteId']] ?? const {},
          ),
        )
        .toList();
    lista.sort((a, b) => b.inicio.compareTo(a.inicio));
    return lista;
  }

  static Future<bool> cancelarReserva(String id) =>
      AgendaRemotaService.cancelar(id, comoAdmin: true);

  static Future<bool> concluirReserva(String id) async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
    final referencia = FirebaseFirestore.instance
        .collection('reservas')
        .doc(id);
    return FirebaseFirestore.instance.runTransaction((transacao) async {
      final retrato = await transacao.get(referencia);
      final dados = retrato.data();
      if (dados == null ||
          dados['status'] != 'confirmado' ||
          dados['fim'] is! Timestamp ||
          (dados['fim'] as Timestamp).toDate().isAfter(DateTime.now())) {
        return false;
      }
      transacao.update(referencia, {'status': 'concluido'});
      return true;
    });
  }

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

class ReservaAdmin {
  final String id;
  final Map<String, dynamic> dados;
  final Map<String, dynamic> perfil;

  const ReservaAdmin({
    required this.id,
    required this.dados,
    required this.perfil,
  });

  DateTime get inicio =>
      HorarioBarbearia.horario((dados['inicio'] as Timestamp).toDate());
  DateTime get fim =>
      HorarioBarbearia.horario((dados['fim'] as Timestamp).toDate());
  String get barbeiroId => dados['barbeiroId'] as String? ?? '';
  String get status => dados['status'] as String? ?? '';
  String get cliente {
    final identificado =
        perfil['nome'] as String? ?? perfil['email'] as String?;
    if (identificado != null && identificado.isNotEmpty) return identificado;
    final id = dados['clienteId'] as String? ?? '';
    return id.isEmpty
        ? 'Cliente sem perfil'
        : 'Cliente ${id.substring(0, id.length < 8 ? id.length : 8)}';
  }

  String get telefone => perfil['telefone'] as String? ?? '';
  List<String> get servicoIds =>
      (dados['servicoIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList();
}

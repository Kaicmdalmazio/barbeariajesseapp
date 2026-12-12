import 'package:cloud_firestore/cloud_firestore.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../core/agenda_regras.dart';
import '../core/agenda_slots.dart';
import '../core/horario_barbearia.dart';
import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/funcionamento_model.dart';
import '../model/servico_model.dart';
import 'auth_service.dart';
import 'funcionamento_service.dart';

/// Agenda centralizada. Um documento por barbeiro e dia é lido e gravado na
/// mesma transação para resolver disputas entre dois aparelhos.
class AgendaRemotaService {
  static FirebaseFirestore get _banco => FirebaseFirestore.instance;

  static String _clienteId() {
    final id = AuthService.usuario?.uid;
    if (id == null) throw StateError('Entre na sua conta para agendar.');
    return id;
  }

  static DocumentReference<Map<String, dynamic>> _agenda(
    String barbeiroId,
    DateTime data,
  ) => _banco
      .collection('agendas')
      .doc('${barbeiroId}_${data.year}_${data.month}_${data.day}');

  static List<int> _ocupados(Map<String, dynamic>? dados) {
    final lista = dados?['ocupados'];
    if (lista == null) return [];
    if (lista is! List) throw const FormatException('Agenda inválida');
    return lista.cast<int>();
  }

  static List<Map<String, dynamic>> _eventos(Map<String, dynamic>? dados) {
    final lista = dados?['eventos'];
    if (lista == null) return [];
    if (lista is! List) throw const FormatException('Agenda inválida');
    return lista.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  static Future<List<DateTime>> horariosDisponiveis({
    required DateTime data,
    required String barbeiroId,
    required int duracaoMinutos,
  }) async {
    _clienteId();
    final funcionamento = await FuncionamentoService.buscar();
    final faixaGeral = funcionamento.expediente(data);
    if (faixaGeral == null) return [];
    final abertura =
        BarbeiroController.obterPorId(barbeiroId)?.horarios[data.weekday]?[0] ??
        510;
    final inicio = abertura > faixaGeral[0] ? abertura : faixaGeral[0];
    final retrato = await _agenda(
      barbeiroId,
      data,
    ).get(const GetOptions(source: Source.server));
    final ocupados = _ocupados(retrato.data());
    return AgendaRegras.horariosDisponiveis(
          data: HorarioBarbearia.data(data),
          duracaoMinutos: duracaoMinutos,
          ocupacoes: const [],
          agora: HorarioBarbearia.agora(),
          aberturaMinutos: inicio,
          fechamentoMinutos: faixaGeral[1],
        )
        .where(
          (inicio) => AgendaSlots.livres(
            ocupados,
            AgendaSlots.doHorario(inicio, duracaoMinutos),
          ),
        )
        .toList();
  }

  static Future<AgendamentoModel?> confirmar({
    required BarbeiroModel barbeiro,
    required List<ServicoModel> servicos,
    required DateTime inicio,
  }) async {
    final clienteId = _clienteId();
    if (servicos.isEmpty ||
        !barbeiro.ativo ||
        !barbeiro.realizaTodos(servicos)) {
      return null;
    }
    final minutos = servicos.fold<int>(
      0,
      (total, servico) => total + servico.duracaoMinutos,
    );
    final funcionamento = await FuncionamentoService.buscar();
    final faixaGeral = funcionamento.expediente(inicio);
    if (faixaGeral == null || !funcionamento.permite(inicio, minutos)) {
      return null;
    }
    if (!barbeiro.trabalhaNoHorario(inicio, minutos)) return null;
    final aberturaBarbeiro = barbeiro.horarios[inicio.weekday]?[0] ?? 510;
    final aberturaEfetiva = aberturaBarbeiro > faixaGeral[0]
        ? aberturaBarbeiro
        : faixaGeral[0];
    if (!AgendaRegras.horarioLivre(
      inicio: inicio,
      duracaoMinutos: minutos,
      ocupacoes: const [],
      agora: HorarioBarbearia.agora(),
      aberturaMinutos: aberturaEfetiva,
      fechamentoMinutos: faixaGeral[1],
    )) {
      return null;
    }
    final fim = inicio.add(Duration(minutes: minutos));
    final slots = AgendaSlots.doHorario(inicio, minutos);
    final preco = servicos.fold<double>(
      0,
      (total, servico) => total + servico.preco,
    );
    final agendaRef = _agenda(barbeiro.id, inicio);
    final reservaRef = _banco.collection('reservas').doc();

    return _banco.runTransaction((transacao) async {
      final retrato = await transacao.get(agendaRef);
      final funcionamentoAtual = FuncionamentoModel.interpretar(
        (await transacao.get(
          _banco.collection('configuracao').doc('funcionamento'),
        )).data(),
      );
      final faixaAtual = funcionamentoAtual.expediente(inicio);
      if (faixaAtual == null || !funcionamentoAtual.permite(inicio, minutos)) {
        return null;
      }
      final aberturaAtual = aberturaBarbeiro > faixaAtual[0]
          ? aberturaBarbeiro
          : faixaAtual[0];
      final eventos = _eventos(retrato.data());
      final ocupados = _ocupados(retrato.data());
      if (!AgendaRegras.horarioLivre(
            inicio: inicio,
            duracaoMinutos: minutos,
            ocupacoes: const [],
            agora: HorarioBarbearia.agora(),
            aberturaMinutos: aberturaAtual,
            fechamentoMinutos: faixaAtual[1],
          ) ||
          !AgendaSlots.livres(ocupados, slots)) {
        return null;
      }
      final evento = {'tipo': 'reservar', 'reservaId': reservaRef.id};
      final reserva = AgendamentoModel(
        id: reservaRef.id,
        clienteId: clienteId,
        barbeiro: barbeiro,
        servicos: servicos,
        inicio: inicio,
        fim: fim,
        precoTotal: preco,
      );
      transacao.set(agendaRef, {
        'barbeiroId': barbeiro.id,
        'ano': inicio.year,
        'mes': inicio.month,
        'dia': inicio.day,
        'ocupados': [...ocupados, ...slots],
        'eventos': [...eventos, evento],
      });
      transacao.set(reservaRef, {
        'clienteId': clienteId,
        'barbeiroId': barbeiro.id,
        'ano': inicio.year,
        'mes': inicio.month,
        'dia': inicio.day,
        'indiceInicial': slots.first,
        'quantidadeSlots': slots.length,
        'slots': slots,
        'servicoIds': servicos.map((servico) => servico.id).toList(),
        'inicio': Timestamp.fromDate(HorarioBarbearia.instante(inicio)),
        'fim': Timestamp.fromDate(HorarioBarbearia.instante(fim)),
        'precoTotal': preco,
        'status': 'confirmado',
      });
      return reserva;
    });
  }

  static Future<List<AgendamentoModel>> listarReservas() async {
    final clienteId = _clienteId();
    final retrato = await _banco
        .collection('reservas')
        .where('clienteId', isEqualTo: clienteId)
        .get(const GetOptions(source: Source.server));
    final reservas = <AgendamentoModel>[];
    for (final documento in retrato.docs) {
      final dados = documento.data();
      final barbeiro = BarbeiroController.obterPorId(
        dados['barbeiroId'] as String,
      );
      final ids = dados['servicoIds'] as List<dynamic>;
      final servicos = ids
          .map((id) => ServicoController.obterPorId(id as String))
          .whereType<ServicoModel>()
          .toList();
      if (barbeiro == null || servicos.length != ids.length) continue;
      reservas.add(
        AgendamentoModel(
          id: documento.id,
          clienteId: clienteId,
          barbeiro: barbeiro,
          servicos: servicos,
          inicio: HorarioBarbearia.horario(
            (dados['inicio'] as Timestamp).toDate(),
          ),
          fim: HorarioBarbearia.horario((dados['fim'] as Timestamp).toDate()),
          precoTotal: (dados['precoTotal'] as num).toDouble(),
          status: dados['status'] == 'cancelado'
              ? StatusAgendamento.cancelado
              : dados['status'] == 'concluido'
              ? StatusAgendamento.concluido
              : StatusAgendamento.confirmado,
        ),
      );
    }
    return reservas;
  }

  static Future<bool> cancelar(String id, {bool comoAdmin = false}) async {
    final clienteId = _clienteId();
    if (comoAdmin && await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
    final reservaRef = _banco.collection('reservas').doc(id);
    final retrato = await reservaRef.get(
      const GetOptions(source: Source.server),
    );
    final dados = retrato.data();
    if (dados == null || (!comoAdmin && dados['clienteId'] != clienteId)) {
      return false;
    }
    final inicio = (dados['inicio'] as Timestamp).toDate().toLocal();
    final agendaRef = _banco
        .collection('agendas')
        .doc(
          '${dados['barbeiroId']}_${dados['ano']}_${dados['mes']}_${dados['dia']}',
        );

    return _banco.runTransaction((transacao) async {
      final reservaAtual = await transacao.get(reservaRef);
      final agendaAtual = await transacao.get(agendaRef);
      final atual = reservaAtual.data();
      if (atual == null ||
          (!comoAdmin && atual['clienteId'] != clienteId) ||
          atual['status'] != 'confirmado' ||
          atual['barbeiroId'] != dados['barbeiroId'] ||
          atual['ano'] != dados['ano'] ||
          atual['mes'] != dados['mes'] ||
          atual['dia'] != dados['dia'] ||
          !inicio.isAfter(DateTime.now())) {
        return false;
      }
      final eventos = _eventos(agendaAtual.data());
      final ocupados = _ocupados(agendaAtual.data());
      final slots = (atual['slots'] as List<dynamic>).cast<int>();
      if (!eventos.any(
            (evento) =>
                evento['tipo'] == 'reservar' && evento['reservaId'] == id,
          ) ||
          !ocupados.toSet().containsAll(slots)) {
        throw const FormatException('Reserva sem ocupação na agenda');
      }
      transacao.update(reservaRef, {'status': 'cancelado'});
      transacao.set(agendaRef, {
        'barbeiroId': atual['barbeiroId'],
        'ano': atual['ano'],
        'mes': atual['mes'],
        'dia': atual['dia'],
        'ocupados': ocupados.where((slot) => !slots.contains(slot)).toList(),
        'eventos': [
          ...eventos,
          {'tipo': 'cancelar', 'reservaId': id},
        ],
      });
      return true;
    });
  }
}

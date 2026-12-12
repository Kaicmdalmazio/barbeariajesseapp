import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/horario_barbearia.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'auth_service.dart';
import 'catalogo_service.dart';

class BarbeiroAdminService {
  static Future<void> fecharDiaParaTodos(DateTime data) async {
    await _exigirAdministrador();
    final hoje = HorarioBarbearia.agora();
    final dia = DateTime.utc(data.year, data.month, data.day);
    final dataAtual = DateTime.utc(hoje.year, hoje.month, hoje.day);
    if (dia.isBefore(dataAtual) || data.weekday == DateTime.sunday) {
      throw ArgumentError('Escolha uma data futura de segunda a sábado.');
    }

    final banco = FirebaseFirestore.instance;
    final barbeiros = await banco
        .collection('barbeiros')
        .get(const GetOptions(source: Source.server));
    if (barbeiros.docs.isEmpty) {
      throw StateError('Não há barbeiros cadastrados.');
    }
    final codigo = BarbeiroModel.codigoData(data);
    await banco.runTransaction((transacao) async {
      final retratos = <DocumentSnapshot<Map<String, dynamic>>>[];
      final agendas = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final barbeiro in barbeiros.docs) {
        retratos.add(await transacao.get(barbeiro.reference));
        agendas.add(
          await transacao.get(
            banco
                .collection('agendas')
                .doc('${barbeiro.id}_${data.year}_${data.month}_${data.day}'),
          ),
        );
      }
      if (agendas.any((agenda) {
        final ocupados = agenda.data()?['ocupados'];
        return ocupados != null && (ocupados is! List || ocupados.isNotEmpty);
      })) {
        throw StateError(
          'Há reservas confirmadas neste dia. Resolva-as antes de fechar.',
        );
      }
      for (final retrato in retratos) {
        final dados = retrato.data();
        if (dados == null) {
          throw StateError('O catálogo foi alterado. Atualize.');
        }
        final folgas = (dados['folgas'] as List<dynamic>).cast<int>().toSet();
        folgas.add(codigo);
        if (folgas.length > 100) {
          throw StateError('Um barbeiro atingiu o limite de 100 folgas.');
        }
        transacao.update(retrato.reference, {
          'folgas': folgas.toList()..sort(),
        });
      }
    });
  }

  static Future<CatalogoDados> listar() async {
    await _exigirAdministrador();
    final catalogo = await CatalogoService.buscar();
    CatalogoService.aplicar(catalogo);
    return catalogo;
  }

  static Future<void> salvar({
    BarbeiroModel? atual,
    required String nome,
    required String telefone,
    required String whatsapp,
    required String descricao,
    required String fotoUrl,
    required Set<String> idsServicos,
    required bool ativo,
    required List<ServicoModel> servicos,
    required Map<int, List<int>> horarios,
    required Map<int, List<int>> pausas,
    required Set<int> folgas,
    required Map<int, Set<int>> bloqueios,
  }) async {
    await _exigirAdministrador();
    final nomeLimpo = nome.trim();
    final telefoneLimpo = telefone.trim();
    final whatsappLimpo = whatsapp.replaceAll(RegExp(r'\D'), '');
    final descricaoLimpa = descricao.trim();
    final fotoLimpa = fotoUrl.trim();
    if (nomeLimpo.isEmpty || nomeLimpo.length > 100) {
      throw ArgumentError('Informe um nome com até 100 caracteres.');
    }
    if (telefoneLimpo.length > 30 || descricaoLimpa.length > 500) {
      throw ArgumentError('Telefone ou descrição muito longos.');
    }
    if (whatsappLimpo.isNotEmpty &&
        (whatsappLimpo.length < 12 || whatsappLimpo.length > 15)) {
      throw ArgumentError('Informe o WhatsApp com código do país e DDD.');
    }
    if (fotoLimpa.length > 1000 ||
        (fotoLimpa.isNotEmpty &&
            (Uri.tryParse(fotoLimpa)?.scheme != 'https' ||
                Uri.tryParse(fotoLimpa)?.host.isEmpty != false))) {
      throw ArgumentError('Use um link HTTPS válido para a foto.');
    }
    final idsValidos = servicos.where((s) => s.ativo).map((s) => s.id).toSet();
    if (idsServicos.isEmpty || !idsValidos.containsAll(idsServicos)) {
      throw ArgumentError('Selecione ao menos um serviço ativo.');
    }
    if (horarios.keys.any((dia) => dia < 1 || dia > 6) ||
        pausas.keys.any((dia) => !horarios.containsKey(dia)) ||
        folgas.length > 100 ||
        bloqueios.length > 100 ||
        bloqueios.values.any(
          (slots) => slots.length > 126 || slots.any((s) => s < 0 || s >= 126),
        )) {
      throw ArgumentError('Agenda individual inválida.');
    }
    for (final entrada in horarios.entries) {
      final limite = entrada.key == 6 ? 840 : 1140;
      final faixa = entrada.value;
      if (faixa.length != 2 ||
          faixa[0] < 510 ||
          faixa[0] >= faixa[1] ||
          faixa[1] > limite) {
        throw ArgumentError('Horário fora do funcionamento da barbearia.');
      }
      final pausa = pausas[entrada.key];
      if (pausa != null &&
          (pausa.length != 2 ||
              pausa[0] < faixa[0] ||
              pausa[0] >= pausa[1] ||
              pausa[1] > faixa[1])) {
        throw ArgumentError('Pausa fora do expediente.');
      }
    }
    final dados = <String, dynamic>{
      'nome': nomeLimpo,
      'especialidade': descricaoLimpa.isEmpty ? 'Barbeiro' : descricaoLimpa,
      'descricao': descricaoLimpa,
      'telefone': telefoneLimpo,
      'whatsapp': whatsappLimpo,
      'fotoUrl': fotoLimpa,
      'idsServicos': idsServicos.toList()..sort(),
      'ativo': ativo,
      'horarios': horarios.map((dia, faixa) => MapEntry('$dia', faixa)),
      'pausas': pausas.map((dia, faixa) => MapEntry('$dia', faixa)),
      'folgas': folgas.toList()..sort(),
      'bloqueios': bloqueios.map(
        (data, slots) => MapEntry('$data', slots.toList()..sort()),
      ),
    };
    final referencia = FirebaseFirestore.instance.collection('barbeiros');
    if (atual == null) {
      await referencia.add({...dados, 'avaliacao': 0});
    } else {
      await referencia.doc(atual.id).update(dados);
    }
  }

  static Future<void> _exigirAdministrador() async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
  }
}

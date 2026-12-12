import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/funcionamento_model.dart';
import 'auth_service.dart';

class FuncionamentoService {
  static DocumentReference<Map<String, dynamic>> get _referencia =>
      FirebaseFirestore.instance
          .collection('configuracao')
          .doc('funcionamento');

  static Future<FuncionamentoModel> buscar() async {
    final retrato = await _referencia.get(
      const GetOptions(source: Source.server),
    );
    return FuncionamentoModel.interpretar(retrato.data());
  }

  static Future<void> salvar(FuncionamentoModel funcionamento) async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
    final validado = FuncionamentoModel.interpretar({
      'horarios': funcionamento.horarios.map(
        (dia, faixa) => MapEntry('$dia', faixa),
      ),
      'feriados': funcionamento.feriados.toList(),
    });
    await _referencia.set({
      'horarios': validado.horarios.map(
        (dia, faixa) => MapEntry('$dia', faixa),
      ),
      'feriados': validado.feriados.toList()..sort(),
    });
  }
}

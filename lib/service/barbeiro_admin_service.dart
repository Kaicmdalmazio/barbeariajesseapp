import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import 'auth_service.dart';
import 'catalogo_service.dart';

class BarbeiroAdminService {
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
    final dados = <String, dynamic>{
      'nome': nomeLimpo,
      'especialidade': descricaoLimpa.isEmpty ? 'Barbeiro' : descricaoLimpa,
      'descricao': descricaoLimpa,
      'telefone': telefoneLimpo,
      'whatsapp': whatsappLimpo,
      'fotoUrl': fotoLimpa,
      'idsServicos': idsServicos.toList()..sort(),
      'ativo': ativo,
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

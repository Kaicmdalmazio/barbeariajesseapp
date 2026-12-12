import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/servico_model.dart';
import 'auth_service.dart';
import 'catalogo_service.dart';

class ServicoAdminService {
  static Future<CatalogoDados> listar() async {
    await _exigirAdministrador();
    final catalogo = await CatalogoService.buscar();
    CatalogoService.aplicar(catalogo);
    return catalogo;
  }

  static Map<String, Object> prepararDados({
    required String nome,
    required String descricao,
    required String preco,
    required String duracao,
    required String duracaoMinutos,
    required bool ativo,
  }) {
    final nomeLimpo = nome.trim();
    final descricaoLimpa = descricao.trim();
    final duracaoLimpa = duracao.trim();
    final precoLimpo = preco.trim().replaceAll('R\$', '').replaceAll(' ', '');
    final partes = precoLimpo.split(',');
    if (partes.length > 2 ||
        partes.first.isEmpty ||
        !RegExp(r'^\d+$').hasMatch(partes.first) ||
        (partes.length == 2 && !RegExp(r'^\d{1,2}$').hasMatch(partes[1]))) {
      throw ArgumentError('Informe o preço em reais, por exemplo 45,00.');
    }
    final reais = int.tryParse(partes.first);
    final centavos = partes.length == 2
        ? int.tryParse(partes[1].padRight(2, '0'))
        : 0;
    final totalCentavos = (reais ?? 0) * 100 + (centavos ?? 0);
    final minutos = int.tryParse(duracaoMinutos.trim());
    if (nomeLimpo.isEmpty || nomeLimpo.length > 100) {
      throw ArgumentError('Informe um nome com até 100 caracteres.');
    }
    if (descricaoLimpa.length > 500 ||
        duracaoLimpa.isEmpty ||
        duracaoLimpa.length > 100) {
      throw ArgumentError('Confira a descrição e o texto da duração.');
    }
    if (totalCentavos <= 0 || totalCentavos > 1000000) {
      throw ArgumentError('O preço deve ser maior que zero e até R\$ 10.000.');
    }
    if (minutos == null || minutos < 5 || minutos > 95 || minutos % 5 != 0) {
      throw ArgumentError('Use 5 a 95 minutos, em intervalos de 5.');
    }
    return {
      'nome': nomeLimpo,
      'descricao': descricaoLimpa,
      'preco': totalCentavos / 100,
      'duracao': duracaoLimpa,
      'duracaoMinutos': minutos,
      'idsComponentes': <String>[],
      'ativo': ativo,
    };
  }

  static Future<void> salvar({
    ServicoModel? atual,
    required String nome,
    required String descricao,
    required String preco,
    required String duracao,
    required String duracaoMinutos,
    required bool ativo,
  }) async {
    await _exigirAdministrador();
    if (atual != null && atual.idsComponentes.isNotEmpty) {
      throw StateError('A edição de combos ainda não está disponível.');
    }
    final dados = prepararDados(
      nome: nome,
      descricao: descricao,
      preco: preco,
      duracao: duracao,
      duracaoMinutos: duracaoMinutos,
      ativo: ativo,
    );
    final referencia = FirebaseFirestore.instance.collection('servicos');
    if (atual == null) {
      await referencia.add(dados);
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

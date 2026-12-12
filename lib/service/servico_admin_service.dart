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
    String categoria = 'Geral',
    List<String> idsComponentes = const [],
  }) {
    final nomeLimpo = nome.trim();
    final descricaoLimpa = descricao.trim();
    final duracaoLimpa = duracao.trim();
    final categoriaLimpa = categoria.trim();
    if (categoriaLimpa.isEmpty || categoriaLimpa.length > 50) {
      throw ArgumentError('Informe uma categoria com até 50 caracteres.');
    }
    if (idsComponentes.isNotEmpty &&
        (idsComponentes.length < 2 ||
            idsComponentes.length > 4 ||
            idsComponentes.toSet().length != idsComponentes.length)) {
      throw ArgumentError(
        'Selecione de 2 a 4 serviços diferentes para o combo.',
      );
    }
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
      'idsComponentes': idsComponentes,
      'categoria': categoriaLimpa,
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
    String categoria = 'Geral',
    List<String> idsComponentes = const [],
  }) async {
    await _exigirAdministrador();
    if (atual != null && atual.ativo && !ativo) {
      final catalogo = await CatalogoService.buscar();
      if (catalogo.servicos.any(
        (item) => item.ativo && item.idsComponentes.contains(atual.id),
      )) {
        throw StateError(
          'Desative primeiro os combos que incluem este serviço.',
        );
      }
    }
    if (idsComponentes.isNotEmpty) {
      final catalogo = await CatalogoService.buscar();
      final componentes = catalogo.servicos
          .where((item) => idsComponentes.contains(item.id))
          .toList();
      if (componentes.length != idsComponentes.length ||
          componentes.any(
            (item) => !item.ativo || item.idsComponentes.isNotEmpty,
          )) {
        throw ArgumentError(
          'O combo deve conter apenas serviços básicos ativos.',
        );
      }
    }
    final dados = prepararDados(
      nome: nome,
      descricao: descricao,
      preco: preco,
      duracao: duracao,
      duracaoMinutos: duracaoMinutos,
      ativo: ativo,
      categoria: categoria,
      idsComponentes: idsComponentes,
    );
    final referencia = FirebaseFirestore.instance.collection('servicos');
    if (atual == null) {
      await referencia.add(dados);
    } else {
      await referencia.doc(atual.id).update(dados);
    }
  }

  static Future<void> desativar(ServicoModel servico) async {
    await _exigirAdministrador();
    final catalogo = await CatalogoService.buscar();
    if (catalogo.servicos.any(
      (item) => item.ativo && item.idsComponentes.contains(servico.id),
    )) {
      throw StateError('Desative primeiro os combos que incluem este serviço.');
    }
    // Preserva o documento para que reservas antigas continuem legíveis.
    await FirebaseFirestore.instance
        .collection('servicos')
        .doc(servico.id)
        .update({'ativo': false});
  }

  static Future<void> _exigirAdministrador() async {
    if (await AuthService.papel() != PapelUsuario.administrador) {
      throw StateError('Acesso restrito ao administrador.');
    }
  }
}

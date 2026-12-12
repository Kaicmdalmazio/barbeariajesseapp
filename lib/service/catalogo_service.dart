import 'package:cloud_firestore/cloud_firestore.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';

class CatalogoDados {
  final List<ServicoModel> servicos;
  final List<BarbeiroModel> barbeiros;

  const CatalogoDados({required this.servicos, required this.barbeiros});
}

class CatalogoService {
  // Apenas leitura. A publicação do catálogo exige acesso administrativo.
  static Future<CatalogoDados> buscar() async {
    final banco = FirebaseFirestore.instance;
    final resultados = await Future.wait([
      banco.collection('servicos').get(),
      banco.collection('barbeiros').get(),
    ]);
    return interpretar(
      servicos: {
        for (final documento in resultados[0].docs)
          documento.id: documento.data(),
      },
      barbeiros: {
        for (final documento in resultados[1].docs)
          documento.id: documento.data(),
      },
    );
  }

  static CatalogoDados interpretar({
    required Map<String, Map<String, dynamic>> servicos,
    required Map<String, Map<String, dynamic>> barbeiros,
  }) {
    if (servicos.isEmpty || barbeiros.isEmpty) {
      throw const FormatException('Catálogo remoto incompleto');
    }
    final listaServicos = servicos.entries.map((entrada) {
      final dados = entrada.value;
      final preco = dados['preco'];
      final minutos = dados['duracaoMinutos'];
      if (dados['nome'] is! String ||
          (dados['nome'] as String).trim().isEmpty ||
          dados['descricao'] is! String ||
          dados['duracao'] is! String ||
          preco is! num ||
          preco < 0 ||
          minutos is! int ||
          minutos <= 0 ||
          dados['ativo'] is! bool) {
        throw FormatException('Serviço inválido: ${entrada.key}');
      }
      return ServicoModel(
        id: entrada.key,
        nome: dados['nome'] as String,
        descricao: dados['descricao'] as String,
        preco: preco.toDouble(),
        duracao: dados['duracao'] as String,
        duracaoMinutos: minutos,
        idsComponentes: _strings(dados['idsComponentes']),
        categoria:
            dados['categoria'] is String &&
                (dados['categoria'] as String).trim().isNotEmpty
            ? dados['categoria'] as String
            : 'Geral',
        ativo: dados['ativo'] == true,
      );
    }).toList();
    final idsServicos = listaServicos.map((item) => item.id).toSet();
    for (final servico in listaServicos) {
      if (!idsServicos.containsAll(servico.idsComponentes)) {
        throw FormatException('Combo inválido: ${servico.id}');
      }
      if (servico.idsComponentes.isNotEmpty &&
          (servico.idsComponentes.length < 2 ||
              servico.idsComponentes.length > 4 ||
              servico.idsComponentes.toSet().length !=
                  servico.idsComponentes.length ||
              listaServicos.any(
                (item) =>
                    servico.idsComponentes.contains(item.id) &&
                    item.idsComponentes.isNotEmpty,
              ))) {
        throw FormatException('Componentes inválidos: ${servico.id}');
      }
    }
    final listaBarbeiros = barbeiros.entries.map((entrada) {
      final dados = entrada.value;
      final ids = _strings(dados['idsServicos']).toSet();
      if (dados['nome'] is! String ||
          (dados['nome'] as String).trim().isEmpty ||
          dados['especialidade'] is! String ||
          dados['telefone'] is! String ||
          dados['avaliacao'] is! num ||
          dados['ativo'] is! bool ||
          !idsServicos.containsAll(ids)) {
        throw FormatException('Barbeiro inválido: ${entrada.key}');
      }
      return BarbeiroModel(
        id: entrada.key,
        nome: dados['nome'] as String,
        especialidade: dados['especialidade'] as String,
        telefone: dados['telefone'] as String,
        whatsapp: dados['whatsapp'] is String
            ? dados['whatsapp'] as String
            : dados['telefone'] as String,
        descricao: dados['descricao'] is String
            ? dados['descricao'] as String
            : dados['especialidade'] as String,
        fotoUrl: dados['fotoUrl'] is String ? dados['fotoUrl'] as String : '',
        avaliacao: (dados['avaliacao'] as num?)?.toDouble() ?? 0,
        idsServicos: ids,
        ativo: dados['ativo'] == true,
        horarios: _faixas(dados['horarios'], BarbeiroModel.horarioPadrao),
        pausas: _faixas(dados['pausas'], const {}),
        folgas: dados['folgas'] == null
            ? const {}
            : _inteiros(dados['folgas']).toSet(),
        bloqueios: _bloqueios(dados['bloqueios']),
      );
    }).toList();
    return CatalogoDados(servicos: listaServicos, barbeiros: listaBarbeiros);
  }

  static List<String> _strings(Object? valor) {
    if (valor is! List || valor.any((item) => item is! String)) {
      throw const FormatException('Lista de IDs inválida');
    }
    return valor.cast<String>();
  }

  static List<int> _inteiros(Object? valor) {
    if (valor is! List || valor.any((item) => item is! int)) {
      throw const FormatException('Lista de datas inválida');
    }
    return valor.cast<int>();
  }

  static Map<int, List<int>> _faixas(
    Object? valor,
    Map<int, List<int>> padrao,
  ) {
    if (valor == null) return padrao;
    if (valor is! Map) throw const FormatException('Horários inválidos');
    final resultado = <int, List<int>>{};
    for (final entrada in valor.entries) {
      final dia = int.tryParse(entrada.key.toString());
      final faixa = entrada.value;
      if (dia == null ||
          dia < 1 ||
          dia > 6 ||
          faixa is! List ||
          faixa.length != 2 ||
          faixa[0] is! int ||
          faixa[1] is! int ||
          faixa[0] >= faixa[1]) {
        throw const FormatException('Faixa de horário inválida');
      }
      resultado[dia] = faixa.cast<int>();
    }
    return resultado;
  }

  static Map<int, Set<int>> _bloqueios(Object? valor) {
    if (valor == null) return const {};
    if (valor is! Map) throw const FormatException('Bloqueios inválidos');
    final resultado = <int, Set<int>>{};
    for (final entrada in valor.entries) {
      final data = int.tryParse(entrada.key.toString());
      final slots = _inteiros(entrada.value);
      if (data == null ||
          data < 20000101 ||
          slots.length > 126 ||
          slots.any((slot) => slot < 0 || slot >= 126)) {
        throw const FormatException('Bloqueio inválido');
      }
      resultado[data] = slots.toSet();
    }
    return resultado;
  }

  static void aplicar(CatalogoDados catalogo) {
    ServicoController.usarCatalogoRemoto(catalogo.servicos);
    BarbeiroController.usarCatalogoRemoto(catalogo.barbeiros);
  }
}

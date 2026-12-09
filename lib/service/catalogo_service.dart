import 'package:supabase_flutter/supabase_flutter.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/servico_controller.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';

class CatalogoService {
  static Future<void> carregar() async {
    final client = Supabase.instance.client;
    final servicosDados = await client.from('servicos').select();
    final barbeirosDados = await client.from('barbeiros').select();
    final capacidades = await client.from('barbeiro_servicos').select();

    final servicos = servicosDados.map((dados) => ServicoModel(
      id: dados['id'] as String,
      nome: dados['nome'] as String,
      descricao: dados['descricao'] as String,
      preco: (dados['preco'] as num).toDouble(),
      duracao: '${dados['duracao_minutos']} minutos',
      duracaoMinutos: dados['duracao_minutos'] as int,
      idsComponentes: (dados['ids_componentes'] as List<dynamic>).cast<String>(),
      ativo: dados['ativo'] as bool,
    )).toList();

    final barbeiros = barbeirosDados.map((dados) {
      final id = dados['id'] as String;
      final ids = capacidades
          .where((item) => item['barbeiro_id'] == id)
          .map((item) => item['servico_id'] as String)
          .toSet();
      return BarbeiroModel(
        id: id,
        nome: dados['nome'] as String,
        especialidade: dados['especialidade'] as String,
        telefone: dados['telefone'] as String,
        avaliacao: 0,
        idsServicos: ids,
        ativo: dados['ativo'] as bool,
      );
    }).toList();

    ServicoController.usarCatalogoRemoto(servicos);
    BarbeiroController.usarCatalogoRemoto(barbeiros);
  }
}

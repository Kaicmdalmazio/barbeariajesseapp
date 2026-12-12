import 'package:flutter/material.dart';
import '../controller/servico_controller.dart';
import '../model/servico_model.dart';
import '../service/catalogo_service.dart';
import 'agendamento_screen.dart';

class ServicosScreen extends StatefulWidget {
  const ServicosScreen({super.key});

  @override
  State<ServicosScreen> createState() => _ServicosScreenState();
}

class _ServicosScreenState extends State<ServicosScreen> {
  List<ServicoModel> _servicos = ServicoController.listarServicos();

  @override
  void initState() {
    super.initState();
    _atualizarCatalogo();
  }

  Future<void> _atualizarCatalogo() async {
    try {
      final catalogo = await CatalogoService.buscar().timeout(
        const Duration(seconds: 6),
      );
      if (!mounted) return;
      CatalogoService.aplicar(catalogo);
      setState(() => _servicos = ServicoController.listarServicos());
    } catch (_) {
      // Exibe o último catálogo disponível se a rede falhar.
    }
  }

  static const Color dourado = Color(0xFFD9AB62);
  static const Color fundo = Color(0xFF171717);
  static const Color cartao = Color(0xFF292929);

  // Formata o preço para o padrão brasileiro.
  String formatarPreco(double preco) {
    return 'R\$ ${preco.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  // Cria o cartão de cada serviço.
  Widget _cardServico(ServicoModel servico) {
    return Card(
      color: cartao,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    servico.nome,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  formatarPreco(servico.preco),
                  style: const TextStyle(
                    color: dourado,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              servico.descricao,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),

            if (servico.idsComponentes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Inclui: ${servico.idsComponentes.map((id) => ServicoController.obterPorId(id)?.nome ?? id).join(', ')}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],

            const SizedBox(height: 14),

            Row(
              children: [
                const Icon(Icons.access_time, color: dourado, size: 18),

                const SizedBox(width: 8),

                Text(
                  servico.duracao,
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordenados = [..._servicos]
      ..sort((a, b) {
        final grupo = a.categoria.compareTo(b.categoria);
        return grupo != 0 ? grupo : a.nome.compareTo(b.nome);
      });
    // Busca os serviços através do Controller.
    return Scaffold(
      backgroundColor: fundo,

      appBar: AppBar(
        backgroundColor: fundo,
        foregroundColor: Colors.white,
        title: const Text('Serviços e Preços'),
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nossos Serviços',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Escolha o serviço ideal para você.',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),

              const SizedBox(height: 25),

              // Gera automaticamente um cartão para cada serviço.
              ...ordenados.map(
                (servico) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ordenados.indexOf(servico) == 0 ||
                        ordenados[ordenados.indexOf(servico) - 1].categoria !=
                            servico.categoria)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          servico.categoria,
                          style: const TextStyle(
                            color: dourado,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    _cardServico(servico),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // Botão que será conectado ao agendamento.
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AgendamentoScreen(),
                      ),
                    );
                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: dourado,
                    foregroundColor: fundo,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  child: const Text(
                    'AGENDAR HORÁRIO',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

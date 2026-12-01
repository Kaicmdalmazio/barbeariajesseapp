import 'package:flutter/material.dart';
import '../controller/barbeiro_controller.dart';
import '../model/barbeiro_model.dart';

class BarbeirosScreen extends StatelessWidget {
  const BarbeirosScreen({super.key});

  static const Color dourado = Color(0xFFD9AB62);
  static const Color fundo = Color(0xFF171717);
  static const Color cartao = Color(0xFF292929);

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  // Abre uma conversa pelo WhatsApp.
  void _abrirWhatsApp(
    BuildContext context,
    BarbeiroModel barbeiro,
  ) {
    _avisar(
      context,
      'WhatsApp de ${barbeiro.nome} será conectado posteriormente.',
    );
  }

  Widget _cardBarbeiro(
    BuildContext context,
    BarbeiroModel barbeiro,
  ) {
    return Card(
      color: cartao,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [

            Row(
              children: [

                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Color(0xFF49351F),
                  child: Icon(
                    Icons.person,
                    size: 35,
                    color: dourado,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text(
                        barbeiro.nome,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        barbeiro.especialidade,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: dourado,
                            size: 17,
                          ),

                          const SizedBox(width: 4),

                          Text(
                            barbeiro.avaliacao.toStringAsFixed(1),
                            style: const TextStyle(
                              color: dourado,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: () {
                    _abrirWhatsApp(context, barbeiro);
                  },
                  icon: const Icon(
                    Icons.chat_outlined,
                    color: Colors.greenAccent,
                  ),
                  tooltip: 'WhatsApp',
                ),
              ],
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _avisar(
                    context,
                    '${barbeiro.nome} selecionado!',
                  );
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: dourado,
                  foregroundColor: fundo,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                ),

                child: const Text(
                  'ESCOLHER BARBEIRO',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final List<BarbeiroModel> barbeiros =
        BarbeiroController.listarBarbeiros();

    return Scaffold(
      backgroundColor: fundo,

      appBar: AppBar(
        backgroundColor: fundo,
        foregroundColor: Colors.white,
        title: const Text('Escolher Barbeiro'),
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const Text(
                'Nossos profissionais',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Escolha o profissional que deseja atendê-lo.',
                style: TextStyle(
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 24),

              ...barbeiros.map(
                (barbeiro) => _cardBarbeiro(
                  context,
                  barbeiro,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
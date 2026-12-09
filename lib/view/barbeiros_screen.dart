import 'package:flutter/material.dart';
import '../controller/barbeiro_controller.dart';
import '../model/barbeiro_model.dart';
import '../service/avaliacao_service.dart';
import '../service/avaliacao_remota_service.dart';
import '../service/auth_service.dart';

class BarbeirosScreen extends StatefulWidget {
  const BarbeirosScreen({super.key});

  @override
  State<BarbeirosScreen> createState() => _BarbeirosScreenState();
}

class _BarbeirosScreenState extends State<BarbeirosScreen> {

  static const Color dourado = Color(0xFFD9AB62);
  static const Color fundo = Color(0xFF171717);
  static const Color cartao = Color(0xFF292929);
  final Map<String, double?> _mediasRemotas = {};

  @override
  void initState() {
    super.initState();
    if (AuthService.configurado) _carregarMedias();
  }

  Future<void> _carregarMedias() async {
    try {
      for (final barbeiro in BarbeiroController.listarBarbeiros()) {
        _mediasRemotas[barbeiro.id] =
            await AvaliacaoRemotaService.media(barbeiro.id);
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) _avisar(context, 'Não foi possível carregar as avaliações.');
    }
  }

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

  Future<void> _avaliarBarbeiro(BarbeiroModel barbeiro) async {
    String? reservaId;
    try {
      reservaId = AuthService.configurado
          ? await AvaliacaoRemotaService.reservaPendente(barbeiro.id)
          : AvaliacaoService.reservaPendente(barbeiro.id)?.id;
    } catch (_) {
      if (mounted) _avisar(context, 'Não foi possível consultar seus atendimentos.');
      return;
    }
    if (!mounted) return;
    if (reservaId == null) {
      _avisar(context, 'Você poderá avaliar ${barbeiro.nome} após um atendimento concluído.');
      return;
    }
    var notaSelecionada = 0;
    final nota = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizarDialogo) => AlertDialog(
          backgroundColor: cartao,
          title: Text('Avaliar ${barbeiro.nome}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Como foi sua experiência?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final valor = index + 1;
                  return IconButton(
                    tooltip: '$valor ${valor == 1 ? 'estrela' : 'estrelas'}',
                    onPressed: () => atualizarDialogo(
                      () => notaSelecionada = valor,
                    ),
                    icon: Icon(
                      valor <= notaSelecionada ? Icons.star : Icons.star_border,
                      color: dourado,
                      size: 32,
                    ),
                  );
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCELAR'),
            ),
            ElevatedButton(
              onPressed: notaSelecionada == 0
                  ? null
                  : () => Navigator.pop(context, notaSelecionada),
              child: const Text('ENVIAR'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || nota == null) return;
    bool salva;
    try {
      if (AuthService.configurado) {
        salva = await AvaliacaoRemotaService.registrar(reservaId, nota);
      } else {
        final reserva = AvaliacaoService.reservaPendente(barbeiro.id);
        salva = reserva != null && await AvaliacaoService.registrar(reserva, nota);
      }
    } catch (_) {
      salva = false;
    }
    if (!mounted) return;
    if (salva && AuthService.configurado) await _carregarMedias();
    if (!mounted) return;
    setState(() {});
    _avisar(context, salva
        ? 'Obrigado por avaliar ${barbeiro.nome}!'
        : 'Não foi possível salvar a avaliação. Tente novamente.');
  }

  Widget _cardBarbeiro(
    BuildContext context,
    BarbeiroModel barbeiro,
  ) {
    final media = AuthService.configurado
        ? _mediasRemotas[barbeiro.id]
        : AvaliacaoService.media(barbeiro.id);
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
                            media?.toStringAsFixed(1)
                                ?? 'Sem avaliações',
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
                onPressed: () => _avaliarBarbeiro(barbeiro),

                style: ElevatedButton.styleFrom(
                  backgroundColor: dourado,
                  foregroundColor: fundo,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                ),

                child: const Text(
                  'AVALIAR BARBEIRO',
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
        title: const Text('Nossos Barbeiros'),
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
                'Conheça nossa equipe e conte como foi seu atendimento.',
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

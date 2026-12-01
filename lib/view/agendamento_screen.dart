import 'package:flutter/material.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/selecao_servicos_controller.dart';
import '../controller/servico_controller.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';

class AgendamentoScreen extends StatefulWidget {
  const AgendamentoScreen({super.key});

  @override
  State<AgendamentoScreen> createState() => _AgendamentoScreenState();
}

class _AgendamentoScreenState extends State<AgendamentoScreen> {
  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  final SelecaoServicosController _selecao = SelecaoServicosController();
  final List<ServicoModel> _servicos = ServicoController.listarServicos();
  final List<BarbeiroModel> _barbeiros = BarbeiroController.listarBarbeiros();

  bool _passoBarbeiro = false;
  BarbeiroModel? _barbeiroSelecionado;

  void _alternarServico(ServicoModel servico) {
    final erro = _selecao.alternar(servico);

    if (erro != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(erro)));
      return;
    }

    setState(() {
      // Reinicia a escolha do profissional se os serviços mudarem.
      _barbeiroSelecionado = null;
    });
  }

  void _continuar() {
    if (!_passoBarbeiro) {
      if (_selecao.quantidade == 0) return;
      setState(() => _passoBarbeiro = true);
      return;
    }

    if (_barbeiroSelecionado == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_barbeiroSelecionado!.nome} selecionado! '
          'A escolha de data e horário será implementada na próxima etapa. '
          'Nenhuma reserva foi salva.',
        ),
      ),
    );
  }

  Widget _cardServico(ServicoModel servico) {
    final selecionado = _selecao.estaSelecionado(servico);

    return Card(
      color: _cartao,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selecionado ? _dourado : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _alternarServico(servico),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                selecionado ? Icons.check_box : Icons.check_box_outline_blank,
                color: _dourado,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      servico.nome,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      servico.descricao,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${servico.duracao} • ${servico.precoFormatado}',
                      style: const TextStyle(color: _dourado, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardBarbeiro(BarbeiroModel barbeiro) {
    final selecionado = _barbeiroSelecionado?.id == barbeiro.id;
    return Card(
      color: _cartao,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => setState(() => _barbeiroSelecionado = barbeiro),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF49351F),
          child: Icon(Icons.person, color: _dourado),
        ),
        title: Text(barbeiro.nome),
        subtitle: Text(
          '${barbeiro.especialidade}\nAvaliação: ${barbeiro.avaliacao.toStringAsFixed(1)}',
        ),
        isThreeLine: true,
        trailing: Icon(
          selecionado ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: _dourado,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aptos = _barbeiros
        .where((barbeiro) => barbeiro.realizaTodos(_selecao.selecionados))
        .toList();

    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        title: Text(_passoBarbeiro ? 'Escolher Barbeiro' : 'Agendar Horário'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              _passoBarbeiro ? 'Selecione o profissional' : 'Escolha seus serviços',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _passoBarbeiro
                  ? 'Mostramos apenas quem realiza todos os serviços escolhidos.'
                  : 'Toque para marcar ou desmarcar. Você pode escolher vários.',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 22),
            if (!_passoBarbeiro) ...[
              for (final servico in _servicos) _cardServico(servico),
            ] else ...[
              const Text(
                'Serviços escolhidos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              for (final servico in _selecao.selecionados)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(servico.nome),
                  subtitle: Text('${servico.duracaoMinutos} min reservados'),
                  trailing: Text(
                    servico.precoFormatado,
                    style: const TextStyle(color: _dourado),
                  ),
                ),
              const SizedBox(height: 18),
              const Text(
                'Barbeiros disponíveis para estes serviços',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              for (final barbeiro in aptos) _cardBarbeiro(barbeiro),
              if (aptos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Nenhum profissional realiza todos os serviços escolhidos. '
                    'Volte e altere a seleção.',
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _passoBarbeiro = false;
                  _barbeiroSelecionado = null;
                }),
                icon: const Icon(Icons.arrow_back),
                label: const Text('ALTERAR SERVIÇOS'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: const Color(0xFF252525),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${_selecao.quantidade} serviço(s) selecionado(s)'),
                  Text(
                    'R\$ ${_selecao.precoTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: const TextStyle(
                      color: _dourado,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Duração reservada: ${_selecao.duracaoTotal} min'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: !_passoBarbeiro
                      ? (_selecao.quantidade > 0 ? _continuar : null)
                      : (_barbeiroSelecionado != null ? _continuar : null),
                  icon: Icon(
                    _passoBarbeiro ? Icons.calendar_month : Icons.person_search,
                  ),
                  label: Text(
                    _passoBarbeiro ? 'CONTINUAR PARA DATA E HORÁRIO' : 'ESCOLHER BARBEIRO',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _dourado,
                    foregroundColor: _fundo,
                    padding: const EdgeInsets.symmetric(vertical: 16),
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

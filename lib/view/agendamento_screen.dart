import 'package:flutter/material.dart';
import '../service/avaliacao_service.dart';

import '../controller/barbeiro_controller.dart';
import '../controller/selecao_servicos_controller.dart';
import '../controller/servico_controller.dart';
import '../core/horario_barbearia.dart';
import '../model/agendamento_model.dart';
import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import '../service/agenda_app_service.dart';
import '../service/catalogo_service.dart';

class AgendamentoScreen extends StatefulWidget {
  const AgendamentoScreen({super.key});

  @override
  State<AgendamentoScreen> createState() => _AgendamentoScreenState();
}

class _AgendamentoScreenState extends State<AgendamentoScreen> {
  static const Color _dourado = Color(0xFFD9AB62);
  static const Color _fundo = Color(0xFF171717);
  static const Color _cartao = Color(0xFF292929);

  SelecaoServicosController _selecao = SelecaoServicosController();
  List<ServicoModel> _servicos = ServicoController.listarServicos();
  List<BarbeiroModel> _barbeiros = BarbeiroController.listarBarbeiros();

  @override
  void initState() {
    super.initState();
    _recarregarCatalogo();
  }

  Future<void> _recarregarCatalogo() async {
    try {
      final catalogo = await CatalogoService.buscar().timeout(
        const Duration(seconds: 6),
      );
      if (!mounted) return;
      final tinhaSelecao =
          _selecao.quantidade > 0 || _barbeiroSelecionado != null;
      CatalogoService.aplicar(catalogo);
      setState(() {
        _selecao = SelecaoServicosController();
        _servicos = ServicoController.listarServicos();
        _barbeiros = BarbeiroController.listarBarbeiros();
        _barbeiroSelecionado = null;
        _dataSelecionada = null;
        _horarioSelecionado = null;
        _horarios = [];
        _etapa = 0;
      });
      if (tinhaSelecao) {
        _avisar('Catálogo atualizado. Selecione os serviços novamente.');
      }
    } catch (_) {
      // Mantém os dados já carregados quando o catálogo está indisponível.
    }
  }

  // 0 = serviços, 1 = barbeiro, 2 = data/horário, 3 = confirmação.
  int _etapa = 0;
  BarbeiroModel? _barbeiroSelecionado;
  DateTime? _dataSelecionada;
  DateTime? _horarioSelecionado;
  AgendamentoModel? _reservaConfirmada;
  List<DateTime> _horarios = [];
  bool _carregandoHorarios = false;
  bool _confirmando = false;
  String? _erroHorarios;

  String _dataFormatada(DateTime data) {
    String dois(int valor) => valor.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year}';
  }

  String _horaFormatada(DateTime data) {
    String dois(int valor) => valor.toString().padLeft(2, '0');
    return '${dois(data.hour)}:${dois(data.minute)}';
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  void _alternarServico(ServicoModel servico) {
    final erro = _selecao.alternar(servico);
    if (erro != null) {
      _avisar(erro);
      return;
    }
    setState(() {
      _barbeiroSelecionado = null;
      _dataSelecionada = null;
      _horarioSelecionado = null;
      _horarios = [];
    });
  }

  void _selecionarBarbeiro(BarbeiroModel barbeiro) {
    setState(() {
      // Se o profissional mudar, a data e o horário precisam ser revistos.
      if (_barbeiroSelecionado?.id != barbeiro.id) {
        _dataSelecionada = null;
        _horarioSelecionado = null;
        _horarios = [];
      }
      _barbeiroSelecionado = barbeiro;
    });
  }

  DateTime _proximoDiaAberto(DateTime data) {
    var dia = data;
    while (dia.weekday == DateTime.sunday) {
      dia = dia.add(const Duration(days: 1));
    }
    return dia;
  }

  Future<void> _escolherData() async {
    final agora = AgendaAppService.remotaAtiva
        ? HorarioBarbearia.agora()
        : DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final ultimoDia = hoje.add(const Duration(days: 60));

    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada ?? _proximoDiaAberto(hoje),
      firstDate: hoje,
      lastDate: ultimoDia,
      selectableDayPredicate: (dia) => dia.weekday != DateTime.sunday,
      helpText: 'Selecione a data',
      cancelText: 'CANCELAR',
      confirmText: 'OK',
    );

    if (!mounted || escolhida == null) return;
    setState(() {
      _dataSelecionada = escolhida;
      _horarioSelecionado = null;
    });
    await _atualizarHorarios();
  }

  Future<void> _atualizarHorarios() async {
    final data = _dataSelecionada;
    final barbeiro = _barbeiroSelecionado;
    if (data == null || barbeiro == null) return;
    setState(() {
      _carregandoHorarios = true;
      _erroHorarios = null;
      _horarios = [];
    });
    try {
      final horarios = await AgendaAppService.horariosDisponiveis(
        data: data,
        barbeiroId: barbeiro.id,
        duracaoMinutos: _selecao.duracaoTotal,
      );
      if (mounted && _dataSelecionada == data) {
        setState(() => _horarios = horarios);
      }
    } catch (erro, pilha) {
      debugPrint('Falha ao consultar horários: $erro\n$pilha');
      if (mounted) {
        setState(
          () => _erroHorarios = 'Não foi possível consultar os horários.',
        );
      }
    } finally {
      if (mounted) setState(() => _carregandoHorarios = false);
    }
  }

  void _continuar() {
    if (_etapa == 0) {
      if (_selecao.quantidade == 0) return;
      setState(() => _etapa = 1);
      return;
    }

    if (_etapa == 1) {
      if (_barbeiroSelecionado == null) return;
      setState(() => _etapa = 2);
      return;
    }

    if (_etapa == 2) {
      _confirmar();
    }
  }

  Future<void> _confirmar() async {
    final barbeiro = _barbeiroSelecionado;
    final horario = _horarioSelecionado;
    if (barbeiro == null || horario == null) return;

    setState(() => _confirmando = true);
    AgendamentoModel? reserva;
    try {
      reserva = await AgendaAppService.confirmar(
        barbeiro: barbeiro,
        servicos: _selecao.selecionados,
        inicio: horario,
      );
    } catch (erro, pilha) {
      debugPrint('Falha ao confirmar agendamento: $erro\n$pilha');
      if (mounted) {
        _avisar(
          'Não foi possível confirmar. Atualize os horários e tente novamente.',
        );
      }
      await _atualizarHorarios();
      return;
    } finally {
      if (mounted) setState(() => _confirmando = false);
    }
    if (!mounted) return;

    if (reserva == null) {
      setState(() => _horarioSelecionado = null);
      _avisar('Esse horário não está mais disponível. Selecione outro.');
      await _atualizarHorarios();
      return;
    }

    setState(() {
      _reservaConfirmada = reserva;
      _etapa = 3;
    });
  }

  void _voltarEtapa() {
    if (_etapa == 2) {
      setState(() {
        _etapa = 1;
        _horarioSelecionado = null;
      });
    } else if (_etapa == 1) {
      setState(() => _etapa = 0);
    }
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
        onTap: () => _selecionarBarbeiro(barbeiro),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF49351F),
          child: Icon(Icons.person, color: _dourado),
        ),
        title: Text(barbeiro.nome),
        subtitle: Text(
          '${barbeiro.especialidade}\nAvaliação: ${AvaliacaoService.media(barbeiro.id)?.toStringAsFixed(1) ?? 'Sem avaliações'}',
        ),
        isThreeLine: true,
        trailing: Icon(
          selecionado
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
          color: _dourado,
        ),
      ),
    );
  }

  Widget _resumoServicos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
      ],
    );
  }

  Widget _etapaDataHorario() {
    final barbeiro = _barbeiroSelecionado!;
    final horarios = _horarios;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Profissional: ${barbeiro.nome}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text('Tempo necessário: ${_selecao.duracaoTotal} minutos'),
        const SizedBox(height: 16),
        const Text(
          'As vagas respeitam o funcionamento da barbearia, os feriados '
          'e o expediente do profissional.',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _escolherData,
          icon: const Icon(Icons.calendar_month),
          label: Text(
            _dataSelecionada == null
                ? 'SELECIONAR DATA'
                : 'DATA: ${_dataFormatada(_dataSelecionada!)}',
          ),
        ),
        const SizedBox(height: 20),
        if (_dataSelecionada != null) ...[
          const Text(
            'Horários disponíveis',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'As opções têm intervalo de ${_selecao.duracaoTotal} minutos, '
            'conforme os serviços escolhidos. Só aparecem horários que '
            'comportam o atendimento inteiro.',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 14),
          if (_carregandoHorarios)
            const Center(child: CircularProgressIndicator())
          else if (_erroHorarios != null)
            TextButton(
              onPressed: _atualizarHorarios,
              child: Text('$_erroHorarios TENTAR NOVAMENTE'),
            )
          else if (horarios.isEmpty)
            const Card(
              color: _cartao,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Nenhum horário livre para esta data. '
                  'Selecione outro dia.',
                ),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final horario in horarios)
                  ChoiceChip(
                    label: Text(_horaFormatada(horario)),
                    selected: _horarioSelecionado == horario,
                    selectedColor: _dourado,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      color: _horarioSelecionado == horario
                          ? _fundo
                          : Colors.white,
                    ),
                    onSelected: (_) {
                      setState(() => _horarioSelecionado = horario);
                    },
                  ),
              ],
            ),
          const SizedBox(height: 18),
          if (_horarioSelecionado != null)
            Card(
              color: const Color(0xFF352D22),
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: _dourado),
                title: Text('Início: ${_horaFormatada(_horarioSelecionado!)}'),
                subtitle: Text(
                  'Término previsto: ${_horaFormatada(_horarioSelecionado!.add(Duration(minutes: _selecao.duracaoTotal)))}',
                ),
              ),
            ),
        ],
        const SizedBox(height: 24),
        _resumoServicos(),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _voltarEtapa,
          icon: const Icon(Icons.arrow_back),
          label: const Text('ALTERAR BARBEIRO'),
        ),
      ],
    );
  }

  Widget _telaConfirmacao() {
    final reserva = _reservaConfirmada!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        const Icon(Icons.check_circle, size: 80, color: _dourado),
        const SizedBox(height: 14),
        const Text(
          'Agendamento registrado!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          AgendaAppService.remotaAtiva
              ? 'Esta reserva está salva na agenda compartilhada.'
              : 'Esta reserva de demonstração fica salva neste aparelho.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 24),
        Card(
          color: _cartao,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Barbeiro: ${reserva.barbeiro.nome}'),
                const SizedBox(height: 10),
                Text('Data: ${_dataFormatada(reserva.inicio)}'),
                const SizedBox(height: 10),
                Text(
                  'Horário: ${_horaFormatada(reserva.inicio)} até '
                  '${_horaFormatada(reserva.fim)}',
                ),
                const SizedBox(height: 10),
                Text('Duração: ${reserva.duracaoMinutos} minutos'),
                const SizedBox(height: 10),
                Text(
                  'Serviços: ${reserva.servicos.map((s) => s.nome).join(', ')}',
                ),
                const SizedBox(height: 10),
                Text(
                  'Total: R\$ ${reserva.precoTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(
                    color: _dourado,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: _dourado,
            foregroundColor: _fundo,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('VOLTAR'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final aptos = _barbeiros
        .where((barbeiro) => barbeiro.realizaTodos(_selecao.selecionados))
        .toList();

    final titulos = [
      'Agendar Horário',
      'Escolher Barbeiro',
      'Data e Horário',
      'Confirmação',
    ];

    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        title: Text(titulos[_etapa]),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_etapa == 0) ...[
              const Text(
                'Escolha seus serviços',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Toque para marcar ou desmarcar. Você pode escolher vários.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 22),
              for (final servico in _servicos) _cardServico(servico),
            ] else if (_etapa == 1) ...[
              const Text(
                'Selecione o profissional',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Mostramos apenas quem realiza todos os serviços escolhidos.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 22),
              _resumoServicos(),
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
                onPressed: _voltarEtapa,
                icon: const Icon(Icons.arrow_back),
                label: const Text('ALTERAR SERVIÇOS'),
              ),
            ] else if (_etapa == 2) ...[
              const Text(
                'Escolha a data e o horário',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              _etapaDataHorario(),
            ] else ...[
              _telaConfirmacao(),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _etapa == 3
          ? null
          : SafeArea(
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
                        Text(
                          '${_selecao.quantidade} serviço(s) selecionado(s)',
                        ),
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
                      child: Text(
                        'Duração reservada: ${_selecao.duracaoTotal} min',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            !_confirmando &&
                                ((_etapa == 0 && _selecao.quantidade > 0) ||
                                    (_etapa == 1 &&
                                        _barbeiroSelecionado != null) ||
                                    (_etapa == 2 &&
                                        _horarioSelecionado != null))
                            ? _continuar
                            : null,
                        icon: Icon(
                          _etapa == 0
                              ? Icons.person_search
                              : _etapa == 1
                              ? Icons.calendar_month
                              : Icons.check,
                        ),
                        label: Text(
                          _etapa == 0
                              ? 'ESCOLHER BARBEIRO'
                              : _etapa == 1
                              ? 'CONTINUAR PARA DATA E HORÁRIO'
                              : 'CONFIRMAR AGENDAMENTO',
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

import 'package:flutter/material.dart';

import '../core/horario_barbearia.dart';
import '../model/funcionamento_model.dart';
import '../service/funcionamento_service.dart';

class GerenciarFuncionamentoScreen extends StatefulWidget {
  const GerenciarFuncionamentoScreen({super.key});

  @override
  State<GerenciarFuncionamentoScreen> createState() =>
      _GerenciarFuncionamentoScreenState();
}

class _GerenciarFuncionamentoScreenState
    extends State<GerenciarFuncionamentoScreen> {
  static const _dias = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
  ];
  final _horarios = <int, List<int>>{};
  final _feriados = <int>{};
  bool _carregando = true;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final dados = await FuncionamentoService.buscar();
      if (!mounted) return;
      setState(() {
        _horarios
          ..clear()
          ..addAll(
            dados.horarios.map((dia, faixa) => MapEntry(dia, [...faixa])),
          );
        _feriados
          ..clear()
          ..addAll(dados.feriados);
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = 'Não foi possível carregar o funcionamento.';
          _carregando = false;
        });
      }
    }
  }

  String _hora(int minutos) =>
      '${(minutos ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutos % 60).toString().padLeft(2, '0')}';

  String _data(int codigo) =>
      '${(codigo % 100).toString().padLeft(2, '0')}/'
      '${((codigo ~/ 100) % 100).toString().padLeft(2, '0')}/'
      '${codigo ~/ 10000}';

  Future<void> _editarHora(int dia, bool abertura) async {
    final faixa = _horarios[dia];
    if (faixa == null) return;
    final atual = faixa[abertura ? 0 : 1];
    final escolhida = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: atual ~/ 60, minute: atual % 60),
    );
    if (escolhida == null || !mounted) return;
    final minutos = escolhida.hour * 60 + escolhida.minute;
    final limite = dia == 6 ? 840 : 1140;
    if (minutos % 5 != 0 ||
        minutos < 510 ||
        minutos > limite ||
        (abertura ? minutos >= faixa[1] : minutos <= faixa[0])) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Use intervalos de 5 minutos entre 08:30 e ${_hora(limite)}.',
          ),
        ),
      );
      return;
    }
    setState(
      () =>
          _horarios[dia] = abertura ? [minutos, faixa[1]] : [faixa[0], minutos],
    );
  }

  Future<void> _adicionarFeriado() async {
    final agora = HorarioBarbearia.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final escolhido = await showDatePicker(
      context: context,
      initialDate: hoje,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 730)),
    );
    if (escolhido != null && mounted) {
      setState(
        () => _feriados.add(
          escolhido.year * 10000 + escolhido.month * 100 + escolhido.day,
        ),
      );
    }
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    setState(() => _salvando = true);
    try {
      await FuncionamentoService.salvar(
        FuncionamentoModel(horarios: _horarios, feriados: _feriados),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Funcionamento salvo no Firebase.')),
        );
      }
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar: $erro')),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Funcionamento geral')),
    bottomNavigationBar: _carregando || _erro != null
        ? null
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: Text(_salvando ? 'Salvando...' : 'Salvar funcionamento'),
              ),
            ),
          ),
    body: _carregando
        ? const Center(child: CircularProgressIndicator())
        : _erro != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_erro!),
                TextButton(
                  onPressed: _carregar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Feriados e dias fechados',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Essas datas não oferecem novas vagas para nenhum barbeiro. '
                'Reservas já confirmadas continuam no histórico e precisam ser resolvidas separadamente.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _salvando ? null : _adicionarFeriado,
                icon: const Icon(Icons.event_busy),
                label: const Text('Adicionar data fechada'),
              ),
              for (final dia in _feriados.toList()..sort())
                ListTile(
                  title: Text(_data(dia)),
                  trailing: IconButton(
                    tooltip: 'Remover data fechada',
                    onPressed: _salvando
                        ? null
                        : () => setState(() => _feriados.remove(dia)),
                    icon: const Icon(Icons.close),
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                'Horários da barbearia',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'A agenda também respeita o expediente de cada barbeiro. '
                'Domingo permanece fechado.',
              ),
              const SizedBox(height: 12),
              for (var dia = 1; dia <= 6; dia++)
                Card(
                  color: const Color(0xFF292929),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(_dias[dia - 1]),
                        value: _horarios.containsKey(dia),
                        onChanged: _salvando
                            ? null
                            : (ativo) => setState(() {
                                if (ativo) {
                                  _horarios[dia] = [
                                    ...FuncionamentoModel.padrao[dia]!,
                                  ];
                                } else {
                                  _horarios.remove(dia);
                                }
                              }),
                      ),
                      if (_horarios[dia] case final faixa?)
                        Wrap(
                          spacing: 12,
                          children: [
                            TextButton(
                              onPressed: _salvando
                                  ? null
                                  : () => _editarHora(dia, true),
                              child: Text('Abre ${_hora(faixa[0])}'),
                            ),
                            TextButton(
                              onPressed: _salvando
                                  ? null
                                  : () => _editarHora(dia, false),
                              child: Text('Fecha ${_hora(faixa[1])}'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
  );
}

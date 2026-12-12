import 'package:flutter/material.dart';

import '../core/horario_barbearia.dart';
import '../model/barbeiro_model.dart';
import '../service/agenda_app_service.dart';
import '../service/barbeiro_admin_service.dart';
import '../service/catalogo_service.dart';
import 'gerenciar_barbeiros_screen.dart';
import 'gerenciar_funcionamento_screen.dart';

class GerenciarHorariosScreen extends StatefulWidget {
  const GerenciarHorariosScreen({super.key});

  @override
  State<GerenciarHorariosScreen> createState() =>
      _GerenciarHorariosScreenState();
}

class _GerenciarHorariosScreenState extends State<GerenciarHorariosScreen> {
  CatalogoDados? _catalogo;
  String? _barbeiroId;
  late DateTime _data = _proximoDiaUtil(HorarioBarbearia.agora());
  int _duracao = 40;
  List<DateTime> _horarios = [];
  String? _erro;
  bool _carregandoCatalogo = true;
  bool _consultando = false;
  bool _fechandoDia = false;
  int _numeroConsulta = 0;

  static DateTime _proximoDiaUtil(DateTime agora) {
    var dia = DateTime(
      agora.year,
      agora.month,
      agora.day,
    ).add(const Duration(days: 1));
    while (dia.weekday == DateTime.sunday) {
      dia = dia.add(const Duration(days: 1));
    }
    return dia;
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _numeroConsulta++;
      _carregandoCatalogo = true;
      _consultando = false;
      _horarios = [];
      _erro = null;
    });
    try {
      final catalogo = await BarbeiroAdminService.listar();
      if (!mounted) return;
      final ativos = catalogo.barbeiros.where((b) => b.ativo).toList()
        ..sort((a, b) => a.nome.compareTo(b.nome));
      setState(() {
        _catalogo = catalogo;
        if (!ativos.any((b) => b.id == _barbeiroId)) {
          _barbeiroId = ativos.isEmpty ? null : ativos.first.id;
        }
        _carregandoCatalogo = false;
      });
      await _consultar();
    } catch (_) {
      if (mounted) {
        setState(() {
          _catalogo = null;
          _barbeiroId = null;
          _carregandoCatalogo = false;
          _erro = 'Não foi possível carregar o catálogo.';
        });
      }
    }
  }

  Future<void> _consultar() async {
    final barbeiroId = _barbeiroId;
    final consulta = ++_numeroConsulta;
    if (barbeiroId == null) return;
    final data = _data;
    final duracao = _duracao;
    setState(() {
      _consultando = true;
      _erro = null;
      _horarios = [];
    });
    try {
      final horarios = await AgendaAppService.horariosDisponiveis(
        data: data,
        barbeiroId: barbeiroId,
        duracaoMinutos: duracao,
      );
      if (mounted && consulta == _numeroConsulta) {
        setState(() => _horarios = horarios);
      }
    } catch (_) {
      if (mounted && consulta == _numeroConsulta) {
        setState(() => _erro = 'Não foi possível consultar a agenda.');
      }
    } finally {
      if (mounted && consulta == _numeroConsulta) {
        setState(() => _consultando = false);
      }
    }
  }

  Future<void> _escolherData() async {
    final agora = HorarioBarbearia.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
      selectableDayPredicate: (dia) => dia.weekday != DateTime.sunday,
    );
    if (escolhida == null || !mounted) return;
    setState(() => _data = escolhida);
    await _consultar();
  }

  String _hora(DateTime data) =>
      '${data.hour.toString().padLeft(2, '0')}:'
      '${data.minute.toString().padLeft(2, '0')}';

  String _dataFormatada(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  Future<void> _fecharDia() async {
    if (_fechandoDia) return;
    final data = _data;
    setState(() => _fechandoDia = true);
    try {
      await BarbeiroAdminService.fecharDiaParaTodos(data);
      await _carregar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Barbearia fechada em ${_dataFormatada(data)}.'),
          ),
        );
      }
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível fechar o dia: $erro')),
        );
      }
    } finally {
      if (mounted) setState(() => _fechandoDia = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final barbeiros = _catalogo?.barbeiros.where((b) => b.ativo).toList() ?? [];
    barbeiros.sort((a, b) => a.nome.compareTo(b.nome));
    final diaFechado =
        _catalogo?.barbeiros.isNotEmpty == true &&
        _catalogo!.barbeiros.every(
          (barbeiro) =>
              barbeiro.folgas.contains(BarbeiroModel.codigoData(_data)),
        );
    BarbeiroModel? barbeiro;
    for (final item in barbeiros) {
      if (item.id == _barbeiroId) {
        barbeiro = item;
        break;
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerenciar horários'),
        actions: [
          IconButton(
            tooltip: 'Atualizar agenda',
            onPressed: _carregandoCatalogo ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _carregandoCatalogo
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Disponibilidade por profissional',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mostra vagas livres da agenda compartilhada, considerando expediente, pausas, folgas, bloqueios e reservas.',
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GerenciarFuncionamentoScreen(),
                      ),
                    );
                    if (mounted) _carregar();
                  },
                  icon: const Icon(Icons.storefront),
                  label: const Text('Horários gerais e feriados'),
                ),
                const SizedBox(height: 12),
                if (barbeiros.isEmpty && _erro == null)
                  const Text('Nenhum barbeiro ativo cadastrado.'),
                if (barbeiros.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey(_barbeiroId),
                    initialValue: _barbeiroId,
                    decoration: const InputDecoration(labelText: 'Barbeiro'),
                    items: [
                      for (final item in barbeiros)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text(item.nome),
                        ),
                    ],
                    onChanged: (id) {
                      if (id == null) return;
                      setState(() => _barbeiroId = id);
                      _consultar();
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _fechandoDia ? null : _escolherData,
                    icon: const Icon(Icons.calendar_month),
                    label: Text('Data: ${_dataFormatada(_data)}'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _duracao,
                    decoration: const InputDecoration(
                      labelText: 'Duração do atendimento',
                    ),
                    items: [
                      for (var minutos = 5; minutos <= 95; minutos += 5)
                        DropdownMenuItem(
                          value: minutos,
                          child: Text('$minutos minutos'),
                        ),
                    ],
                    onChanged: (minutos) {
                      if (minutos == null) return;
                      setState(() => _duracao = minutos);
                      _consultar();
                    },
                  ),
                  if (barbeiro != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      barbeiro.horarios[_data.weekday] == null
                          ? 'Sem expediente neste dia.'
                          : 'Expediente: ${_horaDoMinuto(barbeiro.horarios[_data.weekday]![0])}–${_horaDoMinuto(barbeiro.horarios[_data.weekday]![1])}',
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_consultando)
                    const Center(child: CircularProgressIndicator())
                  else if (_erro == null) ...[
                    Text('${_horarios.length} horários disponíveis'),
                    const SizedBox(height: 12),
                    if (_horarios.isEmpty)
                      const Text(
                        'Nenhum horário livre para esta duração e data.',
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final horario in _horarios)
                          Chip(label: Text(_hora(horario))),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text(
                    'Fechamento da barbearia',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Adiciona este dia às folgas de todos os barbeiros cadastrados. '
                    'O fechamento é recusado se houver reservas confirmadas. '
                    'Para reabrir, remova a folga na edição de cada barbeiro.',
                  ),
                  const SizedBox(height: 12),
                  if (diaFechado)
                    const Text('Todos os barbeiros estão de folga nesta data.'),
                  OutlinedButton.icon(
                    onPressed: _fechandoDia || diaFechado ? null : _fecharDia,
                    icon: const Icon(Icons.event_busy),
                    label: Text(
                      _fechandoDia
                          ? 'Fechando dia...'
                          : 'Fechar ${_dataFormatada(_data)} para todos',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const GerenciarBarbeirosScreen(),
                        ),
                      );
                      if (mounted) _carregar();
                    },
                    icon: const Icon(Icons.edit_calendar),
                    label: const Text('Editar expediente e bloqueios'),
                  ),
                ],
                if (_erro != null) ...[
                  Text(_erro!, style: const TextStyle(color: Colors.redAccent)),
                  TextButton(
                    onPressed: _carregar,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ],
            ),
    );
  }

  String _horaDoMinuto(int minuto) =>
      '${(minuto ~/ 60).toString().padLeft(2, '0')}:'
      '${(minuto % 60).toString().padLeft(2, '0')}';
}

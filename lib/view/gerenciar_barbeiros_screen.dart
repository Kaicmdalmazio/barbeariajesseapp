import 'package:flutter/material.dart';

import '../model/barbeiro_model.dart';
import '../model/servico_model.dart';
import '../service/barbeiro_admin_service.dart';
import '../service/catalogo_service.dart';

class GerenciarBarbeirosScreen extends StatefulWidget {
  const GerenciarBarbeirosScreen({super.key});

  @override
  State<GerenciarBarbeirosScreen> createState() =>
      _GerenciarBarbeirosScreenState();
}

class _GerenciarBarbeirosScreenState extends State<GerenciarBarbeirosScreen> {
  late Future<CatalogoDados> _catalogo = BarbeiroAdminService.listar();

  void _atualizar() =>
      setState(() => _catalogo = BarbeiroAdminService.listar());

  Future<void> _editar(
    BarbeiroModel? barbeiro,
    List<ServicoModel> servicos,
  ) async {
    final salvo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _EditarBarbeiroScreen(barbeiro: barbeiro, servicos: servicos),
      ),
    );
    if (salvo == true) _atualizar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Gerenciar barbeiros')),
    body: FutureBuilder<CatalogoDados>(
      future: _catalogo,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (estado.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível carregar os barbeiros.'),
                TextButton(
                  onPressed: _atualizar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final dados = estado.data!;
        final barbeiros = [...dados.barbeiros]
          ..sort((a, b) => a.nome.compareTo(b.nome));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: () => _editar(null, dados.servicos),
              icon: const Icon(Icons.person_add),
              label: const Text('Cadastrar barbeiro'),
            ),
            const SizedBox(height: 16),
            for (final barbeiro in barbeiros)
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  title: Text(barbeiro.nome),
                  subtitle: Text(barbeiro.ativo ? 'Ativo' : 'Inativo'),
                  trailing: const Icon(Icons.edit, color: Color(0xFFD9AB62)),
                  onTap: () => _editar(barbeiro, dados.servicos),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _EditarBarbeiroScreen extends StatefulWidget {
  final BarbeiroModel? barbeiro;
  final List<ServicoModel> servicos;

  const _EditarBarbeiroScreen({required this.barbeiro, required this.servicos});

  @override
  State<_EditarBarbeiroScreen> createState() => _EditarBarbeiroScreenState();
}

class _EditarBarbeiroScreenState extends State<_EditarBarbeiroScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.barbeiro?.nome ?? '');
  late final _telefone = TextEditingController(
    text: widget.barbeiro?.telefone ?? '',
  );
  late final _whatsapp = TextEditingController(
    text: widget.barbeiro?.whatsapp ?? '',
  );
  late final _descricao = TextEditingController(
    text: widget.barbeiro?.descricao ?? '',
  );
  late final _foto = TextEditingController(
    text: widget.barbeiro?.fotoUrl ?? '',
  );
  late final Set<String> _ids = {...?widget.barbeiro?.idsServicos};
  late bool _ativo = widget.barbeiro?.ativo ?? true;
  late final Map<int, List<int>> _horarios = {
    ...widget.barbeiro?.horarios ?? BarbeiroModel.horarioPadrao,
  };
  late final Map<int, List<int>> _pausas = {...?widget.barbeiro?.pausas};
  late final Set<int> _folgas = {...?widget.barbeiro?.folgas};
  bool _salvando = false;

  static const _dias = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
  ];

  String _hora(int minutos) =>
      '${(minutos ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutos % 60).toString().padLeft(2, '0')}';

  Future<void> _mudarHorario(int dia, bool pausa, bool inicio) async {
    final faixa = pausa ? _pausas[dia] : _horarios[dia];
    if (faixa == null) return;
    final minutos = faixa[inicio ? 0 : 1];
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutos ~/ 60, minute: minutos % 60),
    );
    if (escolhido == null || !mounted) return;
    final novo = escolhido.hour * 60 + escolhido.minute;
    setState(() {
      final destino = pausa ? _pausas : _horarios;
      destino[dia] = [inicio ? novo : faixa[0], inicio ? faixa[1] : novo];
    });
  }

  Future<void> _adicionarFolga() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: hoje,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
    );
    if (data != null && mounted) {
      setState(() => _folgas.add(BarbeiroModel.codigoData(data)));
    }
  }

  Widget _linhaDia(int dia) {
    final faixa = _horarios[dia];
    final pausa = _pausas[dia];
    return Card(
      color: const Color(0xFF292929),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(_dias[dia - 1]),
            value: faixa != null,
            onChanged: _salvando
                ? null
                : (valor) => setState(() {
                    if (valor) {
                      _horarios[dia] = [...BarbeiroModel.horarioPadrao[dia]!];
                    } else {
                      _horarios.remove(dia);
                      _pausas.remove(dia);
                    }
                  }),
          ),
          if (faixa != null) ...[
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _salvando
                      ? null
                      : () => _mudarHorario(dia, false, true),
                  child: Text('Abre ${_hora(faixa[0])}'),
                ),
                TextButton(
                  onPressed: _salvando
                      ? null
                      : () => _mudarHorario(dia, false, false),
                  child: Text('Fecha ${_hora(faixa[1])}'),
                ),
              ],
            ),
            SwitchListTile(
              title: const Text('Pausa'),
              value: pausa != null,
              onChanged: _salvando
                  ? null
                  : (valor) => setState(() {
                      if (valor) {
                        _pausas[dia] = [720, 780];
                      } else {
                        _pausas.remove(dia);
                      }
                    }),
            ),
            if (pausa != null)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _salvando
                        ? null
                        : () => _mudarHorario(dia, true, true),
                    child: Text('Início ${_hora(pausa[0])}'),
                  ),
                  TextButton(
                    onPressed: _salvando
                        ? null
                        : () => _mudarHorario(dia, true, false),
                    child: Text('Fim ${_hora(pausa[1])}'),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    _whatsapp.dispose();
    _descricao.dispose();
    _foto.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await BarbeiroAdminService.salvar(
        atual: widget.barbeiro,
        nome: _nome.text,
        telefone: _telefone.text,
        whatsapp: _whatsapp.text,
        descricao: _descricao.text,
        fotoUrl: _foto.text,
        idsServicos: _ids,
        ativo: _ativo,
        servicos: widget.servicos,
        horarios: _horarios,
        pausas: _pausas,
        folgas: _folgas,
      );
      if (mounted) Navigator.pop(context, true);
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
    appBar: AppBar(
      title: Text(
        widget.barbeiro == null ? 'Novo barbeiro' : 'Editar barbeiro',
      ),
    ),
    body: Form(
      key: _formulario,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _nome,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Nome'),
            validator: (valor) => valor == null || valor.trim().isEmpty
                ? 'Informe o nome.'
                : null,
          ),
          TextFormField(
            controller: _telefone,
            maxLength: 30,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Telefone'),
          ),
          TextFormField(
            controller: _whatsapp,
            maxLength: 18,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'WhatsApp',
              hintText: '55 + DDD + número',
            ),
          ),
          TextFormField(
            controller: _descricao,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Descrição'),
          ),
          TextFormField(
            controller: _foto,
            maxLength: 1000,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Link da foto (HTTPS)',
              helperText: 'A foto deve estar publicada em um endereço HTTPS.',
            ),
          ),
          const SizedBox(height: 12),
          const Text('Serviços realizados'),
          for (final servico in widget.servicos.where((s) => s.ativo))
            CheckboxListTile(
              title: Text(servico.nome),
              value: _ids.contains(servico.id),
              onChanged: _salvando
                  ? null
                  : (valor) => setState(() {
                      if (valor == true) {
                        _ids.add(servico.id);
                      } else {
                        _ids.remove(servico.id);
                      }
                    }),
            ),
          const SizedBox(height: 16),
          const Text('Dias e horários de trabalho'),
          for (var dia = 1; dia <= 6; dia++) _linhaDia(dia),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _salvando ? null : _adicionarFolga,
            icon: const Icon(Icons.event_busy),
            label: const Text('Adicionar folga'),
          ),
          for (final data in _folgas.toList()..sort())
            ListTile(
              title: Text(
                '${(data % 100).toString().padLeft(2, '0')}/'
                '${((data ~/ 100) % 100).toString().padLeft(2, '0')}/'
                '${data ~/ 10000}',
              ),
              trailing: IconButton(
                tooltip: 'Remover folga',
                onPressed: _salvando
                    ? null
                    : () => setState(() => _folgas.remove(data)),
                icon: const Icon(Icons.close),
              ),
            ),
          SwitchListTile(
            title: const Text('Barbeiro ativo'),
            subtitle: const Text('Inativos não recebem novos agendamentos.'),
            value: _ativo,
            onChanged: _salvando
                ? null
                : (valor) => setState(() => _ativo = valor),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: Text(_salvando ? 'Salvando...' : 'Salvar barbeiro'),
          ),
        ],
      ),
    ),
  );
}

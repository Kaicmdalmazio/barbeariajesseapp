import 'package:flutter/material.dart';

import '../model/servico_model.dart';
import '../service/catalogo_service.dart';
import '../service/servico_admin_service.dart';

class GerenciarServicosScreen extends StatefulWidget {
  const GerenciarServicosScreen({super.key});

  @override
  State<GerenciarServicosScreen> createState() =>
      _GerenciarServicosScreenState();
}

class _GerenciarServicosScreenState extends State<GerenciarServicosScreen> {
  late Future<CatalogoDados> _catalogo = ServicoAdminService.listar();

  void _atualizar() => setState(() => _catalogo = ServicoAdminService.listar());

  Future<void> _editar(ServicoModel? servico) async {
    final salvo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _EditarServicoScreen(servico: servico)),
    );
    if (salvo == true) _atualizar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Gerenciar serviços')),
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
                const Text('Não foi possível carregar os serviços.'),
                TextButton(
                  onPressed: _atualizar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final servicos = [...estado.data!.servicos]
          ..sort((a, b) => a.nome.compareTo(b.nome));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: () => _editar(null),
              icon: const Icon(Icons.add),
              label: const Text('Cadastrar serviço'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Serviços novos precisam ser atribuídos a um barbeiro em Gerenciar barbeiros.',
            ),
            const SizedBox(height: 16),
            for (final servico in servicos)
              Card(
                color: const Color(0xFF292929),
                child: ListTile(
                  title: Text(servico.nome),
                  subtitle: Text(
                    '${servico.precoFormatado} • ${servico.duracaoMinutos} min • '
                    '${servico.ativo ? 'Ativo' : 'Inativo'}',
                  ),
                  trailing: const Icon(Icons.edit, color: Color(0xFFD9AB62)),
                  onTap: servico.idsComponentes.isEmpty
                      ? () => _editar(servico)
                      : null,
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _EditarServicoScreen extends StatefulWidget {
  final ServicoModel? servico;

  const _EditarServicoScreen({required this.servico});

  @override
  State<_EditarServicoScreen> createState() => _EditarServicoScreenState();
}

class _EditarServicoScreenState extends State<_EditarServicoScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.servico?.nome ?? '');
  late final _descricao = TextEditingController(
    text: widget.servico?.descricao ?? '',
  );
  late final _preco = TextEditingController(
    text: widget.servico?.preco.toStringAsFixed(2).replaceAll('.', ',') ?? '',
  );
  late final _minutos = TextEditingController(
    text: widget.servico?.duracaoMinutos.toString() ?? '',
  );
  late final _duracao = TextEditingController(
    text: widget.servico?.duracao ?? '',
  );
  late bool _ativo = widget.servico?.ativo ?? true;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _preco.dispose();
    _minutos.dispose();
    _duracao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await ServicoAdminService.salvar(
        atual: widget.servico,
        nome: _nome.text,
        descricao: _descricao.text,
        preco: _preco.text,
        duracao: _duracao.text,
        duracaoMinutos: _minutos.text,
        ativo: _ativo,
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
      title: Text(widget.servico == null ? 'Novo serviço' : 'Editar serviço'),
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
            controller: _descricao,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Descrição'),
          ),
          TextFormField(
            controller: _preco,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Preço (R\$)',
              hintText: '45,00',
            ),
            validator: (valor) => valor == null || valor.trim().isEmpty
                ? 'Informe o preço.'
                : null,
          ),
          TextFormField(
            controller: _minutos,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Duração usada na agenda (minutos)',
              helperText: 'De 5 a 95 minutos, de 5 em 5.',
            ),
            validator: (valor) => valor == null || valor.trim().isEmpty
                ? 'Informe a duração.'
                : null,
          ),
          TextFormField(
            controller: _duracao,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Duração exibida ao cliente',
              hintText: '30 a 40 minutos',
            ),
            validator: (valor) => valor == null || valor.trim().isEmpty
                ? 'Informe o texto da duração.'
                : null,
          ),
          SwitchListTile(
            title: const Text('Serviço ativo'),
            subtitle: const Text('Inativos não recebem novos agendamentos.'),
            value: _ativo,
            onChanged: _salvando
                ? null
                : (valor) => setState(() => _ativo = valor),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: Text(_salvando ? 'Salvando...' : 'Salvar serviço'),
          ),
        ],
      ),
    ),
  );
}

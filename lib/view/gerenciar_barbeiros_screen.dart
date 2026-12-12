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
  bool _salvando = false;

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

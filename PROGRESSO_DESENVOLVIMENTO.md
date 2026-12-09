# Progresso do desenvolvimento — Jessé Barbearia

Atualizado em 09/12/2026. Projeto Flutter existente, branch `feat/continuacao-barbearia`.

## Estado encontrado

- `lib/main.dart` inicia a aplicação e carrega agendamentos e avaliações locais. Há dez telas em `lib/view`; `lib/core` ainda não existe.
- `ServicoController` e `BarbeiroController` fornecem os dados usados no catálogo e no agendamento. Os cinco serviços e seus preços permanecem como informados no pedido.
- `SelecaoServicosController` soma preço e duração e impede selecionar um combo junto com um de seus componentes.
- `AgendaService` compartilha as reservas entre Agendamento e Meus Agendamentos, verifica sobreposição e salva dados em `shared_preferences` no aparelho. Cancelar libera o horário. Isso ainda não sincroniza dispositivos.
- Meus Agendamentos mostra próximas reservas e histórico, serviços, barbeiro, data, horário, duração, preço e cancelamento com confirmação. O status “Concluído” é inferido quando o horário termina; ainda não há confirmação administrativa de atendimento.
- Login apenas valida o formulário e abre a Home. Cadastro valida campos, mas não cria conta. Perfil usa dados de exemplo, mantidos só enquanto a tela está aberta. Sair retorna ao login. Nenhuma reserva tem identificador de cliente.
- A tela de barbeiros mostra notas locais após atendimento e botão de WhatsApp que ainda exibe aviso. Contatos dos barbeiros são fictícios. Localização usa endereço e horários de exemplo; a rota abre um aplicativo externo para esse endereço de exemplo.
- Home, Serviços, Agendamento, Meus Agendamentos e Perfil estão conectados. Antes desta revisão, o menu Serviços do Perfil exibia apenas aviso; foi corrigido.
- Há textos e botões de demonstração em recuperação/alteração de senha, contato, cadastro e alguns detalhes da localização. Não devem ser apresentados como recursos concluídos.

## Etapas

1. **Revisão e estabilização: concluída nesta sessão.** Corrigido o teste padrão que referia `MyApp`, conferida navegação, removidas cópias fixas de nomes/preços na Home, ajustado o texto de confirmação da reserva e adicionados testes de seleção e agenda.
2. **Meus Agendamentos: parcialmente concluída.** Exibição, histórico, preço/duração, cancelamento e nova reserva funcionam com a mesma fonte de dados. Falta filtrar por cliente autenticado e confirmar explicitamente a conclusão de um atendimento.
3. **Autenticação e persistência centralizada: pendente.** O armazenamento local atual serve ao protótipo, mas não garante disponibilidade compartilhada entre clientes.
4. **Painel e acesso do administrador: pendente.** Não criar acesso administrativo apenas visual; depende da autorização da etapa 3.
5. **Gerenciamento de barbeiros: pendente.**
6. **Gerenciamento de serviços: pendente.**
7. **Gerenciamento de horários: pendente.**
8. **Gerenciamento de agendamentos: pendente.**
9. **Revisão da interface: pendente.**
10. **Testes e finalização: em andamento.** Há testes básicos, ainda sem cobertura de autenticação, persistência, autorização e interface administrativa.

## Decisão técnica proposta para a etapa 3

Usar **Supabase Auth + PostgreSQL** com `supabase_flutter`. Auth identifica cliente/administrador; políticas RLS permitem ao cliente acessar apenas seus dados; uma restrição de exclusão de intervalos no PostgreSQL impede duas reservas ativas sobrepostas para o mesmo barbeiro, inclusive entre dispositivos. O aplicativo não deve decidir sozinho se um horário ainda está livre.

Antes de integrar: criar um projeto Supabase; disponibilizar a URL e a chave **publishable** do projeto; configurar autenticação por e-mail, redirecionamento de recuperação de senha, esquema de tabelas, RLS e rotina atômica de reserva; definir quais contas terão perfil administrativo. Senhas e chaves administrativas não entram no aplicativo. Ainda não há projeto ou credenciais fornecidos, portanto nenhuma integração remota foi adicionada. A migração das reservas locais para contas reais precisará de regra específica para evitar atribuir dados de demonstração ao cliente errado.

Referências: [Supabase Flutter](https://supabase.com/docs/guides/getting-started/quickstarts/flutter), [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [restrições de exclusão PostgreSQL](https://www.postgresql.org/docs/current/sql-createtable.html).

## Arquivos criados ou modificados nesta sessão

- `test/widget_test.dart`: substituído teste padrão quebrado por teste do login real.
- `test/agendamento_test.dart`: adicionados testes do combo, cálculo, conflito e cancelamento.
- `lib/view/home_screen.dart`: destaques de serviços e lista de barbeiros passaram a ler os Controllers existentes.
- `lib/view/perfil_screen.dart`: menu Serviços passou a abrir a tela existente.
- `lib/view/agendamento_screen.dart`: confirmação passou a informar corretamente que a reserva fica salva no aparelho.
- `PROGRESSO_DESENVOLVIMENTO.md`: registrado estado real, planejamento e próximos passos.

As mudanças de marca, avaliação, armazenamento local e abertura rápida do app já estavam presentes no diretório de trabalho antes desta sessão; foram preservadas e verificadas.

## Verificações

- Antes da correção: `flutter analyze` apontou `MyApp` inexistente em `test/widget_test.dart`.
- Depois da correção: `flutter test` — 3 testes passaram; `flutter analyze` — nenhum problema.

## Problemas e próxima tarefa exata

O app ainda não possui autenticação real nem backend. A primeira tarefa da etapa 3 é preparar o esquema PostgreSQL de usuários, perfis e reservas, com RLS e prevenção de sobreposição, e integrar Auth ao login/cadastro quando houver um projeto Supabase configurado. Em seguida, associar cada reserva ao ID do cliente, trocar a fonte local pela fonte central e filtrar Meus Agendamentos pelo usuário autenticado.

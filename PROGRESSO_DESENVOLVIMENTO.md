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
3. **Autenticação e persistência centralizada: em desenvolvimento.** Em 09/12/2026, o proprietário escolheu Firebase e informou que ainda não criou o projeto. O código Supabase preparado antes dessa decisão será substituído; ele não representa a integração final. Sem configuração externa, o app continua no modo local.
4. **Painel e acesso do administrador: pendente.** Não criar acesso administrativo apenas visual; depende da autorização da etapa 3.
5. **Gerenciamento de barbeiros: pendente.**
6. **Gerenciamento de serviços: pendente.**
7. **Gerenciamento de horários: pendente.**
8. **Gerenciamento de agendamentos: pendente.**
9. **Revisão da interface: pendente.**
10. **Testes e finalização: em andamento.** Há testes básicos, ainda sem cobertura de autenticação, persistência, autorização e interface administrativa.

## Decisão técnica atual para a etapa 3

Usar Firebase Authentication, Cloud Firestore, Security Rules e uma operação de reserva atômica no backend. O plano está em `FIREBASE_SETUP.md`. A implantação de Cloud Functions exige plano Blaze, portanto custo e alertas de orçamento precisam ser avaliados antes de ativar o serviço. A antiga proposta Supabase abaixo fica como histórico técnico, não como próximo passo.

Usar **Supabase Auth + PostgreSQL** com `supabase_flutter`. Auth identifica cliente/administrador; políticas RLS permitem ao cliente acessar apenas seus dados; uma restrição de exclusão de intervalos no PostgreSQL impede duas reservas ativas sobrepostas para o mesmo barbeiro, inclusive entre dispositivos. O aplicativo não deve decidir sozinho se um horário ainda está livre.

Foi preparada uma migração SQL com perfis, catálogo, agendamentos, avaliações, RLS e funções de reserva/cancelamento. O código Flutter usa Supabase apenas quando `SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` são passados por `--dart-define`. Ainda não há projeto ou credenciais, portanto a integração remota não foi executada. A migração das reservas locais para contas reais precisará de regra específica para evitar atribuir dados de demonstração ao cliente errado. Veja `SUPABASE_SETUP.md`.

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
- Na etapa 3: modo local com Supabase não configurado — 4 testes passaram, análise estática sem erros, APK de depuração compilado e login visto no emulador. O fluxo remoto e a SQL ainda dependem de um projeto Supabase para validação.
- Em 09/12/2026, a execução do Android Studio mostrava o splash do Flutter por vários minutos com `--start-paused`. O processo Android e o serviço Dart estavam ativos, sem erro fatal nos registros. Ao abrir o app sem a pausa, a tela de login Jessé Barbearia apareceu. `flutter run --no-pub -d emulator-5554` compilou, instalou e exibiu o login no mesmo emulador. A falha observada é da sessão de execução/depuração pausada, não da compilação do aplicativo.

## Arquivos da etapa 3

- `lib/core/supabase_config.dart`: lê URL e chave publicável de `--dart-define`.
- `lib/service/auth_service.dart`, `lib/service/catalogo_service.dart`, `lib/service/agenda_remota_service.dart` e `lib/service/avaliacao_remota_service.dart`: autenticam, carregam catálogo e chamam funções SQL da agenda/avaliações.
- `lib/main.dart` e telas de Login, Cadastro, Perfil, Edição de Perfil, Home, Agendamento, Meus Agendamentos e Barbeiros: preservam modo local e usam Supabase quando configurado.
- Models e Controllers de barbeiros e serviços: recebem catálogo remoto e mantêm registros inativos acessíveis ao histórico.
- `supabase/migrations/202612090001_auth_agenda.sql`: esquema e regras de banco ainda sem execução.
- `supabase/seed_demo.sql`: dados fictícios opcionais para testar.
- `SUPABASE_SETUP.md`: configuração necessária e limites.
- `test/catalogo_test.dart`: verifica que itens inativos não aparecem na seleção e continuam acessíveis ao histórico.

## Problemas da etapa 3

- O usuário informou que ainda não criou um projeto Supabase. Não é possível validar autenticação, RLS ou concorrência de reservas entre dispositivos sem ele.
- `flutter pub get` atualiza as dependências, mas termina com aviso de links simbólicos no Windows. O APK Android compilou com `--no-pub` após atualizar o registro dos plugins. Para usar `flutter pub get` e executar pelo Android Studio sem esse aviso, habilitar o Modo de Desenvolvedor do Windows.
- Recuperação de senha ainda precisa de redirecionamento e tela de nova senha. Painel administrador e expedientes individuais continuam pendentes.

## Problemas e próxima tarefa exata

Definir o `applicationId` Android definitivo (o atual é `com.example.barbeshop`), criar o projeto Firebase, registrar o Android, habilitar Authentication por e-mail e Cloud Firestore, e executar `flutterfire configure`. Em seguida, substituir os serviços Supabase por Firebase Auth, Firestore e operações seguras de reserva; remover a dependência, migração e instruções Supabase após a substituição. Validar com duas contas em dois dispositivos: cadastro, login, perfil, reservas simultâneas do mesmo barbeiro, cancelamento, visibilidade por cliente e avaliação. Corrigir divergências antes de declarar a etapa 3 concluída.

# Progresso do desenvolvimento — Jessé Barbearia

Atualizado em 12/12/2026. Projeto Flutter existente na branch
`feat/continuacao-barbearia`.

## Funcionalidades presentes

- Marca Jessé Barbearia, tema escuro e telas de login, cadastro, home, serviços,
  barbeiros, agendamento, meus agendamentos, perfil e localização.
- Seleção múltipla de serviços, preço e duração calculados pelos Controllers
  existentes, prevenção de combo com componente duplicado e escolha de barbeiro.
- Agenda demonstrativa compartilhada entre as telas e persistida neste aparelho
  com `shared_preferences`. Conflitos locais são rejeitados; o cancelamento de
  uma reserva futura libera o horário. Novas reservas guardam o UID da conta
  autenticada, mas ainda não são compartilhadas entre aparelhos.
- Avaliação demonstrativa de barbeiros após atendimento, salva neste aparelho.
- Projeto Firebase `barbearia-2d2a3` no plano Spark. Android registrado como
  `com.jessebarbearia.app`, Authentication por e-mail/senha ativado e Cloud
  Firestore em `southamerica-east1`.
- O app Android usa Firebase Authentication para cadastro, login, logout e
  recuperação de senha. Nome e telefone são gravados em `perfis/{uid}`. As
  regras em `firestore.rules` permitem acesso apenas ao próprio perfil e
  impedem que o cliente altere seu papel para administrador. O catálogo tem
  leitura autenticada; reservas e avaliações remotas permanecem bloqueadas.
- O APK de depuração compilou e abriu a tela de login no emulador Android após
  registrar os plugins nativos Firebase. `flutter analyze --no-pub` não apontou
  problemas e `flutter test --no-pub` passou nos quatro testes disponíveis.
- Contas descartáveis confirmaram cadastro e login no Firebase Auth; as contas
  foram removidas ao fim do teste. As regras publicadas permitiram consultar o
  próprio perfil ausente (404) e bloquearam leitura de outro perfil e tentativa
  de criar papel administrativo (403). A gravação de perfil real ainda precisa
  ser validada no aplicativo.
- `tool/verificar_firebase.ps1` repete essa verificação com uma conta descartável
  e confirmou também a solicitação de recuperação de senha e a remoção ao final.
- O botão Alterar Senha do Perfil agora solicita o link do Firebase para o
  e-mail da conta. O Perfil informa falha de carregamento e oferece nova
  tentativa. A tela Login valida o e-mail e bloqueia solicitações repetidas de
  recuperação enquanto aguarda a resposta.
- Se a conta for criada mas a gravação do perfil falhar, o app informa que o
  perfil está pendente. A tela de perfil oferece edição para concluir os dados.
- A análise estática não encontrou problemas e os quatro testes Flutter
  passaram. A permissão do cache Flutter foi corrigida pelo usuário em uma
  sessão Windows de administrador. `flutter build apk --debug --no-pub` voltou
  a compilar. O novo APK foi instalado no emulador, abriu a Home com uma sessão
  já autenticada e exibiu a tela de Perfil com a opção Alterar Senha, sem erro
  de carregamento. Não foi disparado um e-mail real nesse teste de interface.
- As novas reservas locais de demonstração guardam o UID da conta autenticada.
  Meus Agendamentos e a avaliação mostram apenas reservas dessa conta; cancelar
  uma reserva de outra conta é recusado. Reservas antigas sem UID continuam
  guardadas no aparelho, mas ficam ocultas após o login. Esta separação é local
  e não cria uma agenda compartilhada entre aparelhos. A análise passou, os
  cinco testes passaram e o APK de depuração compilou.
- `CatalogoService` prepara a leitura e validação de serviços e barbeiros no
  Firestore, reutilizando os Controllers existentes. `firestore.rules` permite
  leitura autenticada dessas coleções e bloqueia escrita pelo app. A agenda
  permanece local. Nessa etapa, a análise passou,
  os sete testes passaram e o APK de depuração compilou.
- Os dados locais exibidos agora usam Jessé Antônio de Jesus e João Lucas de
  Souza, ambos aptos a todos os serviços. Corte R$ 45, barba R$ 40,
  sobrancelha R$ 10 e pigmentação R$ 30; durações mantidas. O combo foi
  removido das opções por decisão do usuário. Seus registros antigos continuam
  reconhecidos no histórico, sem atribuí-los aos novos barbeiros.
- O ícone de WhatsApp está preparado para abrir a conversa quando o número for
  cadastrado. Até lá, informa que o contato ainda não foi cadastrado.
- `flutter analyze --no-pub` terminou sem erros, os nove testes passaram e o
  APK de depuração compilou. O APK atualizado foi instalado no emulador; a Home
  exibiu os dois nomes e os preços de corte e barba informados pelo usuário.
- O ícone Android instalado agora usa a logo Jessé Barbearia. O fundo da tela
  de abertura nativa ficou preto para combinar com a marca. O APK compilou e
  a inspeção do pacote confirmou o nome e o recurso da logo como ícone.
- A Home tenta carregar o catálogo Firestore em segundo plano e só substitui
  o catálogo local após validar serviços e barbeiros juntos. Em caso de falha,
  mantém os dados locais. Análise estática sem erros,
  nove testes passaram, APK compilou e abriu a Home no emulador.
- Com autorização explícita do usuário, a regra de leitura autenticada de
  `servicos` e `barbeiros` foi publicada no Firebase. A tentativa anterior
  havia sido recusada pela revisão automática por ampliar o acesso antes dessa
  autorização.
- Os quatro serviços e dois barbeiros foram cadastrados no Firestore conforme
  `tool/catalogo_inicial.json`, sem números de WhatsApp inventados. A análise
  estática passou e os dez testes validaram também essa carga inicial.
- `tool/verificar_firebase.ps1` confirmou no projeto real que o catálogo tem
  os seis documentos, a leitura exige login e a escrita pelo app é recusada.
  O teste também repetiu cadastro, login, recuperação de senha e isolamento de
  perfis; a conta descartável foi removida ao final.
- Após a publicação, `flutter analyze --no-pub` terminou sem problemas e os
  dez testes de `flutter test --no-pub` passaram.
- Cadastro e edição de perfil agora pedem celular brasileiro com DDD e 11
  dígitos. A entrada aceita apenas números e limita o tamanho; a validação
  também ocorre antes de criar a conta ou atualizar o perfil no Firebase.
- O mapa interativo na tela Localização mostra o endereço informado da
  Jessé Barbearia em Colatina, com marcador e atribuição ao OpenStreetMap.
  O botão Como chegar abre a rota no Google Maps. O mapa usa internet; para
  uso em grande escala será preciso revisar as condições do servidor de mapas.
- O funcionamento informado é segunda a sexta das 8h30 às 19h e sábado das
  8h30 às 14h. A agenda local oferece inícios espaçados pela duração total
  dos serviços escolhidos, verifica o atendimento inteiro até o fechamento e
  continua recusando sobreposição com reservas existentes. Esses horários
  serão a base da futura agenda compartilhada.
- O APK atualizado foi instalado no emulador e a tela Localização exibiu ruas,
  marcador, endereço e horários. O plugin Android de cache do mapa foi incluído
  no registrador nativo após a primeira execução mostrar o mapa sem blocos.
- A agenda remota foi testada no emulador local do Firestore com o rascunho de
  `tool/firestore_agenda.rules.draft`: a transação de reserva com ocupação passou,
  a reserva duplicada e a gravação isolada foram recusadas, e o cancelamento
  liberou os blocos. Duas transações simultâneas pelo mesmo horário produziram
  uma única reserva aceita. A leitura da própria reserva passou e a leitura por
  outra conta foi negada. Nenhum dado foi gravado no projeto Firebase real.
  Em 11/12/2026, os 16 testes Flutter passaram, a análise estática não apontou
  problemas e o APK compilou com `--dart-define=AGENDA_REMOTA=true`. As regras
  de escrita ainda não foram publicadas; o modo remoto continua desligado por
  padrão. Os arquivos temporários do emulador foram removidos.
- Com a confirmação do usuário, as regras de escrita da agenda foram publicadas
  no Firestore em 11/12/2026. O Console mostrou a nova versão como ativa.
  `firestore.rules` foi alinhado ao conteúdo publicado. O APK Android com
  `AGENDA_REMOTA=true` foi instalado no emulador: abriu a Home com sessão
  autenticada, carregou a lista compartilhada vazia, mostrou a reserva antiga
  do aparelho separadamente e consultou os horários disponíveis para Jessé.
  Nenhuma reserva real foi criada nesse teste. A agenda remota passou a ser o
  padrão no Android; `--dart-define=AGENDA_REMOTA=false` mantém a demonstração
  local para desenvolvimento. Após essa mudança, `flutter analyze --no-pub`
  terminou sem problemas, os 16 testes passaram e o APK padrão compilou.
  Esse APK foi instalado e abriu a lista da agenda compartilhada no emulador,
  confirmando o modo remoto sem parâmetros extras.
- O emulador Android está em GMT, enquanto a agenda atende Colatina em UTC−3.
  `HorarioBarbearia` agora converte o horário da barbearia para o instante UTC
  gravado no Firestore e de volta para exibição. A disponibilidade, o histórico
  e a avaliação usam o relógio de Colatina no modo remoto. O APK atualizado
  abriu no emulador GMT e consultou os horários de 16/12/2026, começando às
  8h30. `flutter analyze --no-pub` não encontrou problemas, os 17 testes
  passaram e `flutter build apk --debug --no-pub` compilou. A escrita real pelo
  aplicativo ainda não foi testada.

## Arquivos desta entrega

- `lib/model/funcionamento_model.dart`, `lib/service/funcionamento_service.dart`
  e `lib/view/gerenciar_funcionamento_screen.dart`: edição do funcionamento
  semanal e calendário de datas fechadas em `configuracao/funcionamento`.
  O padrão mantém os horários informados pelo usuário; a edição permite
  reduzi-los dentro da grade atual.
- `lib/service/agenda_remota_service.dart`, `lib/core/agenda_regras.dart` e
  `firestore.rules`: vagas e confirmação respeitam os horários gerais e
  feriados. A regra do servidor foi publicada em 12/12/2026; o Console
  confirmou o sucesso da publicação.
- `lib/view/gerenciar_horarios_screen.dart`, `lib/view/agendamento_screen.dart`
  e `lib/view/localizacao_screen.dart`: acesso à configuração e textos que
  acompanham os horários salvos. `test/funcionamento_test.dart` cobre feriado,
  fechamento antecipado e horário padrão. Análise sem problemas, 26 testes
  passaram e o APK de depuração compilou. A tela foi ajustada para deixar o
  calendário no início e o botão Salvar sempre visível no celular.
- O APK atualizado foi instalado no emulador. O painel carregou os horários
  reais informados, o seletor de feriados abriu, e a conta administradora
  gravou no Firebase os horários padrão com o calendário vazio. O app mostrou
  a confirmação e voltou a consultar 15 vagas de 40 minutos para Jessé em
  14/12/2026. Nenhum feriado ou mudança de expediente foi aplicado.
- `tool/verificar_firebase.ps1` confirmou no projeto real que uma conta
  descartável pode ler o funcionamento após login, não pode alterá-lo e que
  a leitura anônima é recusada. A conta descartável foi removida ao final.

- `lib/view/gerenciar_horarios_screen.dart`: painel de disponibilidade por
  barbeiro, data e duração, consultando a mesma agenda compartilhada do cliente.
  Mostra expediente e vagas livres e dá acesso à edição de expediente e bloqueios.
- `lib/service/barbeiro_admin_service.dart` e
  `lib/view/gerenciar_horarios_screen.dart`: fechamento de um dia para todos os
  barbeiros cadastrados por transação. A operação lê as agendas do dia na mesma
  transação e recusa o fechamento se houver horários ocupados. Nenhuma data foi
  fechada no projeto real; o novo fluxo ainda precisa de teste de interface.
  `flutter analyze --no-pub` não encontrou problemas, os 24 testes passaram,
  o APK de depuração compilou e foi instalado no emulador. O Android Studio
  estava minimizado na hora da verificação visual.
- `lib/view/admin_screen.dart`: acesso à nova tela pelo painel administrativo.
  No emulador, em 15/12/2026, Jessé mostrou 13 vagas de 40 minutos após
  descontar uma reserva existente; João mostrou 15 vagas na mesma data.
  `dart analyze`, os 24 testes e o APK de depuração passaram.

- `lib/model/barbeiro_model.dart`, `lib/service/catalogo_service.dart` e
  `lib/service/agenda_app_service.dart`: expediente por dia, pausa e folgas
  por profissional; horários fora dessas faixas são filtrados antes da reserva.
- `lib/view/gerenciar_barbeiros_screen.dart`: bloqueio avulso por data e
  intervalo de 5 minutos, com remoção dos bloqueios do dia.
- `lib/model/barbeiro_model.dart`, `lib/service/catalogo_service.dart` e
  `lib/service/barbeiro_admin_service.dart`: leitura, validação e gravação dos
  blocos indisponíveis no documento do barbeiro.
- `lib/core/agenda_regras.dart`, `lib/service/agenda_service.dart` e
  `lib/service/agenda_remota_service.dart`: a grade começa na abertura
  individual, e a confirmação repete essa validação.
- `lib/view/gerenciar_barbeiros_screen.dart` e
  `lib/service/barbeiro_admin_service.dart`: edição e validação dessa agenda.
- `firestore.rules`: validação do expediente também no servidor preparada
  e publicada em 12/12/2026. O Console confirmou a nova versão ativa. Ainda
  falta testar a gravação de um horário real pelo aplicativo no emulador.
  Após a correção da abertura individual, 22 testes passaram.

- `lib/view/gerenciar_barbeiros_screen.dart` e `lib/view/admin_screen.dart`:
  lista, cadastro e edição dos barbeiros no painel administrativo.
- `lib/service/barbeiro_admin_service.dart`, `lib/model/barbeiro_model.dart` e
  `lib/service/catalogo_service.dart`: gravação protegida por papel no app e
  leitura de contato, descrição e foto; IDs existentes são mantidos.
- `lib/view/home_screen.dart` e `lib/view/barbeiros_screen.dart`: exibem os
  dados atualizados e usam o WhatsApp específico do barbeiro. A tela dos
  barbeiros consulta novamente o catálogo ao abrir.
- `lib/view/agendamento_screen.dart`: consulta novamente o catálogo ao abrir
  e reinicia uma seleção que tenha ficado desatualizada durante a consulta.
- `firestore.rules`: regra administrativa de criação e edição publicada no
  Firebase em 12/12/2026. O Console confirmou a versão ativa; exclusões
  continuam bloqueadas. Não foi feita uma gravação real no catálogo.
  `flutter analyze --no-pub` passou, 19 testes passaram e o APK compilou.

- `lib/view/entrada_screen.dart`, `lib/main.dart`, `lib/view/login_screen.dart`
  e `lib/view/cadastro_screen.dart`: após autenticar, consultam o papel do
  perfil no servidor e direcionam para a área correspondente. A demonstração
  sem Firebase continua abrindo a Home do cliente.
- `lib/service/auth_service.dart`: consulta o papel sem confiar em um valor
  fornecido pela interface.
- `lib/service/admin_service.dart` e `lib/view/admin_screen.dart`: painel com
  indicadores e próximos atendimentos reais, com atualização e saída da conta.
- `firestore.rules`: regra de leitura de todas as reservas para contas cujo
  perfil tenha papel `administrador`, publicada em 12/12/2026. A escrita
  administrativa e o gerenciamento continuam bloqueados.
- `test/admin_service_test.dart`: resumo considera o horário da barbearia e
  separa reservas confirmadas e canceladas.
  Nesta entrega, `flutter analyze --no-pub` terminou sem problemas,
  `flutter test --no-pub` passou nos 18 testes e o APK de depuração compilou.

- `lib/service/auth_service.dart`: idioma português para recuperação de senha.
- `lib/view/login_screen.dart`: validação e estado de envio do e-mail.
- `lib/view/perfil_screen.dart`: recuperação de senha e estados do perfil.
- `tool/verificar_firebase.ps1`: teste de autenticação, perfis e regras do
  catálogo no projeto real.
- `FIREBASE_SETUP.md`: instruções de validação atualizadas.
- Registradores gerados de macOS e Windows: plugins Firebase adicionados.
- `lib/model/agendamento_model.dart`, `lib/service/agenda_service.dart` e
  `lib/view/meus_agendamentos_screen.dart`: vínculo local da reserva ao UID e
  aviso claro sobre os limites da demonstração.
- `test/agendamento_test.dart`: verifica isolamento e bloqueio do cancelamento.
- `lib/service/catalogo_service.dart`: lê e valida o catálogo remoto antes de
  entregá-lo aos Controllers existentes.
- `firestore.rules`: acesso autenticado ao catálogo, perfis e agenda; publicado
  no Firebase.
- `lib/service/agenda_app_service.dart`: agenda remota como padrão no Android,
  com opção explícita de demonstração local.
- `lib/core/horario_barbearia.dart`, `lib/core/agenda_regras.dart` e
  `lib/service/agenda_remota_service.dart`: horários remotos independentes do
  fuso do aparelho, convertidos para o instante UTC ao gravar no Firestore.
- `lib/view/agendamento_screen.dart`, `lib/view/meus_agendamentos_screen.dart`
  e `lib/service/avaliacao_service.dart`: consulta, apresentação e classificação
  de reservas pelo horário da barbearia. `test/agenda_remota_test.dart` cobre a
  conversão de 8h30 para 11h30 UTC.
- `test/catalogo_remoto_test.dart`: valida preço, duração, capacidade e catálogo
  incompleto.
- `lib/controller/servico_controller.dart` e
  `lib/controller/barbeiro_controller.dart`: preços e profissionais reais;
  registros fictícios antigos preservados somente para histórico.
- `lib/service/agenda_service.dart`: carrega reservas antigas pelos IDs
  históricos.
- `lib/service/whatsapp_service.dart`, `lib/view/barbeiros_screen.dart` e
  `lib/view/home_screen.dart`: link de conversa quando houver telefone.
- `test/whatsapp_test.dart` e `test/agendamento_test.dart`: contato, preços,
  elegibilidade e histórico antigo.
- `lib/view/home_screen.dart`: tenta sincronizar o catálogo após autenticação,
  sem atrasar a navegação quando o Firestore está indisponível.
- `tool/catalogo_inicial.json`: valores dos seis documentos cadastrados;
  `test/catalogo_remoto_test.dart` valida o arquivo.
- `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/drawable-nodpi/logo_jesse_barbearia.png`
  e `android/app/src/main/res/drawable*/launch_background.xml`: ícone Android
  e fundo da abertura nativa.
- `lib/core/celular.dart`, `lib/view/cadastro_screen.dart`,
  `lib/view/editar_perfil_screen.dart` e `lib/service/auth_service.dart`:
  validação do celular no cadastro e na edição do perfil.
- `lib/view/localizacao_screen.dart`, `pubspec.yaml` e o registrador Android:
  mapa interativo e horário real de funcionamento.
- `lib/service/agenda_service.dart` e `lib/view/agendamento_screen.dart`:
  grade por duração do atendimento e novos horários de abertura e fechamento.
- `test/celular_test.dart` e `test/agendamento_test.dart`: validação do número,
  grade por duração, funcionamento e conflitos de reserva.

## Etapas

1. Revisão e estabilização: concluída para o protótipo.
2. Meus Agendamentos: histórico, detalhes, cancelamento e associação local à
   conta concluídos; persistência compartilhada e conclusão administrativa
   pendentes.
3. Autenticação e persistência: integração Firebase em desenvolvimento.
   Cadastro, login, perfil, catálogo e agenda compartilhada usam Firebase no
   Android. Falta validar uma reserva real pelo aplicativo e concluir o
   fluxo de reserva real pelo aplicativo. O papel administrativo está protegido
   por regra publicada. O painel foi validado no emulador após login.
   Avaliações remotas foram implementadas no código; aguardam publicação das
   regras do Firestore e teste com um atendimento concluído.
4. Painel do administrador: leitura implementada e regra publicada. A conta
   `magalhaeskaic7@gmail.com` recebeu o papel administrativo pelo Console.
   Após login no aplicativo Android, o painel abriu sem erro, exibiu 2
   barbeiros ativos e 0 reservas, e atualizou os indicadores.
5. Gerenciamento de barbeiros: tela de cadastro e edição implementada para
   nome, telefone, WhatsApp, descrição, link HTTPS da foto, serviços e status.
   O catálogo atualizado aparece nas telas do cliente; barbeiros inativos não
   entram na seleção e continuam reconhecidos no histórico. A regra local de
   escrita administrativa foi publicada no Firebase. A edição de dias e
   horários individuais, pausa diária e folgas está implementada e a regra
   correspondente foi publicada no Firestore.
   Bloqueios de horas avulsas foram implementados e a regra ampliada foi
   publicada em 12/12/2026. O Console confirmou a nova versão ativa. O envio
   de foto continua por link HTTPS; upload direto depende de habilitar o
   Storage no Firebase, que requer o plano Blaze.
6. Gerenciamento de serviços: parcialmente concluído. Tela administrativa de cadastro e edição
   implementada para nome, descrição, preço, duração e status. Serviços novos
   precisam ser atribuídos a um barbeiro. Serviços inativos saem da seleção do
   cliente. A regra de escrita administrativa foi publicada no Firebase em
   12/12/2026; o Console confirmou a nova versão ativa. Análise sem problemas,
   24 testes passaram e o APK de depuração compilou. Em 12/12/2026, o APK foi
   instalado no emulador e a conta administradora salvou o serviço Barba com
   os valores atuais. A tela voltou à lista e recarregou R$ 40,00, 20 minutos
   e status ativo do Firestore, sem erro. O emulador ainda tem uma instalação
   antiga com ícone Flutter; este teste usou o aplicativo com ícone do logotipo
   Jessé Barbearia. Categorias e combos com componentes foram implementados em
   12/12/2026 e passaram em teste local. A exclusão física continua pendente:
   serviços são desativados para preservar o histórico de reservas. As regras
   para combos aguardam publicação no Firebase.
7. Gerenciamento de horários: em andamento. Expediente individual, pausas,
   folgas e bloqueios já podem ser editados. A nova tela administrativa mostra
   a disponibilidade da agenda compartilhada por barbeiro, data e duração.
   Também pode fechar um dia inteiro para todos os barbeiros atuais, desde que
   não haja reservas. Horários gerais e calendário de datas fechadas foram
   implementados, as regras publicadas e a edição padrão testada no emulador.
   A grade atual limita abertura a 8h30 e fechamento a 19h nos dias úteis e
   14h no sábado. Períodos fechados podem ser inseridos como datas individuais.
   Fechamentos por folga coletiva não se aplicam a barbeiros cadastrados depois;
   os feriados do calendário geral se aplicam também a eles.
8. Gerenciamento de agendamentos: tela com lista e filtros de data, barbeiro
   e status, dados do cliente, serviços, cancelamento futuro e conclusão após
   o atendimento implementada em 12/12/2026. A lista foi aberta no emulador,
   mas a leitura de perfis de outros clientes depende da regra em publicação.
   Novas reservas já são confirmadas automaticamente na transação do servidor.
9. Revisão da interface: navegação principal e ações sem destino revisadas;
   telas novas ainda precisam de teste visual completo com dados reais.
10. Testes e finalização: 27 testes e `flutter analyze --no-pub` passaram;
    o APK foi compilado e instalado no emulador em 12/12/2026. Faltam testes
    reais de avaliação concluída, fechamento de data e agenda entre aparelhos.

## Próximos passos

1. Validar cadastro completo, recebimento do e-mail de recuperação e edição de
   perfil com uma conta real no emulador Android. A tela inicial, a inicialização
   Firebase, o cadastro, o login e a solicitação de recuperação pela API foram
   verificados.
2. Validar a sincronização do catálogo no emulador com uma sessão autenticada.
   Confirmar os números de WhatsApp quando houver.
3. Validar uma reserva real de teste e seu cancelamento pelo aplicativo Android;
   conferir o horário liberado, o histórico e uma disputa entre duas contas em
   aparelhos distintos. Os testes de concorrência já passaram no emulador
   local do Firestore. Evitar ocupar horários reais sem combinar o teste.
4. Publicar as regras preparadas para categorias, combos, gestão de reservas
   e avaliações. Depois validar o painel administrativo e o fluxo de avaliação
   no emulador.
5. Definir um mecanismo transacional de contagem de uso antes de permitir
   exclusão física de serviços sem histórico. Até lá, usar desativação.

Detalhes de configuração e limites estão em `FIREBASE_SETUP.md`.

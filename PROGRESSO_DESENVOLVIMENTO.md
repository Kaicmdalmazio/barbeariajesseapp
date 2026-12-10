# Progresso do desenvolvimento — Jessé Barbearia

Atualizado em 10/12/2026. Projeto Flutter existente na branch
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
  impedem que o cliente altere seu papel para administrador. As demais
  coleções permanecem bloqueadas.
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
  leitura autenticada dessas coleções e bloqueia escrita pelo app. Essas regras
  ainda não foram publicadas, o catálogo real não foi cadastrado e o serviço
  ainda não é chamado pelas telas. A agenda permanece local. A análise passou,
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
  o catálogo local após validar serviços e barbeiros juntos. Sem regras
  publicadas ou documentos, mantém os dados locais. Análise estática sem erros,
  nove testes passaram, APK compilou e abriu a Home no emulador.
- As regras de leitura do catálogo foram preparadas no editor do console
  Firebase, mas a revisão automática recusou a ação Publicar: ela ampliaria
  persistentemente a leitura autenticada de `servicos` e `barbeiros` sem
  autorização explícita do usuário para esse escopo. Publicação pendente.
- Os quatro serviços e dois barbeiros propostos estão em
  `tool/catalogo_inicial.json`, sem números de WhatsApp inventados. A análise
  estática passou e os dez testes validaram também essa carga inicial.

## Arquivos desta entrega

- `lib/service/auth_service.dart`: idioma português para recuperação de senha.
- `lib/view/login_screen.dart`: validação e estado de envio do e-mail.
- `lib/view/perfil_screen.dart`: recuperação de senha e estados do perfil.
- `tool/verificar_firebase.ps1`: teste do pedido de recuperação pela API.
- `FIREBASE_SETUP.md`: instruções de validação atualizadas.
- Registradores gerados de macOS e Windows: plugins Firebase adicionados.
- `lib/model/agendamento_model.dart`, `lib/service/agenda_service.dart` e
  `lib/view/meus_agendamentos_screen.dart`: vínculo local da reserva ao UID e
  aviso claro sobre os limites da demonstração.
- `test/agendamento_test.dart`: verifica isolamento e bloqueio do cancelamento.
- `lib/service/catalogo_service.dart`: lê e valida o catálogo remoto antes de
  entregá-lo aos Controllers existentes.
- `firestore.rules`: leitura autenticada do catálogo, ainda não publicada.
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
- `tool/catalogo_inicial.json`: seis documentos reais propostos para carga
  inicial; `test/catalogo_remoto_test.dart` valida o arquivo.
- `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/drawable-nodpi/logo_jesse_barbearia.png`
  e `android/app/src/main/res/drawable*/launch_background.xml`: ícone Android
  e fundo da abertura nativa.

## Etapas

1. Revisão e estabilização: concluída para o protótipo.
2. Meus Agendamentos: histórico, detalhes, cancelamento e associação local à
   conta concluídos; persistência compartilhada e conclusão administrativa
   pendentes.
3. Autenticação e persistência: integração Firebase em desenvolvimento.
   A agenda compartilhada e autorização administrativa ainda não existem.
4. Painel do administrador: pendente.
5. Gerenciamento de barbeiros: pendente.
6. Gerenciamento de serviços: pendente.
7. Gerenciamento de horários: pendente.
8. Gerenciamento de agendamentos: pendente.
9. Revisão da interface: pendente.
10. Testes e finalização: em andamento.

## Próximos passos

1. Validar cadastro completo, recebimento do e-mail de recuperação e edição de
   perfil com uma conta real no emulador Android. A tela inicial, a inicialização
   Firebase, o cadastro, o login e a solicitação de recuperação pela API foram
   verificados.
2. Após autorização explícita para publicar a regra de leitura autenticada,
   publicar e testar `firestore.rules`; cadastrar os quatro serviços e os dois
   barbeiros reais no Firestore por um ambiente administrativo e validar a
   sincronização no emulador. Confirmar os números de WhatsApp quando houver.
3. Implementar reserva/cancelamento atômicos no backend, vinculados ao usuário,
   e testar duas contas disputando o mesmo horário. Cloud Functions exige plano
   Blaze; avaliar custo antes de ativar. A agenda local permanece demonstração.
4. Implementar papéis e painel administrativo com autorização no backend.

Detalhes de configuração e limites estão em `FIREBASE_SETUP.md`.

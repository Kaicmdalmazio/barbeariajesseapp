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
  uma reserva futura libera o horário. Reservas não pertencem a uma conta.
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
- Nesta sessão, a análise estática não encontrou problemas e os quatro testes
  Flutter passaram. O build do APK foi bloqueado pelo SDK instalado em
  `C:\Users\flutter`: a conta Windows não consegue substituir
  `bin/cache/engine.stamp`. O APK anterior foi gerado, mas a última alteração
  visual do Perfil ainda não foi recompilada. A tentativa de corrigir a ACL e
  a tentativa de renomear esse arquivo receberam "Acesso negado" do Windows.
- O APK anterior foi instalado no emulador e abriu a Home com uma sessão já
  autenticada; a tela não ficou presa no splash do Flutter.

## Arquivos desta entrega

- `lib/service/auth_service.dart`: idioma português para recuperação de senha.
- `lib/view/login_screen.dart`: validação e estado de envio do e-mail.
- `lib/view/perfil_screen.dart`: recuperação de senha e estados do perfil.
- `tool/verificar_firebase.ps1`: teste do pedido de recuperação pela API.
- `FIREBASE_SETUP.md`: instruções de validação atualizadas.
- Registradores gerados de macOS e Windows: plugins Firebase adicionados.

## Etapas

1. Revisão e estabilização: concluída para o protótipo.
2. Meus Agendamentos: histórico, detalhes e cancelamento locais concluídos;
   associação à conta e conclusão administrativa pendentes.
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

1. Corrigir a permissão do arquivo `C:\Users\flutter\bin\cache\engine.stamp`
   em uma sessão Windows com privilégios de administrador e repetir
   `flutter build apk --debug --no-pub`. Em seguida, validar cadastro completo,
   recebimento do e-mail de recuperação e edição de
   perfil com uma conta real no emulador Android. A tela inicial, a inicialização
   Firebase, o cadastro, o login e a solicitação de recuperação pela API foram
   verificados.
2. Migrar catálogo para Firestore com regras de leitura para clientes e escrita
   autorizada apenas para administração. Não usar dados fictícios como reais.
3. Implementar reserva/cancelamento atômicos no backend, vinculados ao usuário,
   e testar duas contas disputando o mesmo horário. Cloud Functions exige plano
   Blaze; avaliar custo antes de ativar. A agenda local permanece demonstração.
4. Implementar papéis e painel administrativo com autorização no backend.

Detalhes de configuração e limites estão em `FIREBASE_SETUP.md`.

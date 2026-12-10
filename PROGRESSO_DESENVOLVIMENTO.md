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

1. Validar cadastro, login, recuperação e perfil com uma conta de teste no
   emulador Android. A tela inicial e a inicialização Firebase foram verificadas.
2. Migrar catálogo para Firestore com regras de leitura para clientes e escrita
   autorizada apenas para administração. Não usar dados fictícios como reais.
3. Implementar reserva/cancelamento atômicos no backend, vinculados ao usuário,
   e testar duas contas disputando o mesmo horário. Cloud Functions exige plano
   Blaze; avaliar custo antes de ativar. A agenda local permanece demonstração.
4. Implementar papéis e painel administrativo com autorização no backend.

Detalhes de configuração e limites estão em `FIREBASE_SETUP.md`.

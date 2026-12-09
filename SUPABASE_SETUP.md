# Configuração da agenda compartilhada

O aplicativo continua no modo local quando `SUPABASE_URL` e
`SUPABASE_PUBLISHABLE_KEY` não são fornecidos. Nesse modo, login e reservas
continuam demonstrativos. Quando ambos são fornecidos, o app exige autenticação
Supabase e usa o banco para reservas e avaliações.

## Preparar o projeto

1. Crie um projeto Supabase e habilite autenticação por e-mail. Decida se o
   cadastro exige confirmação por e-mail.
2. Execute `supabase/migrations/202612090001_auth_agenda.sql` no SQL Editor do
   projeto. A migração cria perfis, catálogo, agenda, avaliações, políticas RLS
   e funções que validam reservas/cancelamentos.
3. Preencha barbeiros, serviços e capacidades reais no banco. Para experimentar
   com os dados **fictícios** que já aparecem no protótipo, execute
   `supabase/seed_demo.sql`. Não use esse seed como cadastro de produção.
4. Obtenha a URL do projeto e a chave **publishable** no painel do Supabase.
   Nunca inclua a chave `secret` ou `service_role` no app ou no Git.
5. No Android Studio, acrescente aos argumentos de execução do Flutter:

   ```text
   --dart-define=SUPABASE_URL=https://SEU-PROJETO.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=SUA-CHAVE-PUBLICAVEL
   ```

   No terminal, execute `flutter run` com os mesmos dois argumentos.

   No Windows, se `flutter pub get` informar que plugins exigem links
   simbólicos, habilite **Modo de Desenvolvedor** nas Configurações do Windows
   e execute `flutter pub get` novamente. O APK Android já foi compilado com
   `--no-pub` após atualizar o registro de plugins.

## Regras e limites atuais

- O perfil `cliente` é atribuído no cadastro. Para promover uma conta a
  `administrador`, um responsável pelo projeto deve alterar `perfis.papel` no
  painel seguro do banco. O app não oferece autopromoção. O painel
  administrativo ainda será implementado.
- Só a conta dona de uma reserva pode vê-la ou cancelá-la. As funções de banco
  calculam preço e duração, verificam os serviços e recusam intervalos
  sobrepostos. A lista de horários na tela é uma prévia; a confirmação no banco
  é a decisão final.
- A agenda usa provisoriamente o expediente demonstrativo de segunda a sexta,
  09h às 18h, e sábado, 09h às 14h, no fuso `America/Sao_Paulo`. Horários
  individuais, pausas e feriados dependem da etapa de administração.
- O fluxo de e-mail para recuperação de senha precisa de URL de redirecionamento
  e tela de nova senha antes de ser considerado completo.
- As reservas locais antigas não são copiadas automaticamente para o banco,
  porque ainda não há como provar a qual cliente pertencem.
- A migração SQL e o fluxo entre dispositivos não puderam ser executados sem
  um projeto Supabase. Verifique políticas, cadastro, duas contas tentando o
  mesmo horário, cancelamento e avaliação após criar o projeto.

Referências: [inicialização Flutter](https://supabase.com/docs/guides/getting-started/quickstarts/flutter),
[RLS](https://supabase.com/docs/guides/database/postgres/row-level-security),
[restrições de exclusão PostgreSQL](https://www.postgresql.org/docs/current/sql-createtable.html).

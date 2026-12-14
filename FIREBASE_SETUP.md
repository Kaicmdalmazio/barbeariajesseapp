# Firebase para o Jessé Barbearia

O projeto Firebase `barbearia-2d2a3` já foi criado no plano Spark. O Android
`com.jessebarbearia.app` está registrado, com Authentication por e-mail/senha e
Cloud Firestore em `southamerica-east1`. O arquivo
`android/app/google-services.json` e o plugin Google Services conectam o APK
Android ao projeto. Login, cadastro, recuperação de senha e perfil usam Firebase.
A agenda compartilhada usa o Firestore no Android. Reservas locais antigas
continuam visíveis apenas neste aparelho e não são migradas automaticamente.
As avaliações ainda são demonstrações locais neste aparelho.

## Configuração existente

1. O identificador Android está em `android/app/build.gradle.kts`; alterar esse
   valor exige registrar um novo app no Firebase.
2. As regras de perfil já publicadas permitem apenas ao próprio usuário
   ler/criar/editar seu perfil, sem mudar `papel` para administrador.
   `firestore.rules` também permite leitura autenticada de `servicos` e
   `barbeiros`. Essa regra foi publicada no console em 10/12/2026. Escritas
   nessas coleções seguem bloqueadas para o aplicativo.
3. iOS, Web e desktop ainda não foram registrados no projeto Firebase e seguem
   em modo demonstração. Para adicioná-los, use o FlutterFire CLI e gere
   `lib/firebase_options.dart` para cada plataforma.
4. As regras de escrita da agenda foram publicadas em 11/12/2026. A confirmação
   grava reserva e blocos ocupados na mesma transação; as regras conferem preço
   e duração com o catálogo Firestore. Para executar a demonstração local no
   Android, use `--dart-define=AGENDA_REMOTA=false`.

Neste Windows, `flutter pub get` resolve as dependências, mas termina com o
aviso de que o Modo de Desenvolvedor é necessário para criar links simbólicos.
O registro Android em
`android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`
foi incluído no projeto para que `flutter build apk --debug --no-pub` continue
funcionando mesmo com esse aviso. Quando o Modo de Desenvolvedor estiver ativo,
`flutter pub get` poderá regenerar esse arquivo normalmente.

`google-services.json` contém identificadores públicos do app Android. Nunca
coloque chaves de conta de serviço ou credenciais administrativas no aplicativo.

## Desenho da etapa 3

- **Firebase Authentication**: cadastro, login, recuperação de senha e sessão
  implementados no Android. Falta validar os fluxos em um emulador com rede.
- **Cloud Firestore**: perfis, catálogo e agenda compartilhada no Android.
  Avaliações ainda são locais.
  A Home carrega
  `CatalogoService.buscar()` em segundo plano após a autenticação. Só aplica
  os dados se as duas coleções forem válidas; em caso de erro, mantém os dados
  locais.
- **Security Rules**: cada cliente só lê seus dados; o papel administrativo
  precisa ser concedido por um ambiente privilegiado, nunca por um campo que o
  próprio cliente possa editar.
- **Painel administrativo em preparação**: `EntradaScreen` consulta o papel do
  perfil no servidor após o login. `AdminScreen` calcula indicadores a partir
  de reservas e barbeiros reais. A regra em `firestore.rules` que permite ao
  perfil `administrador` ler todas as reservas foi publicada em 12/12/2026.
  O perfil de `magalhaeskaic7@gmail.com` recebeu esse papel pelo Console;
  o cadastro pelo app sempre cria `cliente`. Após login nessa conta no emulador,
  o painel abriu sem erro de permissão e exibiu 2 barbeiros ativos e nenhuma
  reserva cadastrada. A atualização dos indicadores também foi conferida.
  A lista completa de reservas é lida a cada atualização do painel e precisará
  de paginação quando crescer.
- **Agenda compartilhada**: `AgendaRemotaService` usa transações do Firestore
  para consultar e atualizar um documento por barbeiro e dia. A transação
  reavalia a disponibilidade antes de confirmar. A ocupação é registrada em
  intervalos de cinco minutos para impedir sobreposição. As regras em
  `firestore.rules` conferem os intervalos, o horário, os serviços e o valor
  antes de aceitar a transação. No Android, o modo remoto é o padrão.

Cloud Functions exige o plano Blaze para implantação. O projeto permanece no
Spark. Em 11/12/2026, o rascunho compilou no emulador local do Firestore. Os
testes permitiram criar reserva e agenda na mesma transação, consultar a
própria reserva e cancelar liberando os blocos. Recusaram a leitura por outro
cliente, uma segunda reserva no mesmo horário e uma reserva gravada sem a
agenda. Em duas transações simultâneas pelo mesmo horário, apenas uma venceu.
`flutter test --no-pub` passou nos 16 testes, `flutter analyze --no-pub` não
apontou problemas e o APK compilou com `--dart-define=AGENDA_REMOTA=true`.
Após a publicação, o APK Android com a agenda remota abriu com uma conta
autenticada, consultou a lista de reservas e exibiu horários disponíveis do
Firestore. Uma gravação real pelo aplicativo ainda precisa ser verificada.
O cálculo de horário usa o fuso de Colatina (UTC−3); rever se esse fuso mudar.
O aplicativo converte explicitamente entre esse horário e o instante UTC do
Firestore. Assim, a hora exibida e gravada não depende do fuso do aparelho.
Essa conversão foi conferida por teste automatizado e pela consulta de horários
no emulador Android configurado em GMT. Uma reserva real e o cancelamento pelo
aplicativo ainda precisam ser verificados.

## Catálogo remoto publicado

Cada documento em `servicos/{id}` deve ter `nome`, `descricao`, `preco` (número),
`duracao` (texto), `duracaoMinutos` (inteiro positivo), `idsComponentes`
(lista de IDs) e `ativo` (booleano). Cada `barbeiros/{id}` deve ter `nome`,
`especialidade`, `telefone`, `idsServicos` (lista de IDs básicos existentes),
`avaliacao` (número) e `ativo` (booleano). O ID do documento é o ID usado pelos
Controllers atuais. O serviço rejeita catálogo vazio ou inconsistente, sem
substituir os dados já exibidos. Não publique os barbeiros fictícios do
protótipo como se fossem profissionais reais.

A leitura já é tentada na Home, sem bloquear a abertura do app. Em 10/12/2026,
foram cadastrados `servicos/corte`, `servicos/barba`,
`servicos/sobrancelha`, `servicos/pigmentacao`, `barbeiros/jesse` e
`barbeiros/joao_lucas` no projeto real. O teste REST confirmou leitura das
duas coleções com login, recusa sem login e recusa de escrita pelo aplicativo.
Reservas novas no Android usam a agenda compartilhada. Reservas locais antigas
continuam separadas no histórico do aparelho.

Os dados locais já foram atualizados com os nomes Jessé Antônio de Jesus e
João Lucas de Souza, ambos realizando corte, barba, sobrancelha e pigmentação.
Os preços são R$ 45, R$ 40, R$ 10 e R$ 30, respectivamente; as durações não
mudaram. O combo não está disponível para novas reservas. Os números de
WhatsApp ainda não foram fornecidos. Os documentos `barbeiros` usam telefone
vazio até receber os contatos; não publique números fictícios.
Os valores da carga inicial estão em `tool/catalogo_inicial.json` e foram
conferidos com os seis documentos cadastrados no console do Firestore.

## Validação necessária após configurar

Execute `pwsh -File tool/verificar_firebase.ps1` para testar cadastro, login e
solicitação de recuperação pela API, isolamento de perfis, bloqueio de promoção
a administrador, catálogo completo e suas regras de acesso. O script usa uma
conta descartável e a remove no final. Ele não grava um perfil no banco.

Testar no aplicativo cadastro, login, recuperação de senha, perfil, regras de acesso e
reservas simultâneas de duas contas em aparelhos distintos. Conferir também
cancelamento, horário liberado, avaliação e histórico após reiniciar o app.

Referências: [configuração FlutterFire](https://firebase.google.com/docs/flutter/setup),
[transações Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions),
[Security Rules](https://firebase.google.com/docs/firestore/security/rules-conditions),
[Cloud Functions callable](https://firebase.google.com/docs/functions/callable) e
[cotas de Functions](https://firebase.google.com/docs/functions/quotas).

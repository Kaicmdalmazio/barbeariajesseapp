# Firebase para o Jessé Barbearia

O projeto Firebase `barbearia-2d2a3` já foi criado no plano Spark. O Android
`com.jessebarbearia.app` está registrado, com Authentication por e-mail/senha e
Cloud Firestore em `southamerica-east1`. O arquivo
`android/app/google-services.json` e o plugin Google Services conectam o APK
Android ao projeto. Login, cadastro, recuperação de senha e perfil usam Firebase.
A agenda e as avaliações ainda são demonstrações locais neste aparelho. Novas
reservas locais guardam o UID do usuário autenticado e só aparecem para ele
neste aparelho; isso não sincroniza horários entre dispositivos.

## Configuração existente

1. O identificador Android está em `android/app/build.gradle.kts`; alterar esse
   valor exige registrar um novo app no Firebase.
2. As regras publicadas estão em `firestore.rules`. Somente o próprio usuário
   pode ler/criar/editar seu perfil, e não pode mudar `papel` para administrador.
   Todas as outras coleções estão bloqueadas.
3. iOS, Web e desktop ainda não foram registrados no projeto Firebase e seguem
   em modo demonstração. Para adicioná-los, use o FlutterFire CLI e gere
   `lib/firebase_options.dart` para cada plataforma.
4. Antes de habilitar a agenda real, implante regras de acesso, catálogo e
   operações seguras de reserva/cancelamento. A confirmação deverá calcular
   preço e duração no servidor e gravar os blocos ocupados atomicamente.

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
- **Cloud Firestore**: perfis implementados; catálogo, reservas e avaliações
  ainda não migrados.
- **Security Rules**: cada cliente só lê seus dados; o papel administrativo
  precisa ser concedido por um ambiente privilegiado, nunca por um campo que o
  próprio cliente possa editar.
- **Cloud Functions callable**: confirmar/cancelar reservas com validações no
  servidor. A confirmação deve usar uma transação e documentos de ocupação
  por barbeiro e intervalo de 15 minutos, para recusar disputas entre aparelhos.

Cloud Functions exige o plano Blaze para implantação. Antes de ativá-lo,
verifique o custo e configure alertas de orçamento no projeto. Sem Functions,
será necessário desenhar e testar outra forma segura de reservar horários;
uma consulta de disponibilidade feita só no telefone não impede conflitos.

## Validação necessária após configurar

Execute `pwsh -File tool/verificar_firebase.ps1` para testar cadastro, login e
solicitação de recuperação pela API, isolamento de perfis e bloqueio de promoção
a administrador. O script usa uma conta descartável e a remove no final. Ele
não grava um perfil no banco.

Testar no aplicativo cadastro, login, recuperação de senha, perfil, regras de acesso e
reservas simultâneas de duas contas em aparelhos distintos. Conferir também
cancelamento, horário liberado, avaliação e histórico após reiniciar o app.

Referências: [configuração FlutterFire](https://firebase.google.com/docs/flutter/setup),
[transações Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions),
[Security Rules](https://firebase.google.com/docs/firestore/security/rules-conditions),
[Cloud Functions callable](https://firebase.google.com/docs/functions/callable) e
[cotas de Functions](https://firebase.google.com/docs/functions/quotas).

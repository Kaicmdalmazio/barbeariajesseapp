# Firebase para o Jessé Barbearia

O proprietário escolheu Firebase para a autenticação e a agenda compartilhada.
Ainda não existe um projeto Firebase conectado ao aplicativo. A integração
Supabase preparada anteriormente **não será usada** na solução final. Até a
substituição, o app sem configuração externa continua em modo demonstração.

## Criar e conectar o projeto

1. Crie um projeto no [Firebase Console](https://console.firebase.google.com/).
2. Defina o identificador Android definitivo antes de registrar o aplicativo.
   O `applicationId` atual em `android/app/build.gradle.kts` ainda é o nome de
   exemplo `com.example.barbeshop`. Depois registre no Firebase exatamente o
   identificador escolhido. Registre iOS ou Web somente se essas plataformas
   forem usadas.
3. Ative **Authentication > Sign-in method > Email/Password**.
4. Crie um banco **Cloud Firestore**. Não publique regras abertas para produção.
5. Instale o Firebase CLI e o FlutterFire CLI e execute `flutterfire configure`
   na raiz deste projeto. Isso gera `lib/firebase_options.dart` e associa as
   plataformas selecionadas ao projeto.
6. Antes de habilitar a agenda real, implante as regras de acesso, as funções
   de reserva/cancelamento e o catálogo. A função de reserva deverá calcular
   preço e duração no servidor e gravar os blocos ocupados de forma atômica.

O arquivo `firebase_options.dart` contém identificadores públicos do projeto,
mas nunca coloque chaves de conta de serviço ou credenciais administrativas no
aplicativo ou no Git.

## Desenho da etapa 3

- **Firebase Authentication**: cadastro, login, recuperação de senha e sessão.
- **Cloud Firestore**: perfis, barbeiros, serviços, reservas e avaliações.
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

Testar cadastro, login, recuperação de senha, perfil, regras de acesso e
reservas simultâneas de duas contas em aparelhos distintos. Conferir também
cancelamento, horário liberado, avaliação e histórico após reiniciar o app.

Referências: [configuração FlutterFire](https://firebase.google.com/docs/flutter/setup),
[transações Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions),
[Security Rules](https://firebase.google.com/docs/firestore/security/rules-conditions),
[Cloud Functions callable](https://firebase.google.com/docs/functions/callable) e
[cotas de Functions](https://firebase.google.com/docs/functions/quotas).

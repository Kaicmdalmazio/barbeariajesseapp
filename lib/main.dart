import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'view/login_screen.dart';
import 'view/entrada_screen.dart';
import 'service/auth_service.dart';
import 'service/agenda_service.dart';
import 'service/avaliacao_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BarbeariaApp());
}

class BarbeariaApp extends StatefulWidget {
  const BarbeariaApp({super.key});

  @override
  State<BarbeariaApp> createState() => _BarbeariaAppState();
}

class _BarbeariaAppState extends State<BarbeariaApp> {
  late final Future<void> _carregamento = _carregarDados();

  Future<void> _carregarDados() async {
    if (AuthService.configurado) {
      try {
        await AuthService.inicializar().timeout(const Duration(seconds: 30));
      } catch (erro) {
        debugPrint('Falha ao iniciar Firebase: $erro');
        rethrow;
      }
    }
    try {
      await Future.wait([
        AgendaService.inicializar(),
        AvaliacaoService.inicializar(),
      ]).timeout(const Duration(seconds: 5));
    } catch (erro) {
      debugPrint('Não foi possível carregar os dados locais: $erro');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jessé Barbearia',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD9AB62),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF171717),
      ),
      home: FutureBuilder<void>(
        future: _carregamento,
        builder: (context, estado) {
          if (estado.hasError) {
            return const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Não foi possível iniciar o aplicativo. Confira a conexão com o Firebase e tente novamente.',
                  ),
                ),
              ),
            );
          }
          if (estado.connectionState == ConnectionState.done) {
            if (AuthService.configurado && AuthService.autenticado) {
              return const EntradaScreen();
            }
            return const LoginScreen();
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../core/celular.dart';

enum ResultadoCadastro { completo, perfilPendente }

enum PapelUsuario { cliente, administrador }

class AuthService {
  static bool get configurado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static User? get usuario => configurado && Firebase.apps.isNotEmpty
      ? FirebaseAuth.instance.currentUser
      : null;
  static bool get autenticado => usuario != null;

  static Future<void> inicializar() async {
    if (!configurado) return;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  }

  static Future<void> entrar(String email, String senha) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: senha,
    );
  }

  static Future<ResultadoCadastro> cadastrar({
    required String nome,
    required String telefone,
    required String email,
    required String senha,
  }) async {
    final erroCelular = Celular.validar(telefone);
    if (erroCelular != null) throw ArgumentError(erroCelular);
    final resposta = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: senha,
    );
    final usuario = resposta.user;
    if (usuario == null) throw StateError('Conta não criada');
    try {
      await usuario.updateDisplayName(nome);
      await _criarPerfil(
        usuario,
        nome: nome,
        telefone: telefone,
      ).timeout(const Duration(seconds: 15));
      return ResultadoCadastro.completo;
    } catch (erro) {
      // A conta já existe no Auth. O cliente pode completar o perfil depois.
      debugPrint('Conta criada, mas perfil pendente: $erro');
      return ResultadoCadastro.perfilPendente;
    }
  }

  static Future<void> _criarPerfil(
    User usuario, {
    required String nome,
    required String telefone,
  }) async {
    final email = usuario.email;
    if (email == null) throw StateError('Conta sem e-mail');
    await FirebaseFirestore.instance.collection('perfis').doc(usuario.uid).set({
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'papel': 'cliente',
      'criadoEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> recuperarSenha(String email) async {
    await FirebaseAuth.instance.setLanguageCode('pt-BR');
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  }

  static Future<Map<String, dynamic>?> perfil() async {
    final usuarioAtual = usuario;
    if (usuarioAtual == null) return null;
    final dados =
        (await FirebaseFirestore.instance
                .collection('perfis')
                .doc(usuarioAtual.uid)
                .get())
            .data();
    return dados ??
        {
          'nome': usuarioAtual.displayName ?? '',
          'telefone': '',
          'email': usuarioAtual.email ?? '',
        };
  }

  static Future<PapelUsuario> papel() async {
    final usuarioAtual = usuario;
    if (usuarioAtual == null) throw StateError('Usuário não autenticado');
    final retrato = await FirebaseFirestore.instance
        .collection('perfis')
        .doc(usuarioAtual.uid)
        .get(const GetOptions(source: Source.server));
    return retrato.data()?['papel'] == 'administrador'
        ? PapelUsuario.administrador
        : PapelUsuario.cliente;
  }

  static Future<void> atualizarPerfil({
    required String nome,
    required String telefone,
  }) async {
    final erroCelular = Celular.validar(telefone);
    if (erroCelular != null) throw ArgumentError(erroCelular);
    final usuarioAtual = usuario;
    if (usuarioAtual == null) throw StateError('Usuário não autenticado');
    final documento = FirebaseFirestore.instance
        .collection('perfis')
        .doc(usuarioAtual.uid);
    if ((await documento.get()).exists) {
      await documento.update({'nome': nome, 'telefone': telefone});
    } else {
      await _criarPerfil(usuarioAtual, nome: nome, telefone: telefone);
    }
    try {
      await usuarioAtual.updateDisplayName(nome);
    } catch (erro) {
      // O Firestore já salvou o perfil, que é a fonte exibida pela tela.
      debugPrint('Nome salvo no perfil; atualização no Auth pendente: $erro');
    }
  }

  static Future<void> sair() async {
    if (configurado) await FirebaseAuth.instance.signOut();
  }
}

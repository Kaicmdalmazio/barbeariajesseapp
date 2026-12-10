import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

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

  static Future<bool> cadastrar({
    required String nome,
    required String telefone,
    required String email,
    required String senha,
  }) async {
    final resposta = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: senha,
    );
    final usuario = resposta.user;
    if (usuario == null) throw StateError('Conta não criada');
    await usuario.updateDisplayName(nome);
    await FirebaseFirestore.instance.collection('perfis').doc(usuario.uid).set({
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'papel': 'cliente',
      'criadoEm': FieldValue.serverTimestamp(),
    });
    return true;
  }

  static Future<void> recuperarSenha(String email) async {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  }

  static Future<Map<String, dynamic>?> perfil() async {
    final id = usuario?.uid;
    if (id == null) return null;
    return (await FirebaseFirestore.instance.collection('perfis').doc(id).get())
        .data();
  }

  static Future<void> atualizarPerfil({
    required String nome,
    required String telefone,
  }) async {
    final id = usuario?.uid;
    if (id == null) throw StateError('Usuário não autenticado');
    await FirebaseFirestore.instance.collection('perfis').doc(id).update({
      'nome': nome,
      'telefone': telefone,
    });
    await usuario!.updateDisplayName(nome);
  }

  static Future<void> sair() async {
    if (configurado) await FirebaseAuth.instance.signOut();
  }
}

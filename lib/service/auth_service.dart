import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';

class AuthService {
  static SupabaseClient get _client => Supabase.instance.client;

  static bool get configurado => SupabaseConfig.ativo;
  static User? get usuario => configurado ? _client.auth.currentUser : null;
  static bool get autenticado => usuario != null;

  static Future<void> inicializar() async {
    if (!configurado) return;
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }

  static Future<void> entrar(String email, String senha) async {
    await _client.auth.signInWithPassword(email: email, password: senha);
  }

  static Future<bool> cadastrar({
    required String nome,
    required String telefone,
    required String email,
    required String senha,
  }) async {
    final resposta = await _client.auth.signUp(
      email: email,
      password: senha,
      data: {'nome': nome, 'telefone': telefone},
    );
    return resposta.session != null;
  }

  static Future<void> recuperarSenha(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  static Future<Map<String, dynamic>?> perfil() async {
    final id = usuario?.id;
    if (id == null) return null;
    return await _client.from('perfis').select().eq('id', id).maybeSingle();
  }

  static Future<void> atualizarPerfil({
    required String nome,
    required String telefone,
  }) async {
    final id = usuario?.id;
    if (id == null) throw StateError('Usuário não autenticado');
    await _client.from('perfis').update({
      'nome': nome,
      'telefone': telefone,
    }).eq('id', id);
  }

  static Future<void> sair() async {
    if (configurado) await _client.auth.signOut();
  }
}

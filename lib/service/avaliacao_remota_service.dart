import 'package:supabase_flutter/supabase_flutter.dart';

class AvaliacaoRemotaService {
  static SupabaseClient get _client => Supabase.instance.client;

  static Future<String?> reservaPendente(String barbeiroId) async {
    return await _client.rpc('avaliacao_pendente', params: {
      'p_barbeiro_id': barbeiroId,
    }) as String?;
  }

  static Future<double?> media(String barbeiroId) async {
    final resultado = await _client.rpc('media_avaliacao', params: {
      'p_barbeiro_id': barbeiroId,
    });
    return resultado == null ? null : (resultado as num).toDouble();
  }

  static Future<bool> registrar(String reservaId, int nota) async {
    return await _client.rpc('avaliar_agendamento', params: {
      'p_agendamento_id': reservaId,
      'p_nota': nota,
    }) as bool;
  }
}

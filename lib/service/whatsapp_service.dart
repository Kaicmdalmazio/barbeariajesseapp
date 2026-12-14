import 'package:url_launcher/url_launcher.dart';

class WhatsAppService {
  static Uri? link(String telefone) {
    final numero = telefone.replaceAll(RegExp(r'\D'), '');
    if (numero.length < 12 || numero.length > 15) return null;
    return Uri.https('wa.me', '/$numero');
  }

  static Future<bool> abrirConversa(String telefone) async {
    final uri = link(telefone);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

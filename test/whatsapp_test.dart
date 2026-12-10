import 'package:barbeshop/service/whatsapp_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('link do WhatsApp usa apenas dígitos e exige número cadastrado', () {
    expect(WhatsAppService.link(''), isNull);
    expect(
      WhatsAppService.link('+55 (11) 99999-9999').toString(),
      'https://wa.me/5511999999999',
    );
  });
}

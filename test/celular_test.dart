import 'package:barbeshop/core/celular.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cadastro aceita celular brasileiro com DDD e 11 dígitos', () {
    expect(Celular.validar('27999999999'), isNull);
    expect(Celular.validar('(27) 99999-9999'), isNull);
    expect(Celular.somenteDigitos('(27) 99999-9999'), '27999999999');
  });

  test('cadastro rejeita quantidade incorreta ou número sem o 9', () {
    expect(Celular.validar('2799999999'), isNotNull);
    expect(Celular.validar('279999999999'), isNotNull);
    expect(Celular.validar('27899999999'), isNotNull);
  });
}

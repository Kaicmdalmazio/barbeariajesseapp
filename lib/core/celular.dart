class Celular {
  static String somenteDigitos(String valor) =>
      valor.replaceAll(RegExp(r'\D'), '');

  static String? validar(String? valor) {
    final digitos = somenteDigitos(valor ?? '');
    if (digitos.length != 11) {
      return 'Informe 11 dígitos: DDD e número do celular';
    }
    if (digitos[2] != '9') {
      return 'O celular deve começar com 9 após o DDD';
    }
    return null;
  }
}

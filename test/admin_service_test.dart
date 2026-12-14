import 'package:barbeshop/service/admin_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resumo usa a data da barbearia e ignora cancelados no dia', () {
    final agora = DateTime.utc(2026, 12, 16, 8, 0);
    final resumo = AdminService.calcularResumo(
      [
        {
          'status': 'confirmado',
          'barbeiroId': 'jesse',
          'inicio': Timestamp.fromDate(DateTime.utc(2026, 12, 16, 11, 30)),
        },
        {
          'status': 'cancelado',
          'barbeiroId': 'jesse',
          'inicio': Timestamp.fromDate(DateTime.utc(2026, 12, 16, 12, 10)),
        },
        {
          'status': 'confirmado',
          'barbeiroId': 'joao_lucas',
          'inicio': Timestamp.fromDate(DateTime.utc(2026, 12, 17, 11, 30)),
        },
      ],
      [
        {'ativo': true},
        {'ativo': false},
      ],
      agora,
    );

    expect(resumo.agendamentosHoje, 1);
    expect(resumo.confirmados, 2);
    expect(resumo.cancelados, 1);
    expect(resumo.barbeirosAtivos, 1);
    expect(resumo.proximos.map((item) => item.barbeiroId), [
      'jesse',
      'joao_lucas',
    ]);
    expect(resumo.proximos.first.inicio.hour, 8);
    expect(resumo.proximos.first.inicio.minute, 30);
  });
}

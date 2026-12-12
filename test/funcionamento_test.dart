import 'package:barbeshop/core/agenda_regras.dart';
import 'package:barbeshop/model/funcionamento_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'feriado fecha todos os horários e expediente curto limita a agenda',
    () {
      final funcionamento = FuncionamentoModel.interpretar({
        'horarios': {
          '1': [540, 720],
        },
        'feriados': [20261221],
      });
      expect(funcionamento.expediente(DateTime(2026, 12, 21)), isNull);
      expect(funcionamento.permite(DateTime(2026, 12, 21, 9), 40), isFalse);
      expect(
        funcionamento.permite(DateTime(2026, 12, 28, 11, 30), 40),
        isFalse,
      );
      final segunda = DateTime(2026, 12, 28);
      final faixa = funcionamento.expediente(segunda)!;
      final vagas = AgendaRegras.horariosDisponiveis(
        data: segunda,
        duracaoMinutos: 40,
        ocupacoes: const [],
        agora: DateTime(2026, 12, 20),
        aberturaMinutos: faixa[0],
        fechamentoMinutos: faixa[1],
      );
      expect(vagas.map((d) => [d.hour, d.minute]), [
        [9, 0],
        [9, 40],
        [10, 20],
        [11, 0],
      ]);
    },
  );

  test('configuração ausente preserva horários informados pelo dono', () {
    final funcionamento = FuncionamentoModel.interpretar(null);
    expect(funcionamento.expediente(DateTime(2026, 12, 14)), [510, 1140]);
    expect(funcionamento.expediente(DateTime(2026, 12, 19)), [510, 840]);
    expect(funcionamento.expediente(DateTime(2026, 12, 20)), isNull);
  });
}

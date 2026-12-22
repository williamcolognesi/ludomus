import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';

void main() {
  late MeuDiaRepositoryFake repo;

  setUp(() => repo = MeuDiaRepositoryFake(atraso: Duration.zero));

  test('Missão com foto conta para a estrela no envio; as moedas esperam o Guardião', () async {
    final dia = await repo.concluirMissao(jogadorId: MeuDiaRepositoryFake.lia, missaoId: 'lia-cama');
    final cama = dia.missoes.firstWhere((m) => m.id == 'lia-cama');

    expect(cama.status, StatusMissao.esperandoGuardiao);
    expect(dia.estrela.feitas, 2);
    expect(dia.moedas, 240);
  });

  test('Missão sem prova conta na hora e tira vida do chefe quando é da habilidade dele', () async {
    final dia = await repo.concluirMissao(jogadorId: MeuDiaRepositoryFake.lia, missaoId: 'lia-plantas');

    expect(dia.estrela.feitas, 2);
    expect(dia.moedas, 250);
    expect(dia.chefe!.vida, 3);
  });

  test('Pedir ajuda muda o estado da tela e não mexe nos pontos', () async {
    final antes = await repo.carregarDia(MeuDiaRepositoryFake.lia);
    final dia = await repo.pedirAjuda(jogadorId: MeuDiaRepositoryFake.lia, missaoId: 'lia-cama', etapa: 2);

    expect(dia.estado, EstadoDoDia.esperandoAjuda);
    expect(dia.moedas, antes.moedas);
    expect(dia.estrela.feitas, antes.estrela.feitas);

    final retomado = await repo.retomarMissao(jogadorId: MeuDiaRepositoryFake.lia);
    expect(retomado.estado, EstadoDoDia.normal);
  });
}

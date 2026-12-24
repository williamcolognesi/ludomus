import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/supabase/chamada_do_jogador.dart';
import 'package:ludomus/features/meu_dia/data/memoria_do_chefe_cofre.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_supabase.dart';
import 'package:ludomus/features/meu_dia/domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

Map<String, dynamic> _missaoJson([Map<String, dynamic> muda = const {}]) => {
  'id': 'm1',
  'titulo': 'Arrumar a cama',
  'icone': 'bed',
  'periodo': 'manha',
  'horario': null,
  'confirmacao': 'na_hora',
  'status': 'pendente',
  'xp': 15,
  'moedas': 10,
  'etapas': ['Um', 'Dois'],
  'minutos': 5,
  'conta_para_chefe': true,
  'ficou_de_antes': false,
  'so_neste_dia': false,
  'recado': null,
  'dica': null,
  'pedido': null,
  ...muda,
};

/// Igual à resposta de `meu_dia()` (supabase/tests/meu_dia.test.sql).
Map<String, dynamic> _diaJson({List<Map<String, dynamic>>? missoes, int missoesDoChefe = 5, int vidaTotal = 4}) => {
  'jogador': {'id': 'lia', 'nome': 'Lia', 'versao': 'kid'},
  'data': '2026-12-24',
  'estrelas': 3,
  'moedas': 40,
  'novidades': 1,
  'nivel': {'numero': 4, 'titulo': 'Aventureiro', 'xp': 320, 'xp_do_proximo': 400},
  'estrela': {'feitas': 1, 'meta': 3, 'ganhou': false},
  'chefe': {
    'id': 'c1',
    'codigo': 'cogumelo',
    'nome': 'Cogumelo do Depois',
    'habilidade': 'Cuidado',
    'missoes': missoesDoChefe,
    'vida': vidaTotal - 1,
    'vida_total': vidaTotal,
    'vez': 1,
    'bau_aberto': false,
  },
  'missoes': missoes ?? [_missaoJson()],
};

/// O banco de mentira: guarda as chamadas e responde o que o teste pedir.
class _Banco {
  final chamadas = <(String, Map<String, dynamic>)>[];
  final respostas = <String, Object? Function()>{'meu_dia': _diaJson};

  Future<Object?> chamar(String funcao, [Map<String, dynamic> parametros = const {}]) async {
    chamadas.add((funcao, parametros));
    return respostas[funcao]?.call();
  }

  List<String> get nomes => [for (final c in chamadas) c.$1];
}

Matcher _falha(String chave) => throwsA(isA<Falha>().having((f) => f.chave, 'chave', chave));

void main() {
  late _Banco banco;
  late MeuDiaRepositorySupabase repo;

  setUp(() {
    banco = _Banco();
    repo = MeuDiaRepositorySupabase(banco.chamar);
  });

  Future<Missao> ler(Map<String, dynamic> muda) async {
    banco.respostas['meu_dia'] = () => _diaJson(missoes: [_missaoJson(muda)]);
    return (await repo.carregarDia('lia')).missoes.single;
  }

  group('leitura do banco', () {
    test('o dia vem pronto, sem conta no app', () async {
      final dia = await repo.carregarDia('lia');
      expect((dia.jogadorNome, dia.faixa, dia.data), ('Lia', Faixa.kid, DateTime(2026, 12, 24)));
      expect((dia.estrelas, dia.moedas, dia.novidades), (3, 40, 1));
      expect((dia.estrela.feitas, dia.estrela.meta, dia.estrela.ganhou), (1, 3, false));
      expect((dia.chefe!.vida, dia.chefe!.vidaTotal, dia.chefe!.habilidade), (3, 4, 'Cuidado'));
      final nivel = dia.nivel!;
      expect((nivel.numero, nivel.titulo, nivel.xp, nivel.xpDoProximo), (4, 'Aventureiro', 320, 400));
      final m = dia.missoes.single;
      expect((m.icone, m.periodo, m.etapas, m.minutos), (IconeMissao.cama, Periodo.manha, 2, 5));
      expect((m.status, m.prova, m.contaParaChefe), (StatusMissao.aFazer, Prova.nenhuma, true));
    });

    test('os estados e as provas do banco', () async {
      expect((await ler({'status': 'aguardando'})).status, StatusMissao.esperandoGuardiao);
      expect((await ler({'status': 'concluida'})).status, StatusMissao.feita);
      expect((await ler({'confirmacao': 'guardiao'})).prova, Prova.nenhuma);
      expect((await ler({'confirmacao': 'frase'})).prova, Prova.frase);
      expect((await ler({'confirmacao': 'foto'})).prova, Prova.foto);
      expect((await ler({'confirmacao': 'audio'})).prova, Prova.audio);
    });

    test('recado, dica, quando puder, só hoje e ícone que o app não conhece', () async {
      final m = await ler({
        'status': 'devolvida',
        'recado': {'texto': 'Faltou o lençol', 'de': 'Mãe Ana'},
        'ficou_de_antes': true,
        'icone': 'foguete',
      });
      expect((m.status, m.recado?.texto, m.recado?.de), (StatusMissao.devolvida, 'Faltou o lençol', 'Mãe Ana'));
      expect((m.ficouDeAntes, m.icone, m.pendente), (true, IconeMissao.generico, true));
      // Quem devolveu pode ter saído da guilda.
      final semNome = await ler({
        'recado': {'texto': 'Oi', 'de': null},
      });
      expect(semNome.recado?.de, isNull);
      expect((await ler({'confirmacao': 'frase', 'pedido': 'Conta do livro'})).pedido, 'Conta do livro');
      final comDica = await ler({
        'dica': {'texto': 'Estica antes', 'de': 'Mãe Ana'},
        'so_neste_dia': true,
      });
      expect((comDica.dica?.texto, comDica.dica?.de, comDica.soHoje), ('Estica antes', 'Mãe Ana', true));
    });

    test('sem chefe e dia livre', () async {
      banco.respostas['meu_dia'] = () => {..._diaJson(missoes: []), 'chefe': null};
      final dia = await repo.carregarDia('lia');
      expect(dia.chefe, isNull);
      expect(dia.estado, EstadoDoDia.diaLivre);
    });

    test('nulo quer dizer que a sessão acabou', () async {
      banco.respostas['meu_dia'] = () => null;
      await expectLater(repo.carregarDia('lia'), _falha('sessao_encerrada'));
    });
  });

  group('concluir', () {
    test('avisa o banco e lê o dia de novo', () async {
      await repo.concluirMissao(jogadorId: 'lia', missaoId: 'm1');
      expect(banco.nomes, ['concluir_missao', 'meu_dia']);
      expect(banco.chamadas.first.$2, {'p_ocorrencia_id': 'm1'});
    });

    test('se a missão já tinha chegado, mostra o dia em vez de um erro', () async {
      banco.respostas['concluir_missao'] = () => throw const Falha('missao_nao_pendente', 'Você já fez essa missão.');
      expect((await repo.concluirMissao(jogadorId: 'lia', missaoId: 'm1')).jogadorNome, 'Lia');
    });

    test('os outros erros do banco chegam à tela', () async {
      banco.respostas['concluir_missao'] = () => throw const Falha('missao_encerrada', 'O dia passou.');
      await expectLater(repo.concluirMissao(jogadorId: 'lia', missaoId: 'm1'), _falha('missao_encerrada'));
    });

    test('foto e áudio ainda não vão: nada é marcado como feito sem a prova', () async {
      for (final prova in [Prova.foto, Prova.audio]) {
        await expectLater(
          repo.concluirMissao(jogadorId: 'lia', missaoId: 'm1', prova: prova),
          _falha('prova_em_breve'),
        );
      }
      expect(banco.chamadas, isEmpty);
    });

    test('a frase vai sem espaços sobrando, e vazia nem sai do celular', () async {
      final concluir = ConcluirMissao(repo);
      final missao = await ler({'confirmacao': 'frase'});
      banco.chamadas.clear();
      await expectLater(concluir(jogadorId: 'lia', missao: missao, frase: '   '), _falha('frase_obrigatoria'));
      expect(banco.chamadas, isEmpty);
      await concluir(jogadorId: 'lia', missao: missao, frase: '  Li 10 páginas ');
      expect(banco.chamadas.first.$2, {'p_ocorrencia_id': 'm1', 'p_frase': 'Li 10 páginas'});
    });
  });

  group('erros do banco', () {
    test('a mensagem para a pessoa vem do hint', () {
      final f = falhaDoBanco(
        const PostgrestException(message: 'missao_encerrada', code: 'P0001', hint: 'O dia dessa missão já passou.'),
      );
      expect((f.chave, f.mensagem), ('missao_encerrada', 'O dia dessa missão já passou.'));
    });

    test('passe vencido ou sessão encerrada: entrar de novo', () {
      for (final e in const [
        PostgrestException(message: 'JWT expired', code: 'PGRST303'),
        PostgrestException(message: 'nao_e_jogador', code: 'P0001', hint: 'Só o jogador...'),
      ]) {
        expect(falhaDoBanco(e).acabouASessao, isTrue);
      }
    });

    test('erro técnico não aparece para a criança', () {
      final f = falhaDoBanco(const PostgrestException(message: 'column x does not exist', code: '42703'));
      expect((f.chave, f.mensagem.contains('column')), ('erro_interno', false));
    });
  });

  group('o chefe ficou mais forte', () {
    late CarregarDia carregar;
    late CofreEmMemoria cofre;

    setUp(() {
      cofre = CofreEmMemoria();
      carregar = CarregarDia(repo, MemoriaDoChefeCofre(cofre));
    });

    Future<int> novas({required int missoes, required int vidaTotal}) async {
      banco.respostas['meu_dia'] = () => _diaJson(missoesDoChefe: missoes, vidaTotal: vidaTotal);
      return (await carregar('lia')).chefe!.missoesNovas;
    }

    test('conta uma vez só, quando a vida sobe', () async {
      expect(await novas(missoes: 5, vidaTotal: 4), 0, reason: 'primeira vez');
      expect(await novas(missoes: 7, vidaTotal: 6), 2);
      expect(await novas(missoes: 7, vidaTotal: 6), 0, reason: 'já viu');
      expect(await novas(missoes: 5, vidaTotal: 4), 0, reason: 'diminuiu');
    });

    test('cada jogador tem a sua memória', () async {
      await novas(missoes: 5, vidaTotal: 4);
      expect((await carregar('theo')).chefe!.missoesNovas, 0);
      expect(cofre.dados.keys, ['chefe_visto_lia', 'chefe_visto_theo']);
    });

    test('avisa o banco que o jogador viu o chefe; se falhar, o dia abre igual', () async {
      banco.respostas['marcar_chefe_visto'] = () => throw const Falha.semInternet();
      expect((await carregar('lia')).jogadorNome, 'Lia');
      expect(banco.nomes.last, 'marcar_chefe_visto');
      expect(banco.chamadas.last.$2, {'p_chefe_semana_id': 'c1'});
    });

    test('memória estragada não impede o dia de abrir', () async {
      cofre.dados['chefe_visto_lia'] = 'xx';
      expect((await carregar('lia')).chefe!.missoesNovas, 0);
    });
  });

  test('refeita, a missão dos dados de exemplo perde o recado', () async {
    final exemplo = MeuDiaRepositoryFake(atraso: Duration.zero, paraRevisar: true);
    final antes = (await exemplo.carregarDia(MeuDiaRepositoryFake.lia)).missoes.firstWhere((m) => m.recado != null);
    final dia = await exemplo.concluirMissao(
      jogadorId: MeuDiaRepositoryFake.lia,
      missaoId: antes.id,
      prova: antes.prova,
    );
    expect(dia.missoes.firstWhere((m) => m.id == antes.id).recado, isNull);
  });
}

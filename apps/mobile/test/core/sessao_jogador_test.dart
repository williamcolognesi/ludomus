import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/preferencias.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/sessao/sessao_remota.dart';

class _Remota implements SessaoRemota {
  Falha? falha;
  int renovacoes = 0;
  Preferencias? salvas;
  final encerradas = <String>[];

  @override
  Future<Passe> renovar({required String tokenDoAparelho, required Passe passe}) async {
    renovacoes++;
    if (falha != null) throw falha!;
    return _passe(const Duration(hours: 1), token: 'novo');
  }

  @override
  Future<Preferencias?> preferencias(Passe passe) async {
    if (falha != null) throw falha!;
    return salvas;
  }

  @override
  Future<void> encerrar(Passe passe) async {
    encerradas.add(passe.sessaoId);
    if (falha != null) throw falha!;
  }
}

Passe _passe(Duration validade, {String token = 'antigo'}) =>
    Passe(accessToken: token, sessaoId: 's1', expiraEm: DateTime.now().toUtc().add(validade));

const _lia = JogadorAtivo(id: 'lia', nome: 'Lia', faixa: Faixa.kid);
const _aparelho = Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza');

void main() {
  late CofreEmMemoria cofre;
  late _Remota remota;

  ProviderContainer abrir() {
    final c = ProviderContainer(
      overrides: [cofreProvider.overrideWithValue(cofre), sessaoRemotaProvider.overrideWithValue(remota)],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    cofre = CofreEmMemoria();
    remota = _Remota();
  });

  Future<ProviderContainer> comLia(Duration validade) async {
    final c = abrir();
    await c.read(aparelhoProvider.notifier).conectar(_aparelho);
    await c.read(sessaoJogadorProvider.notifier).entrar(_lia, _passe(validade));
    return c;
  }

  Future<ProviderContainer> reabrir() async {
    final c = abrir();
    await c.read(aparelhoProvider.notifier).restaurar();
    await c.read(sessaoJogadorProvider.notifier).restaurar();
    return c;
  }

  test('Fechou e abriu dentro de 1 hora: o jogador continua', () async {
    await comLia(const Duration(minutes: 30));
    final c = await reabrir();
    expect(c.read(aparelhoProvider)?.guildaNome, 'Guilda Souza');
    expect(c.read(sessaoJogadorProvider)?.nome, 'Lia');
  });

  test('Depois de 1 hora fechado, pede a senha, mas o celular continua na guilda', () async {
    await comLia(const Duration(seconds: -1));
    final c = await reabrir();
    expect(c.read(sessaoJogadorProvider), isNull);
    expect(c.read(aparelhoProvider), isNotNull);
    expect(cofre.dados.keys, ['aparelho']);
  });

  test('Ao sair da tela, renova: a 1 hora conta a partir dali', () async {
    final c = await comLia(const Duration(minutes: 30));
    await c.read(sessaoJogadorProvider.notifier).pausar();
    expect(remota.renovacoes, 1);
    expect(c.read(sessaoJogadorProvider.notifier).passe?.accessToken, 'novo');
  });

  test('Sem internet, o jogador continua no app', () async {
    final c = await comLia(const Duration(minutes: 30));
    remota.falha = const Falha.semInternet();
    await c.read(sessaoJogadorProvider.notifier).voltar();
    expect(c.read(sessaoJogadorProvider), isNotNull);
  });

  test('Sessão encerrada no servidor: volta para a entrada', () async {
    final c = await comLia(const Duration(minutes: 30));
    remota.falha = const Falha('sessao_encerrada', '');
    await c.read(sessaoJogadorProvider.notifier).voltar();
    expect(c.read(sessaoJogadorProvider), isNull);
    expect(c.read(aparelhoProvider), isNotNull);
  });

  test('Celular desconectado pelo Guardião: esquece a guilda e o jogador', () async {
    final c = await comLia(const Duration(minutes: 30));
    remota.falha = const Falha('aparelho_invalido', '');
    await c.read(sessaoJogadorProvider.notifier).voltar();
    expect(c.read(sessaoJogadorProvider), isNull);
    expect(c.read(aparelhoProvider), isNull);
    expect(cofre.dados, isEmpty);
  });

  test('O Guardião mudou no painel: o app aplica ao voltar do segundo plano', () async {
    final c = await comLia(const Duration(minutes: 30));
    expect(c.read(preferenciasAtivasProvider), const Preferencias());
    remota.salvas = const Preferencias(tema: LmTema.escuro, sons: false);
    await c.read(sessaoJogadorProvider.notifier).voltar();
    expect(c.read(preferenciasAtivasProvider), remota.salvas);
  });

  test('Abrir sem internet usa as últimas preferências', () async {
    final antes = await comLia(const Duration(minutes: 30));
    const escuro = Preferencias(tema: LmTema.escuro, tamanho: LmTamanhoLetra.maior);
    remota.salvas = escuro;
    await antes.read(sessaoJogadorProvider.notifier).voltar();
    remota.falha = const Falha.semInternet();
    final c = await reabrir();
    expect(c.read(preferenciasAtivasProvider), escuro);
  });

  test('Abrir com internet busca o que mudou enquanto estava fechado', () async {
    await comLia(const Duration(minutes: 30));
    remota.salvas = const Preferencias(altoContraste: true);
    final c = await reabrir();
    await pumpEventQueue();
    expect(c.read(preferenciasAtivasProvider).altoContraste, isTrue);
  });

  test('Ao sair, volta o padrão', () async {
    final c = await comLia(const Duration(minutes: 30));
    remota.salvas = const Preferencias(tema: LmTema.escuro);
    await c.read(sessaoJogadorProvider.notifier).voltar();
    await c.read(sessaoJogadorProvider.notifier).sair();
    expect(c.read(preferenciasAtivasProvider), const Preferencias());
  });

  test('Sair apaga o passe do celular mesmo sem internet', () async {
    final c = await comLia(const Duration(minutes: 30));
    remota.falha = const Falha.semInternet();
    await c.read(sessaoJogadorProvider.notifier).sair();
    expect(c.read(sessaoJogadorProvider), isNull);
    expect(cofre.dados.keys, ['aparelho']);
    expect(remota.encerradas, ['s1']);
  });
}

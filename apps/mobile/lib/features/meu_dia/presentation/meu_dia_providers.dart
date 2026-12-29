import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/aparelho.dart';
import '../../../core/sessao/cofre.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../../../core/supabase/envio_do_jogador.dart';
import '../data/captura_de_prova_aparelho.dart';
import '../data/envio_de_prova.dart';
import '../data/memoria_do_chefe_cofre.dart';
import '../data/meu_dia_repository_fake.dart';
import '../data/meu_dia_repository_supabase.dart';
import '../domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/captura_de_prova.dart';
import '../domain/repositorios/memoria_do_chefe.dart';
import '../domain/repositorios/meu_dia_repository.dart';

/// Injeção da camada de dados: o banco, ou os dados de exemplo quando o app roda sem Supabase.
/// Para ver os outros dias de exemplo: `--dart-define=DIA_DE_EXEMPLO=quando_puder`, `so_hoje`, `revisar`, `dica`,
/// `escolher` ou `ordem`.
final meuDiaRepositoryProvider = Provider<MeuDiaRepository>(
  (ref) => Env.temSupabase
      ? MeuDiaRepositorySupabase(
          ref.watch(chamarComoJogadorProvider),
          enviarProvaDaGuilda(
            ref.watch(aparelhoProvider.select((a) => a?.guildaId)) ?? '',
            ref.watch(enviarComoJogadorProvider),
          ),
        )
      : MeuDiaRepositoryFake(
          soFicouDeAntes: _diaDeExemplo == 'quando_puder',
          comUmaSoHoje: _diaDeExemplo == 'so_hoje',
          paraRevisar: _diaDeExemplo == 'revisar',
          comDica: _diaDeExemplo == 'dica',
          comEscolha: _diaDeExemplo == 'escolher',
          comOrdem: _diaDeExemplo == 'ordem',
        ),
);

const _diaDeExemplo = String.fromEnvironment('DIA_DE_EXEMPLO');

final capturaDeProvaProvider = Provider<CapturaDeProva>((ref) {
  final captura = CapturaDeProvaAparelho();
  ref.onDispose(captura.fechar);
  return captura;
});

final memoriaDoChefeProvider = Provider<MemoriaDoChefe>((ref) => MemoriaDoChefeCofre(ref.watch(cofreProvider)));

final carregarDiaProvider = Provider(
  (ref) => CarregarDia(ref.watch(meuDiaRepositoryProvider), ref.watch(memoriaDoChefeProvider)),
);
final concluirMissaoProvider = Provider((ref) => ConcluirMissao(ref.watch(meuDiaRepositoryProvider)));
final escolherOpcaoProvider = Provider((ref) => EscolherOpcao(ref.watch(meuDiaRepositoryProvider)));
final mudarOrdemProvider = Provider((ref) => MudarOrdem(ref.watch(meuDiaRepositoryProvider)));
final pedirAjudaProvider = Provider((ref) => PedirAjuda(ref.watch(meuDiaRepositoryProvider)));
final retomarMissaoProvider = Provider((ref) => RetomarMissao(ref.watch(meuDiaRepositoryProvider)));

/// A aba (manhã, tarde ou noite) em que cada jogador estava no dia. Fica fora da tela para o
/// jogador voltar à mesma missão quando o celular da família sai sozinho (US-E02).
final abasEscolhidasProvider = Provider((ref) => <(String, DateTime), Periodo>{});

/// Estado da tela Meu dia do jogador ativo.
class MeuDiaNotifier extends AsyncNotifier<Dia> {
  @override
  Future<Dia> build() async {
    // Só o id: mudar as preferências não recarrega o dia.
    final jogadorId = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    if (jogadorId == null) throw StateError('Nenhum jogador entrou no app.');
    try {
      return await ref.watch(carregarDiaProvider).call(jogadorId);
    } on Falha catch (f) {
      if (f.acabouASessao && ref.mounted && _jogadorId == jogadorId) _sair();
      rethrow;
    }
  }

  /// O servidor encerrou a sessão: volta para "Quem vai jogar?".
  void _sair() => unawaited(ref.read(sessaoJogadorProvider.notifier).sair());

  String? get _jogadorId => ref.read(sessaoJogadorProvider)?.id;

  Future<void> concluir(Missao missao, {String? frase, Uint8List? arquivo}) => _acao(
    (id) => ref.read(concluirMissaoProvider).call(jogadorId: id, missao: missao, frase: frase, arquivo: arquivo),
  );

  Future<void> escolher(Missao missao, int opcao) =>
      _acao((id) => ref.read(escolherOpcaoProvider).call(jogadorId: id, missao: missao, opcao: opcao));

  Future<void> mudarOrdem(Periodo periodo, List<String> missoes) =>
      _acao((id) => ref.read(mudarOrdemProvider).call(jogadorId: id, periodo: periodo, missoes: missoes));

  Future<void> pedirAjuda(String missaoId, {int etapa = 1}) =>
      _acao((id) => ref.read(pedirAjudaProvider).call(jogadorId: id, missaoId: missaoId, etapa: etapa));

  Future<void> retomar() => _acao((id) => ref.read(retomarMissaoProvider).call(jogadorId: id));

  /// Mantém o dia na tela enquanto a ação roda; se der erro, volta ao anterior
  /// e repassa o erro para a tela avisar.
  Future<void> _acao(Future<Dia> Function(String jogadorId) fazer) async {
    final id = _jogadorId;
    if (id == null) return;
    final anterior = state;
    try {
      final dia = await fazer(id);
      // Enquanto esperava, o jogador pode ter saído ou outro ter entrado.
      if (ref.mounted && _jogadorId == id) state = AsyncData(dia);
    } catch (e) {
      if (ref.mounted && _jogadorId == id) {
        state = anterior;
        if (e is Falha && e.acabouASessao) _sair();
      }
      rethrow;
    }
  }
}

final meuDiaProvider = AsyncNotifierProvider<MeuDiaNotifier, Dia>(
  MeuDiaNotifier.new,
  // A tela já tem "Tentar de novo".
  retry: (_, _) => null,
);

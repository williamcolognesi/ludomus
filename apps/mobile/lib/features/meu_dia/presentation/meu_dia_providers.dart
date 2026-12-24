import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sessao/sessao_jogador.dart';
import '../data/meu_dia_repository_fake.dart';
import '../domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/meu_dia_repository.dart';

/// Injeção da camada de dados. Quando a US-B03 sair, troque por
/// `MeuDiaRepositorySupabase` aqui, sem mexer nas telas.
/// Para ver os outros dias de exemplo: `--dart-define=DIA_DE_EXEMPLO=quando_puder` ou `so_hoje`.
final meuDiaRepositoryProvider = Provider<MeuDiaRepository>(
  (ref) => MeuDiaRepositoryFake(
    soFicouDeAntes: const String.fromEnvironment('DIA_DE_EXEMPLO') == 'quando_puder',
    comUmaSoHoje: const String.fromEnvironment('DIA_DE_EXEMPLO') == 'so_hoje',
  ),
);

final carregarDiaProvider = Provider((ref) => CarregarDia(ref.watch(meuDiaRepositoryProvider)));
final concluirMissaoProvider = Provider((ref) => ConcluirMissao(ref.watch(meuDiaRepositoryProvider)));
final pedirAjudaProvider = Provider((ref) => PedirAjuda(ref.watch(meuDiaRepositoryProvider)));
final retomarMissaoProvider = Provider((ref) => RetomarMissao(ref.watch(meuDiaRepositoryProvider)));

/// A aba (manhã, tarde ou noite) em que cada jogador estava no dia. Fica fora da tela para o
/// jogador voltar à mesma missão quando o celular da família sai sozinho (US-E02).
final abasEscolhidasProvider = Provider((ref) => <(String, DateTime), Periodo>{});

/// Estado da tela Meu dia do jogador ativo.
class MeuDiaNotifier extends AsyncNotifier<Dia> {
  @override
  Future<Dia> build() {
    // Só o id: mudar as preferências não recarrega o dia.
    final jogadorId = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    if (jogadorId == null) throw StateError('Nenhum jogador entrou no app.');
    return ref.watch(carregarDiaProvider).call(jogadorId);
  }

  String? get _jogadorId => ref.read(sessaoJogadorProvider)?.id;

  Future<void> concluir(String missaoId) => _acao(
        (id) => ref.read(concluirMissaoProvider).call(jogadorId: id, missaoId: missaoId),
      );

  Future<void> pedirAjuda(String missaoId, {int etapa = 1}) => _acao(
        (id) => ref.read(pedirAjudaProvider).call(jogadorId: id, missaoId: missaoId, etapa: etapa),
      );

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
      if (ref.mounted && _jogadorId == id) state = anterior;
      rethrow;
    }
  }
}

final meuDiaProvider = AsyncNotifierProvider<MeuDiaNotifier, Dia>(MeuDiaNotifier.new);

import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/meu_dia_repository.dart';

/// Dados de exemplo iguais ao protótipo (Guilda Souza: Lia e Theo), no mesmo
/// formato que o banco vai devolver. Usado até a US-B03 (missões) existir.
///
/// Aqui as regras são uma imitação simples só para a tela reagir. As regras
/// de verdade (estrela do dia, chefe, moedas) ficam no servidor.
class MeuDiaRepositoryFake implements MeuDiaRepository {
  /// [soFicouDeAntes] mostra o dia em que só há uma missão de uma vez só que ficou de antes;
  /// [comUmaSoHoje], o dia que começa com uma missão que vale só hoje.
  MeuDiaRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    bool soFicouDeAntes = false,
    bool comUmaSoHoje = false,
  }) {
    Dia preparar(Dia dia) => soFicouDeAntes
        ? _comUmaDeAntes(dia)
        : comUmaSoHoje
        ? _comUmaSoHoje(dia)
        : dia;
    _dias[lia] = preparar(_lia());
    _dias[theo] = preparar(_theo());
  }

  /// Os mesmos ids do `supabase/seed.sql`.
  static const lia = 'c0000000-0000-4000-8000-000000000001';
  static const theo = 'c0000000-0000-4000-8000-000000000002';

  /// Simula a espera da rede.
  final Duration atraso;
  final Map<String, Dia> _dias = {};

  @override
  Future<Dia> carregarDia(String jogadorId) async {
    await Future<void>.delayed(atraso);
    return _dia(jogadorId);
  }

  @override
  Future<Dia> concluirMissao({required String jogadorId, required String missaoId}) async {
    await Future<void>.delayed(atraso);
    final dia = _dia(jogadorId);
    final missao = dia.missoes.firstWhere((m) => m.id == missaoId);
    if (!missao.pendente) return dia;

    // A estrela e o chefe contam no envio. As moedas das missões com prova
    // só entram quando o Guardião aprova.
    final precisaGuardiao = missao.prova != Prova.nenhuma;
    final novoStatus = precisaGuardiao ? StatusMissao.esperandoGuardiao : StatusMissao.feita;
    final missoes = [for (final m in dia.missoes) m.id == missaoId ? m.copyWith(status: novoStatus) : m];

    final feitas = dia.estrela.feitas + 1;
    final ganhou = feitas >= dia.estrela.meta;
    final chefe = dia.chefe;
    return _dias[jogadorId] = dia.copyWith(
      missoes: missoes,
      moedas: precisaGuardiao ? dia.moedas : dia.moedas + missao.moedas,
      estrelas: dia.estrelas + (ganhou && !dia.estrela.ganhou ? 1 : 0),
      estrela: EstrelaDoDia(feitas: feitas, meta: dia.estrela.meta, ganhou: ganhou),
      chefe: chefe != null && missao.contaParaChefe
          ? Chefe(nome: chefe.nome, habilidade: chefe.habilidade, vida: chefe.vida - 1, vidaTotal: chefe.vidaTotal)
          : null,
    );
  }

  @override
  Future<Dia> pedirAjuda({required String jogadorId, required String missaoId, required int etapa}) async {
    await Future<void>.delayed(atraso);
    return _dias[jogadorId] = _dia(jogadorId).copyWith(ajuda: PedidoDeAjuda(missaoId: missaoId, etapa: etapa));
  }

  @override
  Future<Dia> retomarMissao({required String jogadorId}) async {
    await Future<void>.delayed(atraso);
    return _dias[jogadorId] = _dia(jogadorId).copyWith(limparAjuda: true);
  }

  Dia _dia(String jogadorId) {
    final dia = _dias[jogadorId];
    if (dia == null) throw StateError('O jogador "$jogadorId" não existe nos dados de exemplo.');
    return dia;
  }

  static Dia _comUmaSoHoje(Dia dia) => dia.copyWith(
        missoes: [
          Missao(
            id: 'cartao-da-vo',
            titulo: 'Fazer o cartão de aniversário da vó',
            icone: IconeMissao.brinquedos,
            periodo: dia.periodoPendente ?? Periodo.manha,
            etapas: 0,
            minutos: 15,
            prova: Prova.foto,
            xp: 15,
            moedas: 10,
            soHoje: true,
          ),
          ...dia.missoes,
        ],
      );

  static Dia _comUmaDeAntes(Dia dia) => dia.copyWith(
        estrela: const EstrelaDoDia(feitas: 0, meta: 1, ganhou: false),
        missoes: const [
          Missao(
            id: 'muda-de-feijao',
            titulo: 'Plantar uma muda de feijão',
            icone: IconeMissao.planta,
            periodo: Periodo.tarde,
            etapas: 0,
            prova: Prova.foto,
            xp: 15,
            moedas: 10,
            ficouDeAntes: true,
          ),
        ],
      );

  static Dia _lia() => Dia(
        jogadorId: lia,
        jogadorNome: 'Lia',
        faixa: Faixa.kid,
        data: agoraEmBrasilia(),
        estrelas: 12,
        moedas: 240,
        novidades: 4,
        estrela: const EstrelaDoDia(feitas: 1, meta: 3, ganhou: false),
        nivel: const NivelDoHeroi(numero: 4, titulo: 'Aventureiro', xp: 320, xpDoProximo: 400),
        chefe: const Chefe(nome: 'Cogumelo do Depois', habilidade: 'Cuidado', vida: 4, vidaTotal: 6),
        missoes: const [
          Missao(
            id: 'lia-dentes',
            titulo: 'Escovar os dentes',
            icone: IconeMissao.dentes,
            periodo: Periodo.manha,
            etapas: 2,
            minutos: 3,
            moedas: 5,
            status: StatusMissao.feita,
            contaParaChefe: true,
          ),
          Missao(
            id: 'lia-cama',
            titulo: 'Arrumar a cama',
            icone: IconeMissao.cama,
            periodo: Periodo.manha,
            etapas: 3,
            minutos: 5,
            prova: Prova.foto,
            moedas: 10,
          ),
          Missao(
            id: 'lia-mochila',
            titulo: 'Arrumar a mochila',
            icone: IconeMissao.mochila,
            periodo: Periodo.manha,
            etapas: 3,
            minutos: 5,
            moedas: 10,
          ),
          Missao(
            id: 'lia-plantas',
            titulo: 'Regar as plantas',
            icone: IconeMissao.planta,
            periodo: Periodo.tarde,
            etapas: 2,
            minutos: 5,
            moedas: 10,
            contaParaChefe: true,
          ),
          Missao(
            id: 'lia-brinquedos',
            titulo: 'Guardar os brinquedos',
            icone: IconeMissao.brinquedos,
            periodo: Periodo.noite,
            etapas: 2,
            minutos: 10,
            moedas: 10,
          ),
        ],
      );

  static Dia _theo() => Dia(
        jogadorId: theo,
        jogadorNome: 'Theo',
        faixa: Faixa.teen,
        data: agoraEmBrasilia(),
        estrelas: 18,
        moedas: 310,
        novidades: 2,
        estrela: const EstrelaDoDia(feitas: 1, meta: 3, ganhou: false),
        nivel: const NivelDoHeroi(numero: 4, titulo: 'Veterano', xp: 320, xpDoProximo: 400),
        chefe: const Chefe(nome: 'Cogumelo do Depois', habilidade: 'Ordem', vida: 5, vidaTotal: 6),
        missoes: const [
          Missao(
            id: 'theo-cama',
            titulo: 'Arrumar a cama',
            icone: IconeMissao.cama,
            periodo: Periodo.manha,
            etapas: 2,
            minutos: 5,
            xp: 15,
            moedas: 10,
            status: StatusMissao.feita,
            contaParaChefe: true,
          ),
          Missao(
            id: 'theo-leitura',
            titulo: 'Ler 10 páginas',
            icone: IconeMissao.livro,
            periodo: Periodo.tarde,
            etapas: 1,
            minutos: 20,
            xp: 20,
            prova: Prova.frase,
            moedas: 15,
          ),
          Missao(
            id: 'theo-mochila',
            titulo: 'Organizar a mochila',
            icone: IconeMissao.mochila,
            periodo: Periodo.noite,
            etapas: 3,
            minutos: 10,
            xp: 15,
            moedas: 10,
            contaParaChefe: true,
          ),
        ],
      );
}

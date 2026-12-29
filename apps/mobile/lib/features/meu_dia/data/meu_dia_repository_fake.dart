import 'dart:typed_data';

import '../../../core/heroi/visual_do_heroi.dart';
import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/meu_dia_repository.dart';

/// Dados de exemplo iguais ao protótipo (Guilda Souza: Lia e Theo), no mesmo
/// formato que o banco devolve. Usado quando o app roda sem Supabase e nos testes.
///
/// Aqui as regras são uma imitação simples só para a tela reagir. As regras
/// de verdade (estrela do dia, chefe, moedas) ficam no servidor.
class MeuDiaRepositoryFake implements MeuDiaRepository {
  /// [soFicouDeAntes] mostra o dia em que só há uma missão de uma vez só que ficou de antes;
  /// [comUmaSoHoje], o dia que começa com uma missão que vale só hoje; [paraRevisar], uma missão que voltou
  /// com recado; [comDica], a Dica do Guardião; [comEscolha], um Eu escolho (1 de 3); [comOrdem], a noite em que o jogador escolhe a ordem.
  MeuDiaRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    bool soFicouDeAntes = false,
    bool comUmaSoHoje = false,
    bool paraRevisar = false,
    bool comDica = false,
    bool comEscolha = false,
    bool comOrdem = false,
  }) {
    Dia preparar(Dia dia) => soFicouDeAntes
        ? _comUmaDeAntes(dia)
        : comUmaSoHoje
        ? _comUmaSoHoje(dia)
        : paraRevisar || comDica
        ? _comRecado(dia, dica: comDica)
        : comEscolha
        ? _comEscolha(dia)
        : comOrdem
        ? _comOrdem(dia)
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
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
    Uint8List? arquivo,
  }) async {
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
      podeOrdenar: {...dia.podeOrdenar}..remove(missao.periodo),
      moedas: precisaGuardiao ? dia.moedas : dia.moedas + missao.moedas,
      estrelas: dia.estrelas + (ganhou && !dia.estrela.ganhou ? 1 : 0),
      estrela: EstrelaDoDia(feitas: feitas, meta: dia.estrela.meta, ganhou: ganhou),
      chefe: chefe != null && missao.contaParaChefe
          ? Chefe(
              id: chefe.id,
              nome: chefe.nome,
              habilidade: chefe.habilidade,
              vida: chefe.vida - 1,
              vidaTotal: chefe.vidaTotal,
              missoes: chefe.missoes,
            )
          : null,
    );
  }

  @override
  Future<Dia> escolherOpcao({required String jogadorId, required String missaoId, required int opcao}) async {
    await Future<void>.delayed(atraso);
    final dia = _dia(jogadorId);
    return _dias[jogadorId] = dia.copyWith(
      missoes: [
        for (final m in dia.missoes)
          m.id == missaoId && m.pendente
              ? m.copyWith(titulo: m.opcoes[opcao - 1].titulo, icone: m.opcoes[opcao - 1].icone, escolha: opcao)
              : m,
      ],
    );
  }

  @override
  Future<Dia> mudarOrdem({required String jogadorId, required Periodo periodo, required List<String> missoes}) async {
    await Future<void>.delayed(atraso);
    final dia = _dia(jogadorId);
    final escolhidas = [for (final id in missoes) ...dia.missoes.where((m) => m.id == id)];
    return _dias[jogadorId] = dia.copyWith(
      missoes: [...escolhidas, ...dia.missoes.where((m) => !escolhidas.contains(m))],
    );
  }

  @override
  Future<void> marcarChefeVisto(String chefeId) async {}

  @override
  Future<Dia> pedirAjuda({required String jogadorId, required String missaoId, required int etapa}) async {
    await Future<void>.delayed(atraso);
    return _dias[jogadorId] = _dia(jogadorId).copyWith(
      ajuda: PedidoDeAjuda(missaoId: missaoId, etapa: etapa),
    );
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

  static Dia _comEscolha(Dia dia) {
    final kid = dia.faixa == Faixa.kid;
    return dia.copyWith(
      missoes: [
        Missao(
          id: 'eu-escolho',
          titulo: 'Eu escolho',
          icone: IconeMissao.escolha,
          periodo: dia.periodoPendente ?? Periodo.manha,
          etapas: 0,
          minutos: 15,
          prova: kid ? Prova.audio : Prova.nenhuma,
          xp: 20,
          moedas: kid ? 15 : 10,
          opcoes: kid
              ? const [
                  OpcaoDeMissao('Ler um livrinho por 15 min', IconeMissao.livro),
                  OpcaoDeMissao('Regar as plantas', IconeMissao.planta),
                  OpcaoDeMissao('Montar um quebra-cabeça', IconeMissao.quebraCabeca),
                ]
              : const [
                  OpcaoDeMissao('Caminhada de 20 min', IconeMissao.corrida),
                  OpcaoDeMissao('Treino em casa', IconeMissao.treino),
                  OpcaoDeMissao('Andar de bike', IconeMissao.bicicleta),
                ],
        ),
        ...dia.missoes,
      ],
    );
  }

  static Dia _comOrdem(Dia dia) {
    const banho = Missao(
      id: 'banho',
      titulo: 'Tomar banho',
      icone: IconeMissao.banho,
      periodo: Periodo.noite,
      etapas: 0,
      minutos: 15,
      xp: 10,
      moedas: 5,
    );
    Missao roupa(String titulo) => Missao(
      id: 'roupa',
      titulo: titulo,
      icone: IconeMissao.roupa,
      periodo: Periodo.noite,
      etapas: 0,
      minutos: 5,
      xp: 10,
      moedas: 5,
    );
    final noite = dia.faixa == Faixa.kid
        ? [
            banho,
            const Missao(
              id: 'brinquedos',
              titulo: 'Guardar os brinquedos',
              icone: IconeMissao.brinquedos,
              periodo: Periodo.noite,
              etapas: 3,
              minutos: 10,
              xp: 15,
              moedas: 10,
            ),
            roupa('Vestir o pijama'),
          ]
        : [
            banho,
            const Missao(
              id: 'leitura',
              titulo: 'Ler 10 páginas',
              icone: IconeMissao.livro,
              periodo: Periodo.noite,
              etapas: 0,
              minutos: 20,
              prova: Prova.frase,
              pedido: 'Conta em uma frase do que você mais curtiu na leitura.',
              xp: 15,
              moedas: 10,
            ),
            roupa('Separar a roupa de amanhã'),
          ];
    return dia.copyWith(
      podeOrdenar: {Periodo.noite},
      missoes: [
        // A leitura do Theo passa para a noite.
        ...dia.missoes.where((m) => m.periodo != Periodo.noite && m.titulo != 'Ler 10 páginas'),
        ...noite,
      ],
    );
  }

  static Dia _comRecado(Dia dia, {required bool dica}) {
    final kid = dia.faixa == Faixa.kid;
    final de = kid ? 'Mãe Ana' : 'Pai Carlos';
    final texto = kid ? 'Faltou esticar o lençol. Tenta de novo?' : 'Conta também de qual livro é?';
    final m = dia.missoes.firstWhere((m) => m.pendente);
    final nova = Missao(
      id: m.id,
      titulo: m.titulo,
      icone: m.icone,
      periodo: m.periodo,
      etapas: m.etapas,
      minutos: m.minutos,
      prova: m.prova,
      pedido: m.pedido,
      moedas: m.moedas,
      xp: m.xp,
      status: dica ? StatusMissao.aFazer : StatusMissao.devolvida,
      recado: dica ? null : Recado(texto: texto, de: de),
      dica: !dica
          ? null
          : Recado(
              texto: kid ? 'Estica o lençol antes de pôr o travesseiro.' : 'Conta também de qual livro é.',
              de: de,
            ),
    );
    return dia.copyWith(missoes: [for (final outra in dia.missoes) outra.id == m.id ? nova : outra]);
  }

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
    heroi: const Heroi(visual: VisualDoHeroi.fofo, usando: ['laco']),
    agenda: const [ItemDaAgenda(id: 'foto', titulo: 'Levar uma foto da família', faltamDias: 1)],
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
    heroi: const Heroi(visual: VisualDoHeroi.radical, usando: ['tenis']),
    agenda: const [ItemDaAgenda(id: 'ciencias', titulo: 'Prova de Ciências', faltamDias: 3, horario: '08:00')],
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

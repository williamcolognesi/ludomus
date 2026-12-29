import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';
import 'nota_da_missao.dart';
import 'opcoes_da_escolha.dart';

/// Moldura do destaque: a missão da vez ou o "tudo feito" do período.
class _Destaque extends StatelessWidget {
  const _Destaque({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LmCard(
    corDaBorda: context.cores.primaria,
    larguraDaBorda: 2,
    raio: LmTokens.radius3xl,
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
    child: child,
  );
}

/// A missão da vez no período escolhido, com "Começar" e "Já fiz".
class MissaoAtualCard extends StatelessWidget {
  const MissaoAtualCard({
    super.key,
    required this.missao,
    required this.faixa,
    required this.periodo,
    required this.aoComecar,
    required this.aoJaFiz,
    this.ajuda,
    this.ocupado = false,
    this.trocando = false,
    this.aoEscolher,
    this.aoTrocar,
  });

  final Missao missao;
  final Faixa faixa;
  final Periodo periodo;

  /// Pedido de ajuda aberto nesta missão. Não muda pontos.
  final PedidoDeAjuda? ajuda;
  final VoidCallback aoComecar;
  final VoidCallback aoJaFiz;
  final bool ocupado;

  /// Eu escolho: o jogador tocou em "Escolher outra" e as opções voltaram.
  final bool trocando;
  final ValueChanged<int>? aoEscolher;
  final VoidCallback? aoTrocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    final ajuda = this.ajuda;
    final recompensas = [
      if (textos.mostraXp(missao)) LmEtiqueta(texto: '+${missao.xp} XP', tipo: LmEtiquetaTipo.info),
      if (missao.moedas > 0)
        Semantics(
          label: '${missao.moedas} moedas',
          excludeSemantics: true,
          child: LmEtiqueta(texto: '+${missao.moedas}', tipo: LmEtiquetaTipo.moeda, icone: const LmMoeda(tamanho: 13)),
        ),
    ];

    final etiquetas = [
      if (missao.status == StatusMissao.devolvida)
        Padding(
          padding: const EdgeInsets.only(bottom: LmTokens.space1),
          child: LmEtiqueta(texto: textos.paraRevisar, tipo: LmEtiquetaTipo.info),
        ),
      if (missao.soHoje)
        Padding(
          padding: const EdgeInsets.only(bottom: LmTokens.space1),
          child: LmEtiqueta(texto: textos.soHoje, tipo: LmEtiquetaTipo.espera),
        ),
      if (missao.ficouDeAntes)
        Padding(
          padding: const EdgeInsets.only(bottom: LmTokens.space1),
          child: LmEtiqueta(
            texto: '${textos.quandoPuder}${missao.contaParaChefe ? ' · conta para o chefe' : ''}',
            tipo: LmEtiquetaTipo.espera,
          ),
        )
      else
        Text(textos.agora(missao, periodo), style: t.labelMedium?.copyWith(color: c.primariaEscura)),
    ];

    final aoEscolher = this.aoEscolher;
    if (aoEscolher != null && _mostraOpcoes(missao, trocando)) {
      return _Destaque(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in etiquetas) Align(alignment: AlignmentDirectional.centerStart, child: e),
            OpcoesDaEscolha(missao: missao, faixa: faixa, aoEscolher: aoEscolher, ocupado: ocupado),
          ],
        ),
      );
    }

    return _Destaque(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primariaSuave,
                  borderRadius: BorderRadius.circular(LmTokens.radiusCard),
                  border: c.bordaDeContraste,
                ),
                child: LmIcone(iconeDaMissao(missao.icone), tamanho: 38, cor: c.primariaEscura),
              ),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ajuda != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: LmTokens.space1),
                        child: LmEtiqueta(
                          texto: 'Esperando ajuda · parou na etapa ${ajuda.etapa}',
                          tipo: LmEtiquetaTipo.espera,
                        ),
                      ),
                    ...etiquetas,
                    Text(missao.titulo, style: t.titleMedium),
                    const SizedBox(height: LmTokens.spacePx2),
                    Text(textos.detalhes(missao), style: t.bodySmall),
                    if (missao.podeTrocarEscolha && aoTrocar != null)
                      _EscolherOutra(texto: textos.escolherOutra, aoTocar: ocupado ? null : aoTrocar),
                  ],
                ),
              ),
              if (!context.letraGrande) ...[
                const SizedBox(width: LmTokens.space4),
                Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: LmTokens.space1, children: recompensas),
              ],
            ],
          ),
          // Com letra grande, a recompensa desce para o título não ficar espremido.
          if (context.letraGrande) ...[
            const SizedBox(height: LmTokens.space4),
            Wrap(spacing: LmTokens.space3, runSpacing: LmTokens.space1, children: recompensas),
          ],
          if (NotaDaMissao.tem(missao)) ...[
            const SizedBox(height: LmTokens.space5),
            NotaDaMissao(missao: missao, faixa: faixa),
          ],
          const SizedBox(height: LmTokens.space5),
          _Acoes(
            missao: missao,
            faixa: faixa,
            comAjuda: ajuda != null,
            ocupado: ocupado,
            aoComecar: aoComecar,
            aoJaFiz: aoJaFiz,
          ),
          if (ajuda != null) ...[
            const SizedBox(height: LmTokens.space4),
            Text(
              textos.enquantoEspera,
              style: t.bodyMedium
                  ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                  .copyWith(color: c.textoSuave),
            ),
          ],
        ],
      ),
    );
  }
}

/// As opções aparecem antes da primeira escolha e quando o jogador quer trocar.
bool _mostraOpcoes(Missao m, bool trocando) => m.pendente && (m.faltaEscolher || (trocando && m.podeTrocarEscolha));

class _EscolherOutra extends StatelessWidget {
  const _EscolherOutra({required this.texto, required this.aoTocar});

  final String texto;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: aoTocar,
    style: TextButton.styleFrom(
      minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch),
      padding: EdgeInsets.zero,
      foregroundColor: context.cores.primariaEscura,
      textStyle: Theme.of(context).textTheme.labelLarge
          ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
          .copyWith(fontWeight: LmTokens.weightBlack, decoration: TextDecoration.underline),
    ),
    child: Text(texto),
  );
}

/// "Começar" e "Já fiz", ou o botão único das missões sem etapas.
class _Acoes extends StatelessWidget {
  const _Acoes({
    required this.missao,
    required this.faixa,
    required this.comAjuda,
    required this.ocupado,
    required this.aoComecar,
    required this.aoJaFiz,
    this.altura = 46,
  });

  final Missao missao;
  final Faixa faixa;
  final bool comAjuda;
  final bool ocupado;
  final VoidCallback aoComecar;
  final VoidCallback aoJaFiz;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    if (missao.etapas == 0) {
      return FilledButton(
        onPressed: ocupado ? null : aoJaFiz,
        style: FilledButton.styleFrom(minimumSize: Size(0, altura)),
        child: Text(textos.terminar(missao.prova), textAlign: TextAlign.center),
      );
    }
    return Row(
      children: [
        Expanded(
          child: FilledButton(
            onPressed: ocupado ? null : aoComecar,
            style: FilledButton.styleFrom(minimumSize: Size(0, altura)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: LmTokens.space3,
              children: [
                const LmIcone(LmIcones.comecar, tamanho: 16),
                Flexible(
                  child: Text(
                    comAjuda
                        ? textos.continuar
                        : missao.status == StatusMissao.devolvida
                        ? 'Refazer'
                        : 'Começar',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: LmTokens.space4),
        OutlinedButton(
          onPressed: ocupado ? null : aoJaFiz,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(0, altura),
            padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7),
            side: BorderSide(color: c.borda, width: c.larguraBorda),
            textStyle: t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase),
          ),
          child: Text('Já fiz', semanticsLabel: 'Já fiz: ${missao.titulo}'),
        ),
      ],
    );
  }
}

/// A missão de uma vez só que ficou de antes, num dia sem nada marcado para hoje.
/// Não tem abas nem prazo: fica aqui até a criança fazer.
class MissaoSemPressaCard extends StatelessWidget {
  const MissaoSemPressaCard({
    super.key,
    required this.missao,
    required this.faixa,
    required this.aoComecar,
    required this.aoJaFiz,
    this.ajuda,
    this.ocupado = false,
    this.trocando = false,
    this.aoEscolher,
    this.aoTrocar,
  });

  final Missao missao;
  final Faixa faixa;
  final PedidoDeAjuda? ajuda;
  final VoidCallback aoComecar;
  final VoidCallback aoJaFiz;
  final bool ocupado;

  /// Eu escolho: o jogador tocou em "Escolher outra" e as opções voltaram.
  final bool trocando;
  final ValueChanged<int>? aoEscolher;
  final VoidCallback? aoTrocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    final ajuda = this.ajuda;
    final apoio = t.bodyMedium
        ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
        .copyWith(color: c.textoSuave);
    final aoEscolher = this.aoEscolher;
    if (aoEscolher != null && _mostraOpcoes(missao, trocando)) {
      return LmCard(
        larguraDaBorda: 1,
        raio: LmTokens.radius3xl,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.space7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: LmTokens.space3,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LmEtiqueta(texto: textos.quandoPuder, tipo: LmEtiquetaTipo.espera),
            ),
            OpcoesDaEscolha(missao: missao, faixa: faixa, aoEscolher: aoEscolher, ocupado: ocupado),
            Text(textos.semPressaTexto, style: apoio),
          ],
        ),
      );
    }
    return LmCard(
      larguraDaBorda: 1,
      raio: LmTokens.radius3xl,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.space7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: LmTokens.spacePx48,
                height: LmTokens.spacePx48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primariaSuave,
                  borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                  border: c.bordaDeContraste,
                ),
                child: LmIcone(iconeDaMissao(missao.icone), tamanho: 26, cor: c.primariaEscura),
              ),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LmEtiqueta(
                      texto: ajuda != null
                          ? 'Esperando ajuda · parou na etapa ${ajuda.etapa}'
                          : missao.status == StatusMissao.devolvida
                          ? textos.paraRevisar
                          : textos.quandoPuder,
                      tipo: ajuda == null && missao.status == StatusMissao.devolvida
                          ? LmEtiquetaTipo.info
                          : LmEtiquetaTipo.espera,
                    ),
                    const SizedBox(height: LmTokens.space2),
                    Semantics(
                      header: true,
                      child: Text(
                        missao.titulo,
                        style: t.titleMedium
                            ?.apply(fontSizeFactor: LmTokens.fontSizeXlPlus / LmTokens.fontSize2xl)
                            .copyWith(height: 1.35),
                      ),
                    ),
                    Text(textos.detalhesComRecompensa(missao), style: apoio),
                    if (missao.podeTrocarEscolha && aoTrocar != null)
                      _EscolherOutra(texto: textos.escolherOutra, aoTocar: ocupado ? null : aoTrocar),
                  ],
                ),
              ),
            ],
          ),
          if (missao.pendente) ...[
            const SizedBox(height: LmTokens.space5),
            if (NotaDaMissao.tem(missao))
              NotaDaMissao(missao: missao, faixa: faixa)
            else
              Text(ajuda == null ? textos.semPressaTexto : textos.enquantoEspera, style: apoio),
            const SizedBox(height: LmTokens.space6),
            _Acoes(
              missao: missao,
              faixa: faixa,
              comAjuda: ajuda != null,
              ocupado: ocupado,
              aoComecar: aoComecar,
              aoJaFiz: aoJaFiz,
              altura: LmTokens.spacePx48,
            ),
          ] else ...[
            const SizedBox(height: LmTokens.space6),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
                decoration: BoxDecoration(
                  color: c.primariaMaisSuave,
                  borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                  border: c.bordaDeContraste,
                ),
                child: Text(textos.semPressaFeita(missao), style: t.labelLarge?.copyWith(color: c.primariaEscura)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// O período não tem mais nada para fazer.
class PeriodoSemMissaoCard extends StatelessWidget {
  const PeriodoSemMissaoCard({super.key, required this.texto, required this.feito});

  final String texto;

  /// Falso quando o período não tinha missões.
  final bool feito;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return _Destaque(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: feito ? c.acao : c.primariaSuave,
                shape: BoxShape.circle,
                border: c.bordaDeContraste,
              ),
              child: LmIcone(
                feito ? LmIcones.feito : LmIcones.descanso,
                tamanho: 20,
                cor: feito ? c.sobreAcao : c.primariaEscura,
              ),
            ),
            const SizedBox(width: LmTokens.space5),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.titleSmall
                    ?.apply(fontSizeFactor: LmTokens.fontSizeXl / LmTokens.fontSizeLg)
                    .copyWith(color: c.primariaEscura),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

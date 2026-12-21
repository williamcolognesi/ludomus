import 'package:flutter/material.dart';

import '../tokens/ludomus_tokens.g.dart';

/// Cores do Ludomus com nomes de uso, iguais nas duas faixas.
/// Nas telas, use `context.cores.primaria`, nunca uma cor fixa.
@immutable
class LmCores extends ThemeExtension<LmCores> {
  const LmCores({
    required this.fundo,
    required this.superficie,
    required this.borda,
    required this.texto,
    required this.textoSuave,
    required this.primaria,
    required this.primariaEscura,
    required this.primariaSuave,
    required this.primariaMaisSuave,
    required this.destaque,
    required this.sobrePrimaria,
    required this.contornoHeroi,
    this.estrela = LmTokens.rewardStar,
    this.moeda = LmTokens.rewardCoin,
    this.moedaEscura = LmTokens.rewardCoinDark,
    this.textoOuro = LmTokens.rewardGoldText,
    this.ouroSuave = LmTokens.rewardGoldSoft,
    this.ouroMaisSuave = LmTokens.rewardGoldSofter,
    this.perigo = LmTokens.statusDanger,
    this.textoPerigo = LmTokens.statusDangerText,
    this.perigoSuave = LmTokens.statusDangerSoft,
    this.info = LmTokens.statusInfo,
    this.infoSuave = LmTokens.statusInfoSoft,
  });

  final Color fundo;
  final Color superficie;
  final Color borda;
  final Color texto;
  final Color textoSuave;
  final Color primaria;
  final Color primariaEscura;
  final Color primariaSuave;
  final Color primariaMaisSuave;
  final Color destaque;
  final Color sobrePrimaria;
  final Color contornoHeroi;
  final Color estrela;
  final Color moeda;
  final Color moedaEscura;
  final Color textoOuro;
  final Color ouroSuave;
  final Color ouroMaisSuave;
  final Color perigo;
  final Color textoPerigo;
  final Color perigoSuave;
  final Color info;
  final Color infoSuave;

  /// Até 10 anos (Faísca).
  static const LmCores kid = LmCores(
    fundo: LmTokens.kidBackground,
    superficie: LmTokens.kidSurface,
    borda: LmTokens.kidBorder,
    texto: LmTokens.kidText,
    textoSuave: LmTokens.kidTextMuted,
    primaria: LmTokens.kidPrimary,
    primariaEscura: LmTokens.kidPrimaryDark,
    primariaSuave: LmTokens.kidPrimarySoft,
    primariaMaisSuave: LmTokens.kidPrimarySofter,
    destaque: LmTokens.kidAccent,
    sobrePrimaria: LmTokens.kidOnPrimary,
    contornoHeroi: LmTokens.heroFaiscaOutline,
  );

  /// 11 anos ou mais (Brasa).
  static const LmCores teen = LmCores(
    fundo: LmTokens.teenBackground,
    superficie: LmTokens.teenSurface,
    borda: LmTokens.teenBorder,
    texto: LmTokens.teenText,
    textoSuave: LmTokens.teenTextMuted,
    primaria: LmTokens.teenPrimary,
    primariaEscura: LmTokens.teenPrimaryDark,
    primariaSuave: LmTokens.teenPrimarySoft,
    primariaMaisSuave: LmTokens.teenPrimarySofter,
    destaque: LmTokens.teenAccent,
    sobrePrimaria: LmTokens.teenOnPrimary,
    contornoHeroi: LmTokens.heroBrasaOutline,
  );

  @override
  LmCores copyWith({Color? primaria, Color? fundo}) => LmCores(
        fundo: fundo ?? this.fundo,
        superficie: superficie,
        borda: borda,
        texto: texto,
        textoSuave: textoSuave,
        primaria: primaria ?? this.primaria,
        primariaEscura: primariaEscura,
        primariaSuave: primariaSuave,
        primariaMaisSuave: primariaMaisSuave,
        destaque: destaque,
        sobrePrimaria: sobrePrimaria,
        contornoHeroi: contornoHeroi,
        estrela: estrela,
        moeda: moeda,
        moedaEscura: moedaEscura,
        textoOuro: textoOuro,
        ouroSuave: ouroSuave,
        ouroMaisSuave: ouroMaisSuave,
        perigo: perigo,
        textoPerigo: textoPerigo,
        perigoSuave: perigoSuave,
        info: info,
        infoSuave: infoSuave,
      );

  @override
  LmCores lerp(ThemeExtension<LmCores>? other, double t) {
    if (other is! LmCores) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return LmCores(
      fundo: l(fundo, other.fundo),
      superficie: l(superficie, other.superficie),
      borda: l(borda, other.borda),
      texto: l(texto, other.texto),
      textoSuave: l(textoSuave, other.textoSuave),
      primaria: l(primaria, other.primaria),
      primariaEscura: l(primariaEscura, other.primariaEscura),
      primariaSuave: l(primariaSuave, other.primariaSuave),
      primariaMaisSuave: l(primariaMaisSuave, other.primariaMaisSuave),
      destaque: l(destaque, other.destaque),
      sobrePrimaria: l(sobrePrimaria, other.sobrePrimaria),
      contornoHeroi: l(contornoHeroi, other.contornoHeroi),
      estrela: l(estrela, other.estrela),
      moeda: l(moeda, other.moeda),
      moedaEscura: l(moedaEscura, other.moedaEscura),
      textoOuro: l(textoOuro, other.textoOuro),
      ouroSuave: l(ouroSuave, other.ouroSuave),
      ouroMaisSuave: l(ouroMaisSuave, other.ouroMaisSuave),
      perigo: l(perigo, other.perigo),
      textoPerigo: l(textoPerigo, other.textoPerigo),
      perigoSuave: l(perigoSuave, other.perigoSuave),
      info: l(info, other.info),
      infoSuave: l(infoSuave, other.infoSuave),
    );
  }
}

extension LmCoresNoContexto on BuildContext {
  LmCores get cores => Theme.of(this).extension<LmCores>()!;
}

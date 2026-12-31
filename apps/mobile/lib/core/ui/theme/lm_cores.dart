import 'package:flutter/material.dart';

import '../tokens/ludomus_tokens.g.dart';

/// Cores do Ludomus com nomes de uso, iguais nas duas faixas.
/// Nas telas, use `context.cores.primaria`, nunca uma cor fixa.
///
/// Regra de contraste: texto sobre cor usa `acao` + `sobreAcao` (4,5:1 ou mais).
/// `primaria` é para barras, ícones e bordas; no Faísca ela não aguenta texto branco.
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
    required this.acao,
    required this.sobreAcao,
    required this.contornoHeroi,
    required this.chefe,
    required this.chefeSuave,
    required this.textoChefe,
    required this.sombraHeroi,
    required this.faixaAbas,
    required this.contornoBolinha,
    required this.bordaForte,
    this.larguraBorda = 1,
    this.estrela = LmTokens.rewardStar,
    this.moeda = LmTokens.rewardCoin,
    this.moedaEscura = LmTokens.rewardCoinDark,
    this.textoOuro = LmTokens.rewardGoldText,
    this.ouroSuave = LmTokens.rewardGoldSoft,
    this.ouroMaisSuave = LmTokens.rewardGoldSofter,
    this.perigo = LmTokens.statusDanger,
    this.perigoAcao = LmTokens.statusDangerAction,
    this.textoPerigo = LmTokens.statusDangerText,
    this.perigoSuave = LmTokens.statusDangerSoft,
    this.textoSucesso = LmTokens.statusSuccessText,
    this.sucessoSuave = LmTokens.statusSuccessSoft,
    this.textoAviso = LmTokens.statusWarningText,
    this.avisoSuave = LmTokens.statusWarningSoft,
    this.info = LmTokens.statusInfo,
    this.infoSuave = LmTokens.statusInfoSoft,
    this.desabilitado = LmTokens.neutralDisabled,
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

  /// Fundo de botão e etiqueta com texto. Sempre com `sobreAcao`.
  final Color acao;
  final Color sobreAcao;
  final Color contornoHeroi;

  /// Barra de vida, fundo do desenho e texto do chefe da semana.
  final Color chefe;
  final Color chefeSuave;
  final Color textoChefe;

  /// Sombra no chão, embaixo do herói. No escuro e no alto contraste ela some no fundo.
  final Color sombraHeroi;

  /// Fundo da faixa das abas Manhã / Tarde / Noite.
  final Color faixaAbas;

  /// Contorno das bolinhas da estrela do dia.
  final Color contornoBolinha;

  /// Tracejados, bolinhas e contorno da estrela vazia: mais forte que a borda.
  final Color bordaForte;

  /// 1 nos temas normais, 2 no alto contraste.
  final double larguraBorda;

  /// No alto contraste, fundos suaves são iguais à superfície: o que separa é a borda.
  bool get altoContraste => larguraBorda >= 2;

  /// Borda de avisos e etiquetas; só aparece no alto contraste.
  Border? get bordaDeContraste => altoContraste ? Border.all(color: borda, width: larguraBorda) : null;
  final Color estrela;
  final Color moeda;
  final Color moedaEscura;
  final Color textoOuro;
  final Color ouroSuave;
  final Color ouroMaisSuave;
  final Color perigo;
  final Color perigoAcao;

  /// Texto sobre `perigoAcao`, igual em todos os temas.
  Color get sobrePerigoAcao => LmTokens.kidOnAction;
  final Color textoPerigo;
  final Color perigoSuave;
  final Color textoSucesso;
  final Color sucessoSuave;
  final Color textoAviso;
  final Color avisoSuave;
  final Color info;
  final Color infoSuave;
  final Color desabilitado;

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
    acao: LmTokens.kidAction,
    sobreAcao: LmTokens.kidOnAction,
    contornoHeroi: LmTokens.heroFaiscaOutline,
    chefe: LmTokens.kidBossLife,
    chefeSuave: LmTokens.kidBossSoft,
    textoChefe: LmTokens.statusOrangeText,
    sombraHeroi: LmTokens.kidHeroShadow,
    faixaAbas: LmTokens.kidTabsBackground,
    contornoBolinha: LmTokens.kidStarDotBorder,
    bordaForte: LmTokens.kidDot,
    desabilitado: LmTokens.kidDisabled,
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
    acao: LmTokens.teenAction,
    sobreAcao: LmTokens.teenOnAction,
    contornoHeroi: LmTokens.heroBrasaOutline,
    chefe: LmTokens.teenBossLife,
    chefeSuave: LmTokens.teenBossSoft,
    textoChefe: LmTokens.teenBossText,
    sombraHeroi: LmTokens.teenHeroShadow,
    faixaAbas: LmTokens.teenTabsBackground,
    contornoBolinha: LmTokens.teenBorder,
    bordaForte: LmTokens.neutralDisabled,
  );

  /// Tema escuro do Faísca.
  static const LmCores kidEscuro = LmCores(
    fundo: LmTokens.darkKidBackground,
    superficie: LmTokens.darkKidSurface,
    borda: LmTokens.darkKidBorder,
    texto: LmTokens.darkKidText,
    textoSuave: LmTokens.darkKidTextMuted,
    primaria: LmTokens.darkKidAction,
    primariaEscura: LmTokens.darkKidAccentText,
    primariaSuave: LmTokens.darkKidBorder,
    primariaMaisSuave: LmTokens.darkKidSurface,
    destaque: LmTokens.darkKidAction,
    sobrePrimaria: LmTokens.darkKidOnAction,
    acao: LmTokens.darkKidAction,
    sobreAcao: LmTokens.darkKidOnAction,
    contornoHeroi: LmTokens.heroFaiscaOutline,
    chefe: LmTokens.darkKidBossLife,
    chefeSuave: LmTokens.darkKidBossSoft,
    textoChefe: LmTokens.darkKidGoldText,
    sombraHeroi: LmTokens.darkKidHeroShadow,
    faixaAbas: LmTokens.darkKidTabsBackground,
    contornoBolinha: LmTokens.darkKidStarDotBorder,
    bordaForte: LmTokens.darkKidDisabled,
    desabilitado: LmTokens.darkKidDisabled,
    larguraBorda: LmTokens.darkKidBorderWidth,
    textoPerigo: LmTokens.darkKidDangerText,
    textoAviso: LmTokens.darkKidWarningText,
    textoSucesso: LmTokens.darkKidSuccessText,
    textoOuro: LmTokens.darkKidGoldText,
    ouroSuave: LmTokens.darkKidGoldSoft,
    ouroMaisSuave: LmTokens.darkKidGoldSoft,
    perigoSuave: LmTokens.darkKidDangerSoft,
    sucessoSuave: LmTokens.darkKidSuccessSoft,
    avisoSuave: LmTokens.darkKidWarningSoft,
    info: LmTokens.darkKidInfoText,
    infoSuave: LmTokens.darkKidInfoSoft,
  );

  /// Tema escuro do Brasa.
  static const LmCores teenEscuro = LmCores(
    fundo: LmTokens.darkTeenBackground,
    superficie: LmTokens.darkTeenSurface,
    borda: LmTokens.darkTeenBorder,
    texto: LmTokens.darkTeenText,
    textoSuave: LmTokens.darkTeenTextMuted,
    primaria: LmTokens.darkTeenAction,
    primariaEscura: LmTokens.darkTeenAccentText,
    primariaSuave: LmTokens.darkTeenBorder,
    primariaMaisSuave: LmTokens.darkTeenSurface,
    destaque: LmTokens.darkTeenAction,
    sobrePrimaria: LmTokens.darkTeenOnAction,
    acao: LmTokens.darkTeenAction,
    sobreAcao: LmTokens.darkTeenOnAction,
    contornoHeroi: LmTokens.heroBrasaOutline,
    chefe: LmTokens.darkTeenBossLife,
    chefeSuave: LmTokens.darkTeenBossSoft,
    textoChefe: LmTokens.darkTeenBossText,
    sombraHeroi: LmTokens.darkTeenHeroShadow,
    faixaAbas: LmTokens.darkTeenTabsBackground,
    contornoBolinha: LmTokens.darkTeenStarDotBorder,
    bordaForte: LmTokens.darkTeenDisabled,
    desabilitado: LmTokens.darkTeenDisabled,
    larguraBorda: LmTokens.darkTeenBorderWidth,
    textoPerigo: LmTokens.darkTeenDangerText,
    textoAviso: LmTokens.darkTeenWarningText,
    textoSucesso: LmTokens.darkTeenSuccessText,
    textoOuro: LmTokens.darkTeenGoldText,
    ouroSuave: LmTokens.darkTeenGoldSoft,
    ouroMaisSuave: LmTokens.darkTeenGoldSoft,
    perigoSuave: LmTokens.darkTeenDangerSoft,
    sucessoSuave: LmTokens.darkTeenSuccessSoft,
    avisoSuave: LmTokens.darkTeenWarningSoft,
    info: LmTokens.darkTeenInfoText,
    infoSuave: LmTokens.darkTeenInfoSoft,
  );

  /// Alto contraste claro (preto no branco). Igual nas duas faixas, só muda o herói.
  static LmCores altoContrasteClaro({required Color contornoHeroi}) => LmCores(
        fundo: LmTokens.highContrastLightBackground,
        chefe: LmTokens.highContrastLightBossLife,
        chefeSuave: LmTokens.highContrastLightBossSoft,
        textoChefe: LmTokens.highContrastLightBossText,
        sombraHeroi: LmTokens.highContrastLightHeroShadow,
        faixaAbas: LmTokens.highContrastLightTabsBackground,
        contornoBolinha: LmTokens.highContrastLightStarDotBorder,
        bordaForte: LmTokens.highContrastLightBorder,
        superficie: LmTokens.highContrastLightSurface,
        borda: LmTokens.highContrastLightBorder,
        texto: LmTokens.highContrastLightText,
        textoSuave: LmTokens.highContrastLightTextMuted,
        primaria: LmTokens.highContrastLightAction,
        primariaEscura: LmTokens.highContrastLightAccentText,
        primariaSuave: LmTokens.highContrastLightSurface,
        primariaMaisSuave: LmTokens.highContrastLightSurface,
        destaque: LmTokens.highContrastLightAction,
        sobrePrimaria: LmTokens.highContrastLightOnAction,
        acao: LmTokens.highContrastLightAction,
        sobreAcao: LmTokens.highContrastLightOnAction,
        contornoHeroi: contornoHeroi,
        larguraBorda: LmTokens.highContrastLightBorderWidth,
        textoPerigo: LmTokens.highContrastLightDangerText,
        textoAviso: LmTokens.highContrastLightWarningText,
        textoSucesso: LmTokens.highContrastLightSuccessText,
        textoOuro: LmTokens.highContrastLightGoldText,
        ouroSuave: LmTokens.highContrastLightGoldSoft,
        ouroMaisSuave: LmTokens.highContrastLightGoldSoft,
        perigoSuave: LmTokens.highContrastLightDangerSoft,
        sucessoSuave: LmTokens.highContrastLightSuccessSoft,
        avisoSuave: LmTokens.highContrastLightWarningSoft,
        info: LmTokens.highContrastLightInfoText,
        infoSuave: LmTokens.highContrastLightInfoSoft,
      );

  /// Alto contraste escuro (branco e amarelo no preto).
  static LmCores altoContrasteEscuro({required Color contornoHeroi}) => LmCores(
        fundo: LmTokens.highContrastDarkBackground,
        chefe: LmTokens.highContrastDarkBossLife,
        chefeSuave: LmTokens.highContrastDarkBossSoft,
        textoChefe: LmTokens.highContrastDarkBossText,
        sombraHeroi: LmTokens.highContrastDarkHeroShadow,
        faixaAbas: LmTokens.highContrastDarkTabsBackground,
        contornoBolinha: LmTokens.highContrastDarkStarDotBorder,
        bordaForte: LmTokens.highContrastDarkBorder,
        superficie: LmTokens.highContrastDarkSurface,
        borda: LmTokens.highContrastDarkBorder,
        texto: LmTokens.highContrastDarkText,
        textoSuave: LmTokens.highContrastDarkTextMuted,
        primaria: LmTokens.highContrastDarkAction,
        primariaEscura: LmTokens.highContrastDarkAccentText,
        primariaSuave: LmTokens.highContrastDarkSurface,
        primariaMaisSuave: LmTokens.highContrastDarkSurface,
        destaque: LmTokens.highContrastDarkAction,
        sobrePrimaria: LmTokens.highContrastDarkOnAction,
        acao: LmTokens.highContrastDarkAction,
        sobreAcao: LmTokens.highContrastDarkOnAction,
        contornoHeroi: contornoHeroi,
        larguraBorda: LmTokens.highContrastDarkBorderWidth,
        textoPerigo: LmTokens.highContrastDarkDangerText,
        textoAviso: LmTokens.highContrastDarkWarningText,
        textoSucesso: LmTokens.highContrastDarkSuccessText,
        textoOuro: LmTokens.highContrastDarkGoldText,
        ouroSuave: LmTokens.highContrastDarkGoldSoft,
        ouroMaisSuave: LmTokens.highContrastDarkGoldSoft,
        perigoSuave: LmTokens.highContrastDarkDangerSoft,
        sucessoSuave: LmTokens.highContrastDarkSuccessSoft,
        avisoSuave: LmTokens.highContrastDarkWarningSoft,
        info: LmTokens.highContrastDarkInfoText,
        infoSuave: LmTokens.highContrastDarkInfoSoft,
      );

  @override
  LmCores copyWith({Color? primaria, Color? fundo, Color? acao}) => LmCores(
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
        acao: acao ?? this.acao,
        sobreAcao: sobreAcao,
        contornoHeroi: contornoHeroi,
        chefe: chefe,
        chefeSuave: chefeSuave,
        textoChefe: textoChefe,
        sombraHeroi: sombraHeroi,
        faixaAbas: faixaAbas,
        contornoBolinha: contornoBolinha,
        bordaForte: bordaForte,
        larguraBorda: larguraBorda,
        estrela: estrela,
        moeda: moeda,
        moedaEscura: moedaEscura,
        textoOuro: textoOuro,
        ouroSuave: ouroSuave,
        ouroMaisSuave: ouroMaisSuave,
        perigo: perigo,
        perigoAcao: perigoAcao,
        textoPerigo: textoPerigo,
        perigoSuave: perigoSuave,
        textoSucesso: textoSucesso,
        sucessoSuave: sucessoSuave,
        textoAviso: textoAviso,
        avisoSuave: avisoSuave,
        info: info,
        infoSuave: infoSuave,
        desabilitado: desabilitado,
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
      acao: l(acao, other.acao),
      sobreAcao: l(sobreAcao, other.sobreAcao),
      contornoHeroi: l(contornoHeroi, other.contornoHeroi),
      chefe: l(chefe, other.chefe),
      chefeSuave: l(chefeSuave, other.chefeSuave),
      textoChefe: l(textoChefe, other.textoChefe),
      sombraHeroi: l(sombraHeroi, other.sombraHeroi),
      faixaAbas: l(faixaAbas, other.faixaAbas),
      contornoBolinha: l(contornoBolinha, other.contornoBolinha),
      bordaForte: l(bordaForte, other.bordaForte),
      larguraBorda: larguraBorda + (other.larguraBorda - larguraBorda) * t,
      estrela: l(estrela, other.estrela),
      moeda: l(moeda, other.moeda),
      moedaEscura: l(moedaEscura, other.moedaEscura),
      textoOuro: l(textoOuro, other.textoOuro),
      ouroSuave: l(ouroSuave, other.ouroSuave),
      ouroMaisSuave: l(ouroMaisSuave, other.ouroMaisSuave),
      perigo: l(perigo, other.perigo),
      perigoAcao: l(perigoAcao, other.perigoAcao),
      textoPerigo: l(textoPerigo, other.textoPerigo),
      perigoSuave: l(perigoSuave, other.perigoSuave),
      textoSucesso: l(textoSucesso, other.textoSucesso),
      sucessoSuave: l(sucessoSuave, other.sucessoSuave),
      textoAviso: l(textoAviso, other.textoAviso),
      avisoSuave: l(avisoSuave, other.avisoSuave),
      info: l(info, other.info),
      infoSuave: l(infoSuave, other.infoSuave),
      desabilitado: l(desabilitado, other.desabilitado),
    );
  }
}

extension LmCoresNoContexto on BuildContext {
  LmCores get cores => Theme.of(this).extension<LmCores>()!;
}

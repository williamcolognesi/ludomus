import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sessao/faixa.dart';
import '../../sessao/preferencias.dart';
import '../tokens/ludomus_tokens.g.dart';
import 'lm_cores.dart';

export '../../sessao/preferencias.dart';

extension on LmFonte {
  String get familia => switch (this) {
    LmFonte.padrao => LmTokens.fontFamilyPadrao,
    LmFonte.leituraFacil => LmTokens.fontFamilyLeituraFacil,
    LmFonte.dislexia => LmTokens.fontFamilyDislexia,
  };
}

extension on LmTamanhoLetra {
  double get fator => switch (this) {
    LmTamanhoLetra.padrao => LmTokens.fontScalePadrao,
    LmTamanhoLetra.grande => LmTokens.fontScaleGrande,
    LmTamanhoLetra.maior => LmTokens.fontScaleMaior,
    LmTamanhoLetra.maximo => LmTokens.fontScaleMaximo,
  };
}

/// Tema do app. As duas faixas usam os mesmos componentes; muda só a cor.
abstract final class LudomusTheme {
  /// `botoesGrandes`: telas de entrada, em que o protótipo usa botões com letra maior.
  static ThemeData para(Faixa faixa, {Preferencias prefs = const Preferencias(), bool botoesGrandes = false}) {
    final kid = faixa == Faixa.kid;
    final escuro = prefs.tema == LmTema.escuro;
    final contorno = kid ? LmTokens.heroFaiscaOutline : LmTokens.heroBrasaOutline;
    final LmCores cores;
    if (prefs.altoContraste) {
      cores = escuro
          ? LmCores.altoContrasteEscuro(contornoHeroi: contorno)
          : LmCores.altoContrasteClaro(contornoHeroi: contorno);
    } else if (escuro) {
      cores = kid ? LmCores.kidEscuro : LmCores.teenEscuro;
    } else {
      cores = kid ? LmCores.kid : LmCores.teen;
    }
    return _montar(cores, escuro ? Brightness.dark : Brightness.light, prefs, botoesGrandes);
  }

  static ThemeData _montar(LmCores c, Brightness brilho, Preferencias prefs, bool botoesGrandes) {
    final familia = prefs.fonte.familia;
    final dislexia = prefs.fonte == LmFonte.dislexia;
    final base = ThemeData(useMaterial3: true, brightness: brilho, fontFamily: familia);

    final f = prefs.tamanho.fator;

    // Escala medida no protótipo. Tamanho, peso, altura e espaço entre letras são todos
    // definidos aqui: o que faltar vem do Material, que abre as letras e afina o texto.
    TextStyle letra(double tamanho, FontWeight peso, double altura, {Color? cor}) => TextStyle(
      fontFamily: familia,
      fontSize: tamanho * f,
      fontWeight: peso,
      height: altura,
      // Para dislexia: mais espaço entre letras e palavras, proporcional ao tamanho.
      letterSpacing: dislexia ? tamanho * f * LmTokens.dislexiaLetterSpacingEm : 0,
      wordSpacing: dislexia ? tamanho * f * LmTokens.dislexiaWordSpacingEm : 0,
      color: cor ?? c.texto,
    );

    const apoio = LmTokens.weightBold;
    const forte = LmTokens.weightExtrabold;
    const maximo = LmTokens.weightBlack;
    // 34, 28, 24 e 17 são do protótipo e ainda não têm token.
    final t = base.textTheme.copyWith(
      displaySmall: letra(34, maximo, 1.2), // Ludomus
      headlineLarge: letra(28, maximo, 1.2), // Quem vai jogar?
      headlineMedium: letra(LmTokens.fontSize5xl, maximo, 1.2), // títulos da entrada
      headlineSmall: letra(24, maximo, 1.2), // Oi, Lia!
      titleLarge: letra(LmTokens.fontSize4xl, forte, 1.15), // Olá, Lia!
      titleMedium: letra(LmTokens.fontSize2xl, forte, 1.2), // nome da missão
      titleSmall: letra(LmTokens.fontSizeLg, forte, 1.35), // nome do chefe
      bodyLarge: letra(LmTokens.fontSizeLg, apoio, 1.4),
      bodyMedium: letra(LmTokens.fontSizeBase, apoio, 1.4),
      bodySmall: letra(LmTokens.fontSizeSm, apoio, 1.35, cor: c.textoSuave),
      labelLarge: letra(LmTokens.fontSizeBase, forte, 1.35),
      labelMedium: letra(LmTokens.fontSizeSm, forte, 1.35),
      labelSmall: letra(LmTokens.fontSizeXs, forte, 1.35),
    );
    // Sem cor: cada botão põe a sua.
    TextStyle doBotao(double tamanho, FontWeight peso) => TextStyle(
      fontFamily: familia,
      fontSize: tamanho * f,
      fontWeight: peso,
      letterSpacing: dislexia ? tamanho * f * LmTokens.dislexiaLetterSpacingEm : 0,
      wordSpacing: dislexia ? tamanho * f * LmTokens.dislexiaWordSpacingEm : 0,
    );
    final botaoPrincipal = botoesGrandes ? doBotao(17, maximo) : doBotao(LmTokens.fontSizeLg, forte);
    final botaoSecundario = doBotao(botoesGrandes ? LmTokens.fontSizeXl : LmTokens.fontSizeBase, forte);

    final esquema = (brilho == Brightness.dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: c.acao,
      onPrimary: c.sobreAcao,
      secondary: c.destaque,
      surface: c.superficie,
      onSurface: c.texto,
      outline: c.borda,
      error: c.perigoAcao,
      onError: Colors.white,
    );

    return base.copyWith(
      scaffoldBackgroundColor: c.fundo,
      colorScheme: esquema,
      dividerColor: c.borda,
      textTheme: t,
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: c.acao,
              foregroundColor: c.sobreAcao,
              minimumSize: const Size(0, 52),
              shape: const StadiumBorder(),
              textStyle: botaoPrincipal,
              disabledBackgroundColor: c.altoContraste ? c.superficie : c.borda,
              disabledForegroundColor: c.textoSuave,
            ).copyWith(
              // No alto contraste, apagado é só o contorno: fundo cheio é o botão que já dá para tocar.
              side: WidgetStateProperty.resolveWith(
                (estados) => c.altoContraste && estados.contains(WidgetState.disabled)
                    ? BorderSide(color: c.borda, width: c.larguraBorda)
                    : null,
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.texto,
          backgroundColor: c.superficie,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          side: BorderSide(color: c.borda, width: c.larguraBorda),
          textStyle: botaoSecundario,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.superficie,
        // O protótipo marca a aba só pela cor e pelo peso.
        indicatorColor: Colors.transparent,
        height: 76,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => TextStyle(
            fontFamily: familia,
            // Os 4 nomes dividem a largura da tela: acima disso, "Conquistas" não cabe (a Lexend é mais larga).
            fontSize: LmTokens.fontSizeSm * math.min(f, dislexia ? LmTokens.fontScaleGrande : LmTokens.fontScaleMaior),
            fontWeight: estados.contains(WidgetState.selected) ? forte : apoio,
            letterSpacing: 0,
            decoration: c.altoContraste && estados.contains(WidgetState.selected) ? TextDecoration.underline : null,
            decorationThickness: 2,
            color: estados.contains(WidgetState.selected) ? c.primariaEscura : c.textoSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(color: estados.contains(WidgetState.selected) ? c.primariaEscura : c.textoSuave),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.superficie,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(LmTokens.radiusSheet)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      extensions: [c],
    );
  }
}

extension LmLetraNoContexto on BuildContext {
  /// Letra grande, do sistema ou da Acessibilidade: o que fica lado a lado passa para baixo.
  bool get letraGrande =>
      MediaQuery.textScalerOf(this).scale(Theme.of(this).textTheme.bodyMedium!.fontSize!) > LmTokens.fontSizeXl;

  /// Tema claro sem alto contraste: só nele valem as cores fixas do protótipo.
  bool get temaClaro => !cores.altoContraste && Theme.of(this).brightness == Brightness.light;

  bool get temaEscuro => !cores.altoContraste && Theme.of(this).brightness == Brightness.dark;

  /// Fundo e texto laranja; nos outros temas, as cores de aviso.
  (Color, Color) get laranja =>
      temaClaro ? (LmTokens.statusOrangeSoft, LmTokens.statusOrangeText) : (cores.avisoSuave, cores.textoAviso);
}

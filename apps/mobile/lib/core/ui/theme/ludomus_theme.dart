import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sessao/faixa.dart';
import '../tokens/ludomus_tokens.g.dart';
import 'lm_cores.dart';

/// Tema de cor escolhido na Acessibilidade.
enum LmTema { claro, escuro }

/// Tipo de letra escolhido na Acessibilidade.
enum LmFonte {
  padrao(LmTokens.fontFamilyPadrao),
  leituraFacil(LmTokens.fontFamilyLeituraFacil),
  dislexia(LmTokens.fontFamilyDislexia);

  const LmFonte(this.familia);
  final String familia;

  /// A Atkinson só tem Regular e Bold: com 600, o texto comum viraria negrito igual aos títulos.
  FontWeight get pesoDoTexto => this == leituraFacil ? FontWeight.w400 : LmTokens.weightRegular;
}

/// Os 4 tamanhos de letra da Acessibilidade. Somam com a escala do sistema.
enum LmTamanhoLetra {
  padrao(LmTokens.fontScalePadrao),
  grande(LmTokens.fontScaleGrande),
  maior(LmTokens.fontScaleMaior),
  maximo(LmTokens.fontScaleMaximo);

  const LmTamanhoLetra(this.fator);
  final double fator;
}

/// Preferências visuais do jogador, vindas do painel (US-W08).
@immutable
class LmPreferenciasVisuais {
  const LmPreferenciasVisuais({
    this.tema = LmTema.claro,
    this.altoContraste = false,
    this.fonte = LmFonte.padrao,
    this.tamanho = LmTamanhoLetra.padrao,
  });

  final LmTema tema;
  final bool altoContraste;
  final LmFonte fonte;
  final LmTamanhoLetra tamanho;
}

/// Tema do app. As duas faixas usam os mesmos componentes; muda só a cor.
abstract final class LudomusTheme {
  static ThemeData para(Faixa faixa, {LmPreferenciasVisuais prefs = const LmPreferenciasVisuais()}) {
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
    return _montar(cores, escuro ? Brightness.dark : Brightness.light, prefs);
  }

  static ThemeData _montar(LmCores c, Brightness brilho, LmPreferenciasVisuais prefs) {
    final familia = prefs.fonte.familia;
    final dislexia = prefs.fonte == LmFonte.dislexia;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brilho,
      fontFamily: familia,
    );

    // Para dislexia: mais espaço entre letras e entre palavras, proporcional ao tamanho.
    TextStyle? espacar(TextStyle? s) {
      if (s == null || !dislexia) return s;
      final tam = s.fontSize ?? LmTokens.fontSizeBase;
      return s.copyWith(
        letterSpacing: tam * LmTokens.dislexiaLetterSpacingEm,
        wordSpacing: tam * LmTokens.dislexiaWordSpacingEm,
      );
    }

    final f = prefs.tamanho.fator;
    final t0 = base.textTheme.apply(bodyColor: c.texto, displayColor: c.texto);
    final t = t0.copyWith(
      headlineSmall: espacar(t0.headlineSmall?.copyWith(fontSize: LmTokens.fontSize5xl * f, fontWeight: LmTokens.weightExtrabold)),
      titleLarge: espacar(t0.titleLarge?.copyWith(fontSize: LmTokens.fontSize3xl * f, fontWeight: LmTokens.weightExtrabold)),
      titleMedium: espacar(t0.titleMedium?.copyWith(fontSize: LmTokens.fontSize2xl * f, fontWeight: LmTokens.weightExtrabold)),
      titleSmall: espacar(t0.titleSmall?.copyWith(fontSize: LmTokens.fontSizeLg * f, fontWeight: LmTokens.weightExtrabold)),
      bodyLarge: espacar(t0.bodyLarge?.copyWith(fontSize: LmTokens.fontSizeLg * f, fontWeight: prefs.fonte.pesoDoTexto)),
      bodyMedium: espacar(t0.bodyMedium?.copyWith(fontSize: LmTokens.fontSizeBase * f, fontWeight: prefs.fonte.pesoDoTexto)),
      bodySmall: espacar(t0.bodySmall?.copyWith(
        fontSize: LmTokens.fontSizeSm * f,
        fontWeight: prefs.fonte.pesoDoTexto,
        color: c.textoSuave,
      )),
      labelLarge: espacar(t0.labelLarge?.copyWith(fontSize: LmTokens.fontSizeLg * f, fontWeight: LmTokens.weightExtrabold)),
      labelMedium: espacar(t0.labelMedium?.copyWith(fontSize: LmTokens.fontSizeSm * f, fontWeight: LmTokens.weightExtrabold)),
    );
    final botaoTexto = espacar(TextStyle(
      fontFamily: familia,
      fontSize: LmTokens.fontSizeLg * f,
      fontWeight: LmTokens.weightExtrabold,
    ));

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
        style: FilledButton.styleFrom(
          backgroundColor: c.acao,
          foregroundColor: c.sobreAcao,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: botaoTexto,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.texto,
          backgroundColor: c.superficie,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          side: BorderSide(color: c.borda, width: c.larguraBorda + 0.5),
          textStyle: botaoTexto,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.superficie,
        indicatorColor: c.primariaSuave,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => TextStyle(
            fontFamily: familia,
            // Os 4 nomes dividem a largura da tela: acima disso, "Conquistas" não cabe (a Lexend é mais larga).
            fontSize: LmTokens.fontSizeSm * math.min(f, dislexia ? LmTokens.fontScaleGrande : LmTokens.fontScaleMaior),
            fontWeight: LmTokens.weightExtrabold,
            decoration: c.altoContraste && estados.contains(WidgetState.selected) ? TextDecoration.underline : null,
            decorationThickness: 2,
            color: estados.contains(WidgetState.selected) ? c.primariaEscura : c.textoSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(
            color: estados.contains(WidgetState.selected) ? c.primariaEscura : c.textoSuave,
          ),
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

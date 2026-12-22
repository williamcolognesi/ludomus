import 'package:flutter/material.dart';

import '../../sessao/faixa.dart';
import '../tokens/ludomus_tokens.g.dart';
import 'lm_cores.dart';

/// Tema do app. As duas faixas usam os mesmos componentes; muda só a cor.
abstract final class LudomusTheme {
  static ThemeData para(Faixa faixa) => _montar(faixa == Faixa.kid ? LmCores.kid : LmCores.teen);

  static ThemeData _montar(LmCores c) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: LmTokens.fontFamily,
    );
    final t = base.textTheme.apply(bodyColor: c.texto, displayColor: c.texto);
    const botaoTexto = TextStyle(
      fontFamily: LmTokens.fontFamily,
      fontSize: LmTokens.fontSizeLg,
      fontWeight: LmTokens.weightExtrabold,
    );

    return base.copyWith(
      scaffoldBackgroundColor: c.fundo,
      colorScheme: ColorScheme.light(
        primary: c.primaria,
        onPrimary: c.sobrePrimaria,
        secondary: c.destaque,
        surface: c.superficie,
        onSurface: c.texto,
        outline: c.borda,
        error: c.perigo,
      ),
      dividerColor: c.borda,
      textTheme: t.copyWith(
        headlineSmall: t.headlineSmall?.copyWith(fontSize: LmTokens.fontSize5xl, fontWeight: LmTokens.weightExtrabold),
        titleLarge: t.titleLarge?.copyWith(fontSize: LmTokens.fontSize3xl, fontWeight: LmTokens.weightExtrabold),
        titleMedium: t.titleMedium?.copyWith(fontSize: LmTokens.fontSize2xl, fontWeight: LmTokens.weightExtrabold),
        titleSmall: t.titleSmall?.copyWith(fontSize: LmTokens.fontSizeLg, fontWeight: LmTokens.weightExtrabold),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: LmTokens.fontSizeLg, fontWeight: LmTokens.weightRegular),
        bodyMedium: t.bodyMedium?.copyWith(fontSize: LmTokens.fontSizeBase, fontWeight: LmTokens.weightRegular),
        bodySmall: t.bodySmall?.copyWith(
          fontSize: LmTokens.fontSizeSm,
          fontWeight: LmTokens.weightRegular,
          color: c.textoSuave,
        ),
        labelLarge: t.labelLarge?.copyWith(fontSize: LmTokens.fontSizeLg, fontWeight: LmTokens.weightExtrabold),
        labelMedium: t.labelMedium?.copyWith(fontSize: LmTokens.fontSizeSm, fontWeight: LmTokens.weightExtrabold),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primaria,
          foregroundColor: c.sobrePrimaria,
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
          side: BorderSide(color: c.borda, width: 1.5),
          textStyle: botaoTexto,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.superficie,
        indicatorColor: c.primariaSuave,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => TextStyle(
            fontFamily: LmTokens.fontFamily,
            fontSize: LmTokens.fontSizeSm,
            fontWeight: LmTokens.weightExtrabold,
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

import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';

/// "A foto não foi enviada": nada se perdeu (US-J04). Verdadeiro para tentar de novo agora.
Future<bool> mostrarEnvioFalhou(BuildContext context, Missao missao) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _EnvioFalhou(missao: missao),
    ) ??
    false;

class _EnvioFalhou extends StatelessWidget {
  const _EnvioFalhou({required this.missao});

  final Missao missao;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final foto = missao.prova == Prova.foto;
    return Dialog(
      backgroundColor: c.superficie,
      insetPadding: const EdgeInsets.all(LmTokens.spacePx22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LmTokens.radiusHero)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LmTokens.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primariaSuave,
                      borderRadius: BorderRadius.circular(LmTokens.radiusPanel),
                      border: c.bordaDeContraste,
                    ),
                    child: LmIcone(foto ? LmIcones.camera : LmIcones.microfone, tamanho: 44, cor: c.primariaEscura),
                  ),
                  Positioned(
                    right: -LmTokens.space3,
                    bottom: -LmTokens.space3,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.perigoSuave,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.superficie, width: LmTokens.space1),
                        ),
                        child: Text(
                          '!',
                          textScaler: TextScaler.noScaling,
                          style: t.titleMedium?.copyWith(color: c.textoPerigo, height: 1),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LmTokens.space7),
            Semantics(
              header: true,
              child: Text(
                foto ? 'A foto não foi enviada' : 'O áudio não foi enviado',
                textAlign: TextAlign.center,
                style: t.titleLarge,
              ),
            ),
            const SizedBox(height: LmTokens.space2),
            Text(
              missao.titulo,
              textAlign: TextAlign.center,
              style: t.titleSmall?.copyWith(color: c.textoSuave),
            ),
            const SizedBox(height: LmTokens.space6),
            Text(
              '${foto ? 'Sua foto continua guardada' : 'Seu áudio continua guardado'} aqui no celular. Nada foi perdido.',
              textAlign: TextAlign.center,
              style: t.labelLarge,
            ),
            const SizedBox(height: LmTokens.spacePx16),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Tentar de novo')),
            const SizedBox(height: LmTokens.space4),
            OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Tentar depois')),
          ],
        ),
      ),
    );
  }
}

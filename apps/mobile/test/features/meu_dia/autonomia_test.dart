import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/textos_meu_dia.dart';

Missao _missao({required int moedas, int? xp = 10, Prova prova = Prova.nenhuma}) => Missao(
  id: 'm',
  titulo: 'Tomar banho',
  icone: IconeMissao.planta,
  periodo: Periodo.manha,
  etapas: 0,
  moedas: moedas,
  xp: xp,
  prova: prova,
);

void main() {
  const kid = TextosMeuDia(Faixa.kid);
  const teen = TextosMeuDia(Faixa.teen);

  test('missão de autonomia mostra o XP e nunca "0 moedas"', () {
    expect(kid.detalhesComRecompensa(_missao(moedas: 0)), '10 XP');
    expect(kid.detalhesComRecompensa(_missao(moedas: 0, prova: Prova.foto)), 'Com foto · 10 XP');
    expect(teen.detalhesComRecompensa(_missao(moedas: 0)), '10 XP');
  });

  test('missão com moedas continua igual', () {
    expect(kid.detalhesComRecompensa(_missao(moedas: 10)), '10 moedas');
    expect(teen.detalhesComRecompensa(_missao(moedas: 1)), '10 XP · 1 moeda');
  });

  test('sem moedas e sem XP não quebra', () {
    expect(kid.detalhesComRecompensa(_missao(moedas: 0, xp: null)), '');
  });
}

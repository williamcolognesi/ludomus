import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../erros/falha.dart';
import 'aparelho.dart';
import 'cofre.dart';
import 'faixa.dart';
import 'passe.dart';
import 'preferencias.dart';
import 'sessao_remota.dart';

/// Jogador que está usando o app agora.
class JogadorAtivo {
  const JogadorAtivo({
    required this.id,
    required this.nome,
    required this.faixa,
    this.preferencias = const Preferencias(),
  });

  final String id;
  final String nome;
  final Faixa faixa;
  final Preferencias preferencias;

  JogadorAtivo comPreferencias(Preferencias novas) =>
      JogadorAtivo(id: id, nome: nome, faixa: faixa, preferencias: novas);
}

/// Sessão do jogador neste celular (US-B07, US-E02).
///
/// O passe vale 1 hora. Com o app aberto, é renovado antes de vencer; ao sair da
/// tela, é renovado uma última vez. Assim, o app só pede a senha de novo depois
/// de 1 hora fechado.
///
/// No celular da família, o jogador também sai sozinho depois de 5 minutos sem toque,
/// com o app aberto ou fechado. O que ele já fez fica guardado fora da sessão.
class SessaoJogadorNotifier extends Notifier<JogadorAtivo?> {
  static const _chave = 'sessao_jogador';
  static const _folga = Duration(minutes: 10);
  static const _tentarDeNovo = Duration(minutes: 1);

  /// Quanto tempo o jogador pode ficar parado no celular da família.
  static const limiteParado = Duration(minutes: 5);

  Passe? _passe;
  Timer? _relogio;

  bool _celularDaFamilia = true;
  DateTime _ultimoToque = clock.now();
  Timer? _vigia;

  Cofre get _cofre => ref.read(cofreProvider);

  /// Passe para o cliente do Supabase do jogador.
  Passe? get passe => _passe;

  @override
  JogadorAtivo? build() {
    ref.onDispose(() {
      _relogio?.cancel();
      _vigia?.cancel();
    });
    return null;
  }

  /// Chamado uma vez, quando o app abre, depois de restaurar o aparelho.
  Future<void> restaurar() async {
    final texto = await _cofre.ler(_chave);
    if (texto == null) return;
    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      final passe = Passe.deJson(j['passe'] as Map<String, dynamic>);
      if (ref.read(aparelhoProvider) == null || passe.venceu(clock.now())) return await _apagar();
      _passe = passe;
      _celularDaFamilia = j['celular_da_familia'] as bool? ?? true;
      _ultimoToque = DateTime.fromMillisecondsSinceEpoch(j['ultimo_toque'] as int? ?? 0);
      // Sem esperar o servidor: o app precisa abrir.
      if (_parado) return unawaited(sair());
      state = JogadorAtivo(
        id: j['id'] as String,
        nome: j['nome'] as String,
        faixa: Faixa.values.byName(j['faixa'] as String),
        preferencias: Preferencias.deJson(j['preferencias']),
      );
      _agendar();
      _vigiar();
      // Sem esperar: o app abre com as últimas preferências e ajusta se o painel mudou.
      unawaited(_atualizarPreferencias());
    } catch (_) {
      await _apagar();
    }
  }

  Future<void> entrar(JogadorAtivo jogador, Passe passe, {bool celularDaFamilia = true}) async {
    _passe = passe;
    _celularDaFamilia = celularDaFamilia;
    _ultimoToque = clock.now();
    await _guardar(jogador, passe);
    state = jogador;
    _agendar();
    _vigiar();
    // A lista de "Quem vai jogar?" pode estar aberta há tempo.
    unawaited(_atualizarPreferencias());
  }

  /// O jogador usou o app: os 5 minutos do celular da família contam daqui.
  void tocou() => _ultimoToque = clock.now();

  /// `abs`: se o relógio do celular mudou para trás, pede a senha em vez de nunca sair.
  bool get _parado => _celularDaFamilia && clock.now().difference(_ultimoToque).abs() >= limiteParado;

  /// Confere quando os 5 minutos do último toque passam, sem criar um relógio a cada toque.
  void _vigiar() {
    _vigia?.cancel();
    if (state == null || !_celularDaFamilia) return;
    _vigia = Timer(limiteParado - clock.now().difference(_ultimoToque), () {
      if (_parado) {
        unawaited(sair());
      } else {
        _vigiar();
      }
    });
  }

  /// Sai na hora neste celular e avisa o servidor; sem internet, a sessão vence sozinha.
  Future<void> sair() async {
    final passe = _passe;
    await _apagar();
    if (passe == null) return;
    try {
      await ref.read(sessaoRemotaProvider).encerrar(passe);
    } catch (_) {}
  }

  /// O app saiu da tela: a 1 hora passa a contar daqui.
  Future<void> pausar() async {
    _relogio?.cancel();
    final jogador = state;
    final passe = _passe;
    if (jogador == null || passe == null) return;
    // Guarda o último toque mesmo sem internet: o sistema pode fechar o app.
    await _guardar(jogador, passe);
    await _renovar();
  }

  /// O app voltou para a tela.
  Future<void> voltar() async {
    final passe = _passe;
    if (passe == null) return;
    if (_parado) return sair();
    if (passe.venceu(clock.now())) return _apagar();
    _vigiar();
    await _renovar();
    _agendar();
    await _atualizarPreferencias();
  }

  /// O Guardião pode ter mudado as preferências no painel (US-B14).
  /// Sem internet, ficam as últimas.
  Future<void> _atualizarPreferencias() async {
    final passe = _passe;
    if (passe == null) return;
    try {
      final novas = await ref.read(sessaoRemotaProvider).preferencias(passe);
      final jogador = ref.mounted && _passe?.sessaoId == passe.sessaoId ? state : null;
      if (novas == null || jogador == null || novas == jogador.preferencias) return;
      final atualizado = jogador.comPreferencias(novas);
      state = atualizado;
      await _guardar(atualizado, _passe!);
    } catch (_) {}
  }

  void _agendar([Duration? espera]) {
    _relogio?.cancel();
    final passe = _passe;
    if (passe == null) return;
    final falta = espera ?? passe.expiraEm.difference(clock.now()) - _folga;
    _relogio = Timer(falta.isNegative ? Duration.zero : falta, () async {
      final renovou = await _renovar();
      if (ref.mounted) _agendar(renovou ? null : _tentarDeNovo);
    });
  }

  /// Sem internet, o jogador continua: só o servidor encerra a sessão com o app aberto.
  Future<bool> _renovar() async {
    final passe = _passe;
    final aparelho = ref.read(aparelhoProvider);
    if (passe == null || aparelho == null || state == null) return false;
    try {
      final novo = await ref.read(sessaoRemotaProvider).renovar(tokenDoAparelho: aparelho.token, passe: passe);
      // Enquanto esperava, o jogador pode ter saído ou outro ter entrado.
      if (!ref.mounted || _passe?.sessaoId != passe.sessaoId) return false;
      _passe = novo;
      await _guardar(state!, novo);
      return true;
    } on Falha catch (f) {
      if (!ref.mounted || _passe?.sessaoId != passe.sessaoId) return false;
      if (f.aparelhoInvalido) await ref.read(aparelhoProvider.notifier).esquecer();
      if (f.aparelhoInvalido || f.sessaoEncerrada) await _apagar();
      return false;
    }
  }

  Future<void> _guardar(JogadorAtivo j, Passe passe) => _cofre.gravar(
    _chave,
    jsonEncode({
      'id': j.id,
      'nome': j.nome,
      'faixa': j.faixa.name,
      'preferencias': j.preferencias.paraJson(),
      'passe': passe.paraJson(),
      'celular_da_familia': _celularDaFamilia,
      'ultimo_toque': _ultimoToque.millisecondsSinceEpoch,
    }),
  );

  Future<void> _apagar() async {
    _relogio?.cancel();
    _vigia?.cancel();
    _passe = null;
    state = null;
    await _cofre.apagar(_chave);
  }
}

final sessaoJogadorProvider = NotifierProvider<SessaoJogadorNotifier, JogadorAtivo?>(SessaoJogadorNotifier.new);

/// Faixa do jogador ativo. Sem jogador, o app usa o tema de até 10 anos.
final faixaAtivaProvider = Provider<Faixa>((ref) => ref.watch(sessaoJogadorProvider)?.faixa ?? Faixa.kid);

/// Preferências do jogador ativo. Sem jogador, o padrão.
final preferenciasAtivasProvider = Provider<Preferencias>(
  (ref) => ref.watch(sessaoJogadorProvider)?.preferencias ?? const Preferencias(),
);

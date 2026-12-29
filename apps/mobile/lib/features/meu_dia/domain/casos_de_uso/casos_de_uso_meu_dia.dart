import 'dart:async';
import 'dart:typed_data';

import '../../../../core/erros/falha.dart';
import '../entidades/chefe_visto.dart';
import '../entidades/dia.dart';
import '../entidades/missao.dart';
import '../repositorios/memoria_do_chefe.dart';
import '../repositorios/meu_dia_repository.dart';

class CarregarDia {
  const CarregarDia(this._repo, this._memoria);
  final MeuDiaRepository _repo;
  final MemoriaDoChefe _memoria;

  Future<Dia> call(String jogadorId) async {
    final dia = await _repo.carregarDia(jogadorId);
    final chefe = dia.chefe;
    if (chefe == null) return dia;
    // Os avisos do chefe são um extra: nunca impedem o dia de abrir.
    unawaited(_repo.marcarChefeVisto(chefe.id).catchError((_) {}));
    try {
      final novas = (await _memoria.ler(jogadorId))?.missoesNovas(chefe) ?? 0;
      await _memoria.gravar(jogadorId, ChefeVisto.de(chefe));
      return novas > 0 ? dia.copyWith(chefe: chefe.comMissoesNovas(novas)) : dia;
    } catch (_) {
      return dia;
    }
  }
}

class ConcluirMissao {
  const ConcluirMissao(this._repo);
  final MeuDiaRepository _repo;

  /// O tamanho da frase na tela do jogador.
  static const limiteDaFrase = 140;

  Future<Dia> call({required String jogadorId, required Missao missao, String? frase, Uint8List? arquivo}) async {
    if (missao.faltaEscolher) {
      throw const Falha('escolha_obrigatoria', 'Escolha primeiro qual das 3 você quer fazer.');
    }
    final texto = frase?.trim() ?? '';
    if (missao.prova == Prova.frase && texto.isEmpty) {
      throw const Falha('frase_obrigatoria', 'Escreva uma frase contando o que você fez.');
    }
    final comArquivo = missao.prova == Prova.foto || missao.prova == Prova.audio;
    if (comArquivo && (arquivo == null || arquivo.isEmpty)) {
      throw Falha(
        'prova_obrigatoria',
        missao.prova == Prova.foto ? 'Tire a foto primeiro.' : 'Grave o áudio primeiro.',
      );
    }
    return _repo.concluirMissao(
      jogadorId: jogadorId,
      missaoId: missao.id,
      prova: missao.prova,
      frase: missao.prova == Prova.frase ? texto : null,
      arquivo: comArquivo ? arquivo : null,
    );
  }
}

class EscolherOpcao {
  const EscolherOpcao(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call({required String jogadorId, required Missao missao, required int opcao}) async {
    if (opcao < 1 || opcao > missao.opcoes.length) {
      throw const Falha('escolha_invalida', 'Escolha uma das 3 opções.');
    }
    return _repo.escolherOpcao(jogadorId: jogadorId, missaoId: missao.id, opcao: opcao);
  }
}

class MudarOrdem {
  const MudarOrdem(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call({required String jogadorId, required Periodo periodo, required List<String> missoes}) async {
    if (missoes.length < 2 || missoes.toSet().length != missoes.length) {
      throw const Falha('ordem_invalida', 'Para mudar a ordem, precisa de 2 missões ou mais.');
    }
    return _repo.mudarOrdem(jogadorId: jogadorId, periodo: periodo, missoes: missoes);
  }
}

class PedirAjuda {
  const PedirAjuda(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call({required String jogadorId, required String missaoId, required int etapa}) =>
      _repo.pedirAjuda(jogadorId: jogadorId, missaoId: missaoId, etapa: etapa);
}

class RetomarMissao {
  const RetomarMissao(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call({required String jogadorId}) => _repo.retomarMissao(jogadorId: jogadorId);
}

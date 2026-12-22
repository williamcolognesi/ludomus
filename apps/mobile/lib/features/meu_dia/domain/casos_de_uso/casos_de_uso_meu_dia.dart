import '../entidades/dia.dart';
import '../repositorios/meu_dia_repository.dart';

class CarregarDia {
  const CarregarDia(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call(String jogadorId) => _repo.carregarDia(jogadorId);
}

class ConcluirMissao {
  const ConcluirMissao(this._repo);
  final MeuDiaRepository _repo;

  Future<Dia> call({required String jogadorId, required String missaoId}) =>
      _repo.concluirMissao(jogadorId: jogadorId, missaoId: missaoId);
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

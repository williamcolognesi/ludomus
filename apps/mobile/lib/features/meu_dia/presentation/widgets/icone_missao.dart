import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';

LmIcones iconeDaMissao(IconeMissao i) => switch (i) {
  IconeMissao.cama => LmIcones.cama,
  IconeMissao.dentes => LmIcones.dentes,
  IconeMissao.livro => LmIcones.livro,
  IconeMissao.brinquedos => LmIcones.brinquedos,
  IconeMissao.planta => LmIcones.planta,
  IconeMissao.mochila => LmIcones.mochila,
  IconeMissao.conta => LmIcones.conta,
  IconeMissao.corrida => LmIcones.corrida,
  IconeMissao.bicicleta => LmIcones.bicicleta,
  IconeMissao.treino => LmIcones.treino,
  IconeMissao.quebraCabeca => LmIcones.quebraCabeca,
  IconeMissao.banho => LmIcones.banho,
  IconeMissao.roupa => LmIcones.roupa,
  IconeMissao.escolha => LmIcones.escolha,
  IconeMissao.generico => LmIcones.feito,
};

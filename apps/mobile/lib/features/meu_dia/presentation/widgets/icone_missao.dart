import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';

LmIcones iconeDaMissao(IconeMissao i) => switch (i) {
  IconeMissao.cama => LmIcones.cama,
  IconeMissao.dentes => LmIcones.dentes,
  IconeMissao.livro => LmIcones.livro,
  IconeMissao.brinquedos => LmIcones.brinquedos,
  IconeMissao.planta => LmIcones.planta,
  IconeMissao.mochila => LmIcones.mochila,
  IconeMissao.generico => LmIcones.feito,
};

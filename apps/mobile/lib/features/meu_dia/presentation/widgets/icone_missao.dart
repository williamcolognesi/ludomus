import 'package:flutter/material.dart';

import '../../domain/entidades/missao.dart';

IconData iconeDaMissao(IconeMissao i) => switch (i) {
      IconeMissao.cama => Icons.bed_outlined,
      IconeMissao.dentes => Icons.clean_hands_outlined,
      IconeMissao.livro => Icons.menu_book_outlined,
      IconeMissao.brinquedos => Icons.toys_outlined,
      IconeMissao.planta => Icons.local_florist_outlined,
      IconeMissao.mochila => Icons.backpack_outlined,
      IconeMissao.generico => Icons.check_circle_outline,
    };

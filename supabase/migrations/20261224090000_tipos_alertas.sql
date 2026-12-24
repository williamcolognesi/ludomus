-- US-B08 · Tipo novo do sino do jogador. Em migration própria: o Postgres só deixa usar o valor depois do commit.
alter type public.tipo_novidade add value if not exists 'ajuda_respondida';

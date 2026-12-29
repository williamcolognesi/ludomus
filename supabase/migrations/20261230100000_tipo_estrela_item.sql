-- US-J06 · Estrelas trocadas por um item do herói. Em arquivo próprio: o valor novo do enum só vale depois do commit.
alter type public.tipo_lancamento_estrela add value if not exists 'item';

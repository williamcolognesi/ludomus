-- US-J08, US-D03 · Novidades de medalha e de elogio. Em arquivo próprio: o valor novo do enum só vale depois do commit.
alter type public.tipo_novidade add value if not exists 'medalha';
alter type public.tipo_novidade add value if not exists 'elogio';

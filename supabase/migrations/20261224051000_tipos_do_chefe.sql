-- US-B04 · Tipos do chefe da semana. Ficam numa migration só deles: o Postgres não deixa usar um valor novo de
-- enum na mesma transação que o criou.
alter type public.tipo_lancamento_estrela add value if not exists 'chefe';
alter type public.tipo_novidade add value if not exists 'chefe_vencido';
alter type public.tipo_novidade add value if not exists 'chefe_novo';

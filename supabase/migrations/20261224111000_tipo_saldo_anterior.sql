-- US-B12 · Lançamento que guarda a soma das moedas com mais de 12 meses. Sozinho: valor novo de enum só vale depois do commit.
alter type public.tipo_lancamento add value 'saldo_anterior';

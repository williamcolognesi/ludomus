-- US-B05 · Valores novos de enum. Ficam sozinhos aqui porque o Postgres só deixa usar um valor novo depois do
-- commit da migration que o criou.

alter type public.tipo_lancamento add value 'troca';
-- As moedas de um pedido recusado ou cancelado voltam. Não é estorno de missão: aprovação continua definitiva.
alter type public.tipo_lancamento add value 'troca_devolvida';

alter type public.tipo_novidade add value 'pedido_entregue';
alter type public.tipo_novidade add value 'pedido_recusado';
alter type public.tipo_novidade add value 'ideia_aprovada';
alter type public.tipo_novidade add value 'ideia_para_depois';
alter type public.tipo_novidade add value 'combinado_novo';
alter type public.tipo_novidade add value 'combinado_mudou';
alter type public.tipo_novidade add value 'combinado_pausado';
alter type public.tipo_novidade add value 'combinado_retomado';
alter type public.tipo_novidade add value 'combinado_conversado';

-- US-B03 · Leitura única do Meu dia.
-- Depende do seed (Guilda Souza, Ana a0..01 é a mãe, Carlos a0..02 é o pai, Lia c0..01, Theo c0..02).
begin;
select plan(30);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia', 'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
delete from public.chefes_semana; delete from public.missoes; delete from public.novidades;
delete from public.lancamentos_estrelas;

create function pg_temp.id(n int) returns uuid language sql immutable as $$
  select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mis(n int) returns uuid language sql immutable as $$
  select ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- Missão n da Lia. p_dias: há quantos dias é cada ocorrência (a 1ª usa o id n; as outras, n * 100 + posição).
create function pg_temp.oc(n int, p_dias int[] default '{0}', p_uma boolean default false, p_so boolean default false,
                           p_conf public.confirmacao_missao default 'guardiao', p_per public.periodo_dia default 'manha',
                           p_hora time default null) returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, horario, repeticao, data_unica, so_neste_dia, confirmacao, etapas, minutos)
  values (pg_temp.mis(n), 'b0000000-0000-4000-8000-000000000001', 'M' || n, 'bed', p_per, p_hora,
          case when p_uma then 'uma_vez' else 'todo_dia' end::public.repeticao_missao,
          case when p_uma then public.hoje_sp() - p_dias[1] end, p_so, p_conf, '{"Um","Dois"}', 5);
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  values (pg_temp.mis(n), 'c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001');
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, horario,
                                  confirmacao, xp, moedas, uma_vez, so_neste_dia)
  select pg_temp.id(case when i = 1 then n else n * 100 + i::int end), 'b0000000-0000-4000-8000-000000000001', pg_temp.mis(n),
         'c0000000-0000-4000-8000-000000000001', public.hoje_sp() - d, 'M' || n, 'bed', 'cuidado', p_per, p_hora,
         p_conf, 15, 10, p_uma, p_so
    from unnest(p_dias) with ordinality t(d, i);
$$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'    then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia'    then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}'
    when 'theo'   then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}'
    else '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-0000000000ff"}' end, true) $$;
create function pg_temp.titulos() returns text language sql as $$
  select string_agg(m ->> 'titulo', ' ' order by i) from jsonb_array_elements(public.meu_dia() -> 'missoes') with ordinality t(m, i) $$;
create function pg_temp.m(p_titulo text) returns jsonb language sql as $$
  select m from jsonb_array_elements(public.meu_dia() -> 'missoes') m where m ->> 'titulo' = p_titulo $$;

-- ---------------------------------------------------------------------------
-- Quais missões
-- ---------------------------------------------------------------------------
do $$ begin
  perform pg_temp.oc(1, '{0}', p_per => 'noite');
  perform pg_temp.oc(2, '{0}', p_per => 'manha', p_hora => '08:00', p_conf => 'na_hora');
  perform pg_temp.oc(3, '{0}', p_per => 'manha', p_hora => '07:00');
  perform pg_temp.oc(4, '{1}');                               -- repete e passou: não feita
  perform pg_temp.oc(5, '{2}', p_uma => true, p_per => 'tarde');        -- ficou de antes
  perform pg_temp.oc(6, '{1}', p_uma => true, p_so => true);  -- só ontem
  perform pg_temp.oc(7, '{0}', p_uma => true, p_so => true, p_per => 'tarde');   -- só hoje
  perform pg_temp.oc(8, '{-1}');                              -- amanhã
  perform public.definir_chefes(public.inicio_semana(public.hoje_sp()));
end $$;
set local role authenticated;
select pg_temp.entra('lia');
select is(pg_temp.titulos(), 'M3 M2 M5 M7 M1', 'hoje e as que ficaram de antes, por período e horário');
select is(public.meu_dia() -> 'jogador',
  '{"id": "c0000000-0000-4000-8000-000000000001", "nome": "Lia", "versao": "kid"}'::jsonb, 'quem é');
select is(public.meu_dia() ->> 'data', public.hoje_sp()::text, 'o dia de Brasília');
select is(public.meu_dia() -> 'estrela', '{"feitas": 0, "meta": 3, "ganhou": false}'::jsonb, 'estrela pronta: 4 de hoje, meta 3');
select is(pg_temp.m('M5') -> 'ficou_de_antes', 'true'::jsonb, 'quando puder');
select is(pg_temp.m('M7') -> 'so_neste_dia', 'true'::jsonb, 'só hoje');
select is(pg_temp.m('M3') -> 'etapas', '["Um", "Dois"]'::jsonb, 'com as etapas');
select is(public.meu_dia() -> 'nivel', '{"numero": 1, "titulo": "Aprendiz", "xp": 0, "xp_do_proximo": 100}'::jsonb, 'com o nível');
select is(public.meu_dia() #>> '{chefe,codigo}', 'cogumelo', 'com o chefe');
select is(public.meu_dia() #>> '{chefe,habilidade}', 'Cuidado', 'habilidade com o nome da faixa');
select is(pg_temp.m('M3') -> 'conta_para_chefe', 'true'::jsonb, 'conta para o chefe');

-- ---------------------------------------------------------------------------
-- Depois de fazer
-- ---------------------------------------------------------------------------
select public.concluir_missao(pg_temp.id(2));
select public.concluir_missao(pg_temp.id(3));
select public.concluir_missao(pg_temp.id(5));
select is(pg_temp.titulos(), 'M3 M2 M5 M7 M1', 'as feitas hoje continuam na tela, até a que ficou de antes');
select is(pg_temp.m('M2') ->> 'status', 'concluida', 'só marcar: feita');
select is(pg_temp.m('M3') ->> 'status', 'aguardando', 'com confirmação: enviada');
select is(public.meu_dia() -> 'estrela', '{"feitas": 3, "meta": 3, "ganhou": true}'::jsonb, 'ganhou a estrela');
select is((public.meu_dia() ->> 'estrelas')::int, 1, 'saldo de estrelas');
select is((public.meu_dia() ->> 'moedas')::int, public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 'saldo de moedas');

-- ---------------------------------------------------------------------------
-- Para revisar
-- ---------------------------------------------------------------------------
select pg_temp.entra('ana');
select public.devolver_missao(pg_temp.id(3), 'Faltou esticar o lençol');
select pg_temp.entra('lia');
select is(pg_temp.m('M3') -> 'recado', '{"de": "Mãe Ana", "texto": "Faltou esticar o lençol"}'::jsonb, 'recado e quem mandou');
select is(pg_temp.m('M3') -> 'dica', 'null'::jsonb, 'com o recado à mostra, sem dica repetida');
select is((public.meu_dia() ->> 'novidades')::int, 1, 'novidade não vista no sino');
select public.marcar_novidades_vistas(array(select id from public.minhas_novidades()));
select is((public.meu_dia() ->> 'novidades')::int, 0, 'vista, sai do contador');
select public.concluir_missao(pg_temp.id(3));
select is(pg_temp.m('M3') -> 'recado', 'null'::jsonb, 'refeita: o recado some');

-- ---------------------------------------------------------------------------
-- Dica do Guardião
-- ---------------------------------------------------------------------------
reset role;
do $$ begin perform pg_temp.oc(9, '{0,1,2}', p_per => 'noite'); end $$;
update public.missoes_dia set status = 'devolvida', feita_em = now() - interval '2 days', devolvido_em = now() - interval '30 hours',
  devolvido_por = 'a0000000-0000-4000-8000-000000000002',
  recado_devolucao = 'Estica o lençol antes' where id = pg_temp.id(903);
set local role authenticated;
select is(pg_temp.m('M9') -> 'dica', '{"de": "Pai Carlos", "texto": "Estica o lençol antes"}'::jsonb, 'a devolução de outro dia vira dica na de hoje');
select is(pg_temp.titulos(), 'M3 M2 M5 M7 M1 M9', 'a devolvida de outro dia não volta ao Meu dia');
reset role;
update public.missoes_dia set status = 'concluida', feita_em = now() - interval '1 day', aprovado_em = now() - interval '1 day'
 where id = pg_temp.id(902);
set local role authenticated;
select is(pg_temp.m('M9') -> 'dica', 'null'::jsonb, 'aprovada depois: a dica some');

-- ---------------------------------------------------------------------------
-- Removida, dia livre e sem chefe
-- ---------------------------------------------------------------------------
select pg_temp.entra('ana');
select public.remover_missao(pg_temp.mis(n)) from unnest(array[1, 2, 7]) n;
select pg_temp.entra('lia');
select is(pg_temp.titulos(), 'M3 M2 M5 M9', 'removida some, mas a que a criança já fez fica');
select pg_temp.entra('theo');
select is(public.meu_dia() -> 'missoes', '[]'::jsonb, 'dia livre: lista vazia');
select is(public.meu_dia() -> 'chefe', 'null'::jsonb, 'sem chefe por enquanto');

-- ---------------------------------------------------------------------------
-- Quem lê
-- ---------------------------------------------------------------------------
select pg_temp.entra('ana');
select is(public.meu_dia(), null, 'o Guardião não tem Meu dia');
select pg_temp.entra('ninguém');
select is(public.meu_dia(), null, 'sessão que acabou: nada');

select * from finish();
rollback;

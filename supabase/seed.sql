-- US-B10 · Dados de exemplo (só local: `supabase db reset`; o `db push` não envia o seed).
-- Guilda Souza com 3 Guardiões (Ana, Carlos, Rosa), Lia (até 10) e Theo (11+).
-- UUIDs fixos para a equipe usar nos dados falsos e nos testes.
--
-- Login local dos Guardiões: <nome>@souza.example / senha: ludomus-dev
-- Jogadores não têm conta: entram num aparelho conectado com figuras (Lia: gato,sol,bola) ou PIN (Theo: 1234)
--
--   Ana     a0000000-0000-4000-8000-000000000001
--   Carlos  a0000000-0000-4000-8000-000000000002
--   Rosa    a0000000-0000-4000-8000-000000000003
--   Guilda Souza          b0000000-0000-4000-8000-000000000001
--   Lia (até 10, kid)    c0000000-0000-4000-8000-000000000001
--   Theo (11+, teen)     c0000000-0000-4000-8000-000000000002
--   Convite pendente      d0000000-0000-4000-8000-000000000001
--   Missões               e1000000-0000-4000-8000-00000000000N (1 a 3 da Lia, 4 a 6 do Theo)

-- Guardiões no Auth (o gatilho criar_perfil_guardiao cria o perfil em public.guardioes).
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
select
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
  extensions.crypt('ludomus-dev', extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  jsonb_build_object('nome', u.nome), now(), now(),
  '', '', '', ''
from (values
  ('a0000000-0000-4000-8000-000000000001'::uuid, 'ana@souza.example',    'Ana'),
  ('a0000000-0000-4000-8000-000000000002'::uuid, 'carlos@souza.example', 'Carlos'),
  ('a0000000-0000-4000-8000-000000000003'::uuid, 'rosa@souza.example',   'Rosa')
) as u (id, email, nome);

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text, 'email',
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       now(), now(), now()
from auth.users u
where u.email like '%@souza.example';

-- Guilda Souza
insert into public.guildas (id, nome, criado_por) values
  ('b0000000-0000-4000-8000-000000000001', 'Guilda Souza', 'a0000000-0000-4000-8000-000000000001');

insert into public.guardioes_guildas (guilda_id, usuario_id, papel) values
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'mae'),
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000002', 'pai'),
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000003', 'avo_fem');

-- Jogadores (estilo do herói e jeito de entrar vêm da faixa)
insert into public.jogadores (id, guilda_id, nome, faixa_idade, criado_por) values
  ('c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'Lia', '6_8',   'a0000000-0000-4000-8000-000000000001'),
  ('c0000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'Theo', '11_13', 'a0000000-0000-4000-8000-000000000001');

-- Um convite pendente, para o seletor de guilda e para o teste de RLS
insert into public.convites (id, guilda_id, email, papel, convidado_por) values
  ('d0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'tia@exemplo.example', 'tio', 'a0000000-0000-4000-8000-000000000001');

-- Figuras da Lia e PIN do Theo, para testar a entrada no app (US-B07).
-- As figuras são os nomes do conjunto de figuras do app, em ordem e separados por vírgula.
insert into public.credenciais_jogador (jogador_id, segredo_hash) values
  ('c0000000-0000-4000-8000-000000000001', extensions.crypt('estrela,sol,bola', extensions.gen_salt('bf', 8))),
  ('c0000000-0000-4000-8000-000000000002', extensions.crypt('1234', extensions.gen_salt('bf', 8)));

-- ---------------------------------------------------------------------------
-- Missões da semana (US-B03), com os valores da tela Missões do protótipo.
-- As missões "Eu escolho" ficam de fora até esse tipo existir.
-- ---------------------------------------------------------------------------
insert into public.missoes (id, guilda_id, titulo, icone, habilidade, dificuldade, moedas, confirmacao, periodo,
                            horario, repeticao, dias_semana, etapas, minutos, criado_por) values
  ('e1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Escovar os dentes', 'tooth',
   'cuidado', 'facil', 5, 'na_hora', 'manha', null, 'todo_dia', null, '{}', null,
   'a0000000-0000-4000-8000-000000000001'),
  ('e1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Arrumar a cama', 'bed',
   'organizacao', 'media', 10, 'foto', 'manha', null, 'dias_semana', '{1,2,3,4,5}',
   '{"Tirar o travesseiro","Esticar o lençol","Colocar o travesseiro de volta"}', null,
   'a0000000-0000-4000-8000-000000000001'),
  ('e1000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000001', 'Guardar os brinquedos', 'box',
   'organizacao', 'media', 10, 'guardiao', 'noite', null, 'todo_dia', null, '{}', null,
   'a0000000-0000-4000-8000-000000000001'),
  ('e1000000-0000-4000-8000-000000000004', 'b0000000-0000-4000-8000-000000000001', 'Estudar matemática 30 min', 'calc',
   'estudos', 'desafio', 20, 'foto', 'tarde', '15:00', 'dias_semana', '{1,2,3,4,5}', '{}', 30,
   'a0000000-0000-4000-8000-000000000001'),
  ('e1000000-0000-4000-8000-000000000005', 'b0000000-0000-4000-8000-000000000001', 'Organizar a mochila', 'bag',
   'organizacao', 'facil', 5, 'na_hora', 'manha', null, 'dias_semana', '{0,1,2,3,4}', '{}', null,
   'a0000000-0000-4000-8000-000000000001'),
  ('e1000000-0000-4000-8000-000000000006', 'b0000000-0000-4000-8000-000000000001', 'Ler 10 páginas', 'book',
   'estudos', 'media', 10, 'frase', 'noite', null, 'todo_dia', null, '{}', null,
   'a0000000-0000-4000-8000-000000000001');

insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
select m.id, case when right(m.id::text, 1)::int <= 3
                  then 'c0000000-0000-4000-8000-000000000001'::uuid
                  else 'c0000000-0000-4000-8000-000000000002'::uuid end,
       'b0000000-0000-4000-8000-000000000001'
from public.missoes m
where m.guilda_id = 'b0000000-0000-4000-8000-000000000001';

-- A semana inteira, desde segunda (só o seed gera dias passados).
select public.gerar_ocorrencias(m.id, public.inicio_semana(public.hoje_sp()), public._fim_janela(), true)
from public.missoes m
where m.guilda_id = 'b0000000-0000-4000-8000-000000000001';

-- O Cogumelo do Depois veio para os dois na segunda (a rotina, rodando hoje, só olharia o resto da semana).
insert into public.chefes_semana (guilda_id, jogador_id, semana, chefe, habilidade, desde, missoes, vida_total)
select j.guilda_id, j.id, s.seg, k.codigo, case j.versao when 'kid' then k.habilidade_kid else k.habilidade_teen end,
       s.seg, 3, 3
from public.jogadores j
join public.chefes k on k.codigo = 'cogumelo'
cross join (select public.inicio_semana(public.hoje_sp()) as seg) s
where j.guilda_id = 'b0000000-0000-4000-8000-000000000001';
select public._conferir_chefe(j.id, public.inicio_semana(public.hoje_sp()))
from public.jogadores j where j.guilda_id = 'b0000000-0000-4000-8000-000000000001';

-- Só local: onde o banco encontra a Edge Function que apaga as provas (precisa de `supabase functions serve`).
select vault.create_secret('http://supabase_kong_ludomus:8000', 'ludomus_url_funcoes');

-- Estados de exemplo, pelas próprias RPCs com a sessão simulada num aparelho que só existe aqui:
-- cada jogador fez os dias que já passaram e a manhã e a tarde de hoje.
do $$
declare
  o        record;
  v_sessao uuid;
  v_prova  text;
begin
  insert into public.aparelhos (id, guilda_id, nome, uso, token_hash)
  select j.id, j.guilda_id, 'Seed', 'jogadores', 'seed-' || j.id
  from public.jogadores j where j.guilda_id = 'b0000000-0000-4000-8000-000000000001';
  insert into public.sessoes_jogador (aparelho_id, guilda_id, jogador_id, expira_em)
  select j.id, j.guilda_id, j.id, now() + interval '1 hour'
  from public.jogadores j where j.guilda_id = 'b0000000-0000-4000-8000-000000000001';

  for o in
    select md.id, md.guilda_id, md.jogador_id, md.confirmacao, md.data
      from public.missoes_dia md
     where md.data < public.hoje_sp()
        or (md.data = public.hoje_sp() and md.periodo in ('manha', 'tarde'))
     order by md.data, md.periodo, md.jogador_id
  loop
    select s.id into v_sessao from public.sessoes_jogador s where s.jogador_id = o.jogador_id;
    perform set_config('request.jwt.claims',
      json_build_object('role', 'authenticated', 'sessao_id', v_sessao)::text, true);
    -- Só o registro da foto: o arquivo não existe no seed. Para ver uma de verdade, envie pelo app.
    v_prova := null;
    if o.confirmacao = 'foto' then
      v_prova := o.guilda_id || '/' || o.id || '/' || md5(o.id::text) || '.jpg';
      insert into storage.objects (bucket_id, name, metadata)
      values ('provas', v_prova, '{"size": 1, "mimetype": "image/jpeg"}');
    end if;
    perform public.concluir_missao(o.id, case when o.confirmacao = 'frase' then 'Li 10 páginas do meu livro' end,
      case when o.data < public.hoje_sp()
           then extract(epoch from now() - (o.data + time '20:00') at time zone 'America/Sao_Paulo')::int else 0 end, v_prova);
  end loop;

  delete from public.aparelhos where token_hash like 'seed-%';
end;
$$;

-- Ana devolve a mais antiga que ficou esperando e aprova a mais recente, mas sempre sobra pelo menos uma
-- na fila do Validar (com 2 esperando, só devolve; com 1, não mexe).
do $$
declare
  v_mais_antiga uuid;
  v_mais_nova   uuid;
  v_esperando   int;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}', true);

  select count(*) into v_esperando from public.missoes_dia where status = 'aguardando';

  select id into v_mais_antiga from public.missoes_dia where status = 'aguardando'
   order by data, periodo, jogador_id limit 1;
  select id into v_mais_nova from public.missoes_dia where status = 'aguardando'
   order by data desc, periodo desc, jogador_id desc limit 1;

  if v_esperando >= 2 then
    perform public.devolver_missao(v_mais_antiga, 'Faltou uma parte. Dá uma olhada e tenta de novo!');
  end if;
  if v_esperando >= 3 then
    perform public.aprovar_missao(v_mais_nova, 'Mandou bem!');
  end if;
end;
$$;

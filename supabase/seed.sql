-- US-B10 · Dados de exemplo (só local: `supabase db reset`; o `db push` não envia o seed).
-- Guilda Souza com 3 Guardiões (Ana, Carlos, Rosa), Lia (até 10) e Theo (11+).
-- UUIDs fixos para a equipe usar nos dados falsos e nos testes.
--
-- Login local dos Guardiões: <nome>@souza.example / senha: ludomus-dev
-- Login provisório dos jogadores (até a US-B07 trocar por QR e PIN): lia@ e theo@souza.example / ludomus-dev
--
--   Ana     a0000000-0000-4000-8000-000000000001
--   Carlos  a0000000-0000-4000-8000-000000000002
--   Rosa    a0000000-0000-4000-8000-000000000003
--   Guilda Souza          b0000000-0000-4000-8000-000000000001
--   Lia (até 10, kid)    c0000000-0000-4000-8000-000000000001
--   Theo (11+, teen)     c0000000-0000-4000-8000-000000000002
--   Convite pendente      d0000000-0000-4000-8000-000000000001
--   Login da Lia          a1000000-0000-4000-8000-000000000001
--   Login do Theo         a1000000-0000-4000-8000-000000000002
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

-- Jogadores no Auth (login provisório). O app_metadata marca a conta como jogador; o gatilho não cria perfil de Guardião.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
select
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
  extensions.crypt('ludomus-dev', extensions.gen_salt('bf')), now(),
  jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'),
                     'tipo', 'jogador', 'jogador_id', u.jogador_id),
  '{}'::jsonb, now(), now(),
  '', '', '', ''
from (values
  ('a1000000-0000-4000-8000-000000000001'::uuid, 'lia@souza.example',  'c0000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000002'::uuid, 'theo@souza.example', 'c0000000-0000-4000-8000-000000000002')
) as u (id, email, jogador_id);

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
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000003', 'avo');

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
  ('c0000000-0000-4000-8000-000000000001', extensions.crypt('gato,sol,bola', extensions.gen_salt('bf', 8))),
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

-- Estados de exemplo, pelas próprias RPCs com a sessão simulada:
-- cada jogador fez os dias que já passaram e a manhã e a tarde de hoje.
do $$
declare
  o record;
begin
  for o in
    select md.id, md.jogador_id, md.confirmacao
      from public.missoes_dia md
     where md.data < public.hoje_sp()
        or (md.data = public.hoje_sp() and md.periodo in ('manha', 'tarde'))
     order by md.data, md.periodo, md.jogador_id
  loop
    perform set_config('request.jwt.claims', json_build_object(
      'sub', case o.jogador_id when 'c0000000-0000-4000-8000-000000000001' then 'a1000000-0000-4000-8000-000000000001'
                               else 'a1000000-0000-4000-8000-000000000002' end,
      'role', 'authenticated',
      'app_metadata', json_build_object('tipo', 'jogador', 'jogador_id', o.jogador_id))::text, true);
    perform public.concluir_missao(o.id, case when o.confirmacao = 'frase' then 'Li 10 páginas do meu livro' end);
  end loop;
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

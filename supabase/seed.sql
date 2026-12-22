-- US-B10 · Dados de exemplo (só local: `supabase db reset`; o `db push` não envia o seed).
-- Guilda Souza com 3 Guardiões (Ana, Carlos, Rosa), Lia (até 10) e Theo (11+).
-- UUIDs fixos para a equipe usar nos dados falsos e nos testes.
--
-- Login local dos Guardiões: <nome>@souza.example / senha: ludomus-dev
--
--   Ana     a0000000-0000-4000-8000-000000000001
--   Carlos  a0000000-0000-4000-8000-000000000002
--   Rosa    a0000000-0000-4000-8000-000000000003
--   Guilda Souza          b0000000-0000-4000-8000-000000000001
--   Lia (até 10, kid)    c0000000-0000-4000-8000-000000000001
--   Theo (11+, teen)     c0000000-0000-4000-8000-000000000002
--   Convite pendente      d0000000-0000-4000-8000-000000000001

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
  ('c0000000-0000-4000-8000-000000000001', extensions.crypt('estrela,sol,bola', extensions.gen_salt('bf', 8))),
  ('c0000000-0000-4000-8000-000000000002', extensions.crypt('1234', extensions.gen_salt('bf', 8)));

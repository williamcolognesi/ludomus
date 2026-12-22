-- Permissões explícitas, iguais às do projeto remoto.
--
-- No remoto, objetos novos do schema public não ficam liberados para anon, authenticated nem service_role.
-- No banco local os padrões liberavam tudo, e os testes não pegavam um grant esquecido.
-- Aqui o local passa a ter os mesmos padrões do remoto (no remoto estas linhas não mudam nada),
-- e a service_role, usada só no servidor (Edge Functions e Cron), recebe acesso às tabelas que já existem.
-- Toda migration seguinte declara os próprios grants.

alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on functions from anon, authenticated, service_role;

alter default privileges for role postgres in schema public
  grant references, trigger, truncate, maintain on tables to anon, authenticated, service_role;

grant select, insert, update, delete on
  public.guardioes,
  public.guildas,
  public.guardioes_guildas,
  public.convites,
  public.jogadores,
  public.codigos_conexao,
  public.aparelhos,
  public.credenciais_jogador,
  public.pins_guardiao,
  public.tentativas_acesso,
  public.sessoes_jogador
to service_role;

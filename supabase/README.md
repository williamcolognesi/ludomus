# Ludomus · Supabase

Banco (Postgres com RLS por guilda), regras do jogo em funções SQL chamadas por RPC, Edge Functions,
seed da Guilda Souza e testes pgTAP. Projeto na nuvem: `slwtpmummxeqvhkxrevm` (São Paulo).

Todos os comandos rodam **na raiz do repositório**, com a CLI do projeto (`npm install` na raiz instala).

```
migrations/   esquema, RLS e funções das regras (uma por mudança, em ordem de data)
functions/    Edge Functions: login do jogador, conexão do celular, avisos e limpeza de provas
tests/        testes pgTAP das regras
seed.sql      Guilda Souza: Ana, Carlos e Rosa (Guardiões), Lia (até 10) e Theo (11+)
config.jsonc  configuração do Supabase local
```

## Banco local

Precisa do Docker rodando.

```bash
npx supabase start       # sobe tudo; na primeira vez baixa as imagens (demora)
npx supabase status      # endereços e chaves locais (`-o env` para copiar)
npx supabase db reset    # recria o banco: aplica todas as migrations e o seed
npx supabase test db     # roda os testes pgTAP
npx supabase stop        # desliga (os dados ficam até o próximo reset)
```

| O quê | Endereço |
|---|---|
| API | http://127.0.0.1:54321 |
| Studio (tabelas, SQL Editor) | http://127.0.0.1:54323 |
| E-mails enviados (Mailpit) | http://127.0.0.1:54324 |
| Postgres | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |

Os testes pgTAP contam com o banco no estado do seed. Rode `npx supabase db reset` antes de
`npx supabase test db`, principalmente depois do e2e do painel (ele aprova missões e responde sugestões).

## Edge Functions

O login do jogador, a conexão do celular e os avisos por e-mail passam por Edge Functions. Para usá-las no
local:

```bash
cp supabase/functions/.env.example supabase/functions/.env   # só na primeira vez
npx supabase functions serve
```

O `.env.example` já vem com valores que só valem no local; os e-mails caem no Mailpit e nada sai de verdade.
`supabase/functions/.env` fica fora do Git.

## Mudar o banco

1. Crie a migration (nunca crie nada pelo painel do Supabase):

   ```bash
   npx supabase migration new <nome_em_snake_case>
   ```

2. Escreva o SQL. Toda tabela nova tem `guilda_id` e **RLS ligado na mesma migration**. Datas em `timestamptz`;
   as funções convertem para `America/Sao_Paulo`. Erros das funções usam `errcode P0001`, a chave estável na
   mensagem e o texto em português no `HINT` (o app e o painel mostram o `HINT`).
3. Escreva o teste pgTAP em `tests/` (toda regra nova vem com teste).
4. `npx supabase db reset` e `npx supabase test db`, até passar.
5. Se mudou alguma tabela ou função usada pelo painel, gere os tipos: `cd apps/web && npm run tipos`.
6. Abra o PR. Se a migration não for publicada no mesmo PR, avise na descrição.

O que pode e o que não pode no banco (extrato de moedas, Cron, provas no Storage, segredos) está em
[`CLAUDE.md`](../CLAUDE.md), seção "Regras do Supabase".

## Publicar no projeto da nuvem

Só depois de testar localmente e com o combinado da equipe: o banco da nuvem é um só para todos.

```bash
npx supabase login                                   # uma vez
npx supabase link --project-ref slwtpmummxeqvhkxrevm # uma vez
npx supabase db push --remote --include-all --dry-run   # confira a lista de migrations
npx supabase db push --remote --include-all             # publica
```

`--include-all` é necessário quando a sua migration tem data anterior a outra que já foi publicada (acontece
quando duas pessoas trabalham ao mesmo tempo). Sempre rode o `--dry-run` antes e confira se só as suas
migrations aparecem.

As Edge Functions são publicadas com `npx supabase functions deploy <nome>`. Os segredos delas (chave do passe,
SMTP) ficam só no painel do Supabase, em Edge Functions › Secrets.

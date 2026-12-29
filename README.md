# Ludomus

**Jogue junto, cresça do seu jeito.** App de rotina gamificada para famílias com jogadores de 6 a 18 anos.
O jogador cumpre missões no celular e ganha XP, moedas e conquistas; o Guardião acompanha e aprova pelo
celular ou pelo painel web. Nada é tirado do jogador: sem castigo, sem sorteio, sem ranking e sem sequência
que zera.

Projeto do Hackathon Fase 5 da Pós Tech (FIAP School).

## O que tem aqui

| Pasta | O que é | Como rodar |
|---|---|---|
| [`supabase/`](supabase/README.md) | Banco (Postgres + RLS), regras do jogo em funções SQL, Edge Functions, seed e testes pgTAP | [supabase/README.md](supabase/README.md) |
| [`apps/web/`](apps/web/README.md) | Painel do Guardião (Next.js) | [apps/web/README.md](apps/web/README.md) |
| [`apps/mobile/`](apps/mobile/README.md) | App do jogador e Área do Guardião (Flutter, Android) | [apps/mobile/README.md](apps/mobile/README.md) |
| `packages/design-tokens/` | Cores, fontes e medidas em JSON; geram o tema do app e as variáveis CSS do painel | — |
| `docs/` | Documento da equipe (histórias e regras), fluxograma e protótipo das telas | — |

## Antes de começar

Instale:

- **Docker** (o Supabase local roda em contêineres);
- **Node.js 20 ou mais novo** (o painel usa Next.js 15; a equipe usa o Node 24);
- **Flutter** com Dart 3.12 ou mais novo, se for mexer no app;
- **Git** e, para abrir PRs pelo terminal, o **GitHub CLI** (`gh`).

A Supabase CLI não precisa ser instalada à parte: ela está no `package.json` da raiz.

```bash
git clone https://github.com/williamcolognesi/ludomus.git
cd ludomus
npm install            # instala a Supabase CLI do projeto (npx supabase ...)
```

## Subir tudo na sua máquina

```bash
# 1. Banco local, com as migrations e o seed (Guilda Souza)
npx supabase start
npx supabase db reset

# 2. Painel web (outro terminal)
cd apps/web
cp .env.example .env.local     # preencha com os valores de `npx supabase status -o env`
npm install
npm run dev                    # http://localhost:3000

# 3. App (outro terminal), só com dados de exemplo
cd apps/mobile
flutter pub get
flutter run
```

Para o app falar com o banco local e para as Edge Functions, veja [apps/mobile/README.md](apps/mobile/README.md)
e [supabase/README.md](supabase/README.md).

**Contas do seed** (só existem no banco local):

| Quem | Como entra |
|---|---|
| Ana, Carlos e Rosa (Guardiões) | `ana@souza.example`, `carlos@souza.example`, `rosa@souza.example`, senha `ludomus-dev` |
| Lia (até 10 anos) | figuras **Estrela, Sol, Bola** |
| Theo (11+) | PIN **1234** |

## Onde consultar

- **Regras e histórias de usuário:** [`docs/Ludomus divisão da equipe, histórias de usuário e arquitetura.md`](docs/)
  (o PDF ao lado tem os diagramas). Procure pela história (ex.: `US-D03`) antes de começar.
- **Visão geral do fluxo:** [`docs/fluxograma.md`](docs/fluxograma.md).
- **Telas:** [`docs/prototipo/`](docs/prototipo/README.md), com um `INDICE.md` para o app e outro para o painel.
- **Regras de arquitetura, do banco e de negócio, resumidas:** [`CLAUDE.md`](CLAUDE.md). Vale para pessoas e para
  o assistente de código.
- `docs/`, `docs/prototipo/` e `docs/fluxograma.md` são gerados a partir dos originais: não edite à mão.

## Como a equipe trabalha

- **Uma tarefa por história** (US-xxx) no quadro do GitHub; cite a história no commit e no PR.
- **Uma branch por tarefa**, a partir da `main` atualizada (`feat/us-d03-...`, `fix/...`, `docs/...`).
- **Conventional Commits:** `feat:`, `fix:`, `docs:`, `test:`, `refactor:`.
- **PR revisado por outra pessoa** antes de entrar na `main`.
- **Não apague branches** depois do merge (nem ligue a exclusão automática no GitHub).
- **Regras do jogo ficam no banco.** App e painel nunca calculam pontos, moedas, estrela ou chefe.
- **Toda regra nova no banco vem com teste pgTAP**; todo caso de uso nos clientes, com teste unitário usando
  repositório falso.
- **Migrations só pelo CLI**, nunca pelo painel do Supabase; publicar no projeto da nuvem só depois de testar
  localmente e com o combinado da equipe (veja [supabase/README.md](supabase/README.md)).
- **Segredos:** a chave de serviço (service_role / secret) nunca entra no app, no painel, no repositório ou em logs.
  Arquivos `.env*` ficam fora do Git.
- **Acessibilidade (WCAG 2.2 AA):** contraste de 4,5:1, área de toque de 44 × 44, leitor de tela, movimento
  reduzido. Cores e medidas sempre dos tokens, nunca valores soltos.

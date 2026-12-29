# Painel do Guardião: base Next.js + Supabase (US-W01, parte da US-W03)

Data: 28/12/2026 · Branch: `feat/us-w01-painel-base` · Aprovado por William em 28/12.

## Intenção

Criar `apps/web`, a base do Painel do Guardião, para as próximas telas serem só telas. O backend está pronto
(43 migrations, regras em RPC). Critério da Fase 1: **o Guardião entra no painel e vê a Guilda Souza com Lia e Theo.**

## Objetivos

- Projeto Next.js (App Router, TypeScript) em `apps/web`, com Supabase via `@supabase/ssr` e sessão em cookie.
- Entrar com e-mail e senha; logo depois, `registrar_entrada(p_token, p_nome)`, guardando o token em cookie
  (`ludomus_aparelho`) e mandando-o de volta nas entradas seguintes.
- Proteção de rotas: middleware renova a sessão; sem sessão, vai para `/entrar`.
- Guilda ativa **no endereço**: `/g/[guildaId]/...`. `/` leva à primeira guilda do Guardião (ou a `/sem-guilda`
  se não tiver nenhuma). Guilda que não é dele → 404.
- Layout com o menu do protótipo (`docs/prototipo/web/fonte/Painel.dc.html`): Dia a dia (Visão geral, Validar,
  Alertas, Acompanhamento), Planejar (Missões, Combinados, Agenda escolar, Loja), Guilda (Jogadores,
  Acessibilidade, Guardiões), seletor de guilda, "Criar ou entrar em outra guilda", Minha conta e Sair.
- Contadores no menu:
  - Validar = missões `aguardando` + pedidos da loja `aguardando` + ideias `esperando` da guilda (contagem por RLS).
  - Alertas = itens de "Precisa de você" + itens novos de "Para saber" de `alertas_da_guilda`.
- Visão geral simples: nome da guilda e a lista de jogadores (nome e faixa).
- Sair (`signOut`) volta para `/entrar`.
- Tokens → variáveis CSS geradas a partir de `packages/design-tokens/ludomus-design-tokens.json` (tema `web`),
  fonte Nunito.
- Tipos do banco gerados em `apps/web/src/core/supabase/database.types.ts`.

## Fora do escopo (cada um na sua história)

Cadastro em 3 passos, Esqueci minha senha, criar/entrar em outra guilda (US-W04), demais telas do menu (os itens
levam a uma página "Em construção"), deploy na Vercel e CI.

## Antiobjetivos

- Nenhuma regra de jogo ou cálculo de pontos no painel; contar linhas para um contador não é regra.
- Nunca a chave de serviço no `apps/web` (nem `.env`, nem código, nem log). Só URL e chave pública.
- Nenhuma cor, tamanho ou espaço fixo fora das variáveis dos tokens.

## Restrições

CLAUDE.md: Clean Architecture por módulo (`src/features/<módulo>/{domain,data,presentation}`), feature-first,
Server Components para leitura, TanStack Query no cliente, WCAG 2.2 AA (ARIA, foco visível, 44×44,
`prefers-reduced-motion`), testes unitários de caso de uso com repositório falso. Local: Supabase em
`127.0.0.1:54321`, site em `http://127.0.0.1:3000`, Guardiões do seed `ana|carlos|rosa@souza.example` / `ludomus-dev`.

## Abordagens consideradas

1. **Guilda no endereço (`/g/[guildaId]`)** (escolhida): cada aba numa guilda, links diretos, difícil mostrar a
   guilda errada; custo: todas as rotas sob o prefixo.
2. **Guilda em cookie**: endereços curtos, mas todas as abas mudam juntas e o link não diz a guilda.
3. **Guilda só no estado do cliente**: perde-se ao recarregar e não serve para Server Components. Descartada.

## Decisões do construtor (chamadas minhas)

- Next.js 15 + React 19, npm (o repo não usa workspace), `src/` dir, ESLint do Next.
- Testes: Vitest + Testing Library + jest-axe (componentes e casos de uso), Playwright (entrar como Ana → ver Lia e
  Theo → sair) contra o Supabase local com seed.
- Gerador de tokens: script Node (`apps/web/scripts/gerar-tokens.mjs`) → `src/core/ui/tokens.css`, com teste.
- Login por Server Action; a parte que decide o destino depois do login e chama `registrar_entrada` é um caso de
  uso com interface de repositório, testado com repositório falso.
- Nome do aparelho em `registrar_entrada`: navegador + sistema lidos do user-agent ("Chrome no Windows").

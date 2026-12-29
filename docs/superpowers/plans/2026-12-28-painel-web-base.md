# Painel do Guardião: base Next.js + Supabase — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Criar `apps/web` com login do Guardião, rotas protegidas, guilda ativa no endereço, menu do protótipo com contadores e Visão geral listando os jogadores.

**Architecture:** Next.js App Router com `@supabase/ssr` (sessão em cookie, middleware renova e protege). Cada módulo em `src/features/<módulo>/{domain,data,presentation}`: o domínio define interfaces de repositório e casos de uso puros; `data` implementa com o cliente Supabase; `presentation` são páginas (Server Components), Server Actions e componentes. Tokens viram variáveis CSS por script.

**Tech Stack:** Next.js 15, React 19, TypeScript, `@supabase/ssr`, `@supabase/supabase-js`, Vitest, Testing Library, jest-axe, Playwright, Supabase local (`npx supabase start`).

**Spec:** `docs/superpowers/specs/2026-12-28-painel-web-base-design.md`

## Global Constraints

- Só `NEXT_PUBLIC_SUPABASE_URL` e `NEXT_PUBLIC_SUPABASE_ANON_KEY` no `apps/web`. Nunca chave de serviço; `.env*` (exceto `.env.example`) no `.gitignore`.
- Nenhum cálculo de pontos ou regra de jogo no cliente; contadores só somam contagens/listas que o banco devolve.
- Toda cor, tamanho de letra, raio e espaço via variáveis CSS geradas dos tokens (`var(--lm-...)`); nada fixo nos componentes.
- Textos em pt-BR do protótipo. Menu: Dia a dia (Visão geral, Validar, Alertas, Acompanhamento), Planejar (Missões, Combinados, Agenda escolar, Loja), Guilda (Jogadores, Acessibilidade, Guardiões); "Criar ou entrar em outra guilda", "Minha conta", "Sair".
- WCAG 2.2 AA: `<nav aria-label="Menu principal">`, `aria-current="page"`, foco visível, alvo de toque ≥ 44×44 (`--lm-a11y-min-touch`), `prefers-reduced-motion`. Todo componente testado com jest-axe sem violações.
- Rotas: `/entrar`, `/` (redireciona), `/sem-guilda`, `/g/[guildaId]` (Visão geral), `/g/[guildaId]/{validar,alertas,acompanhamento,missoes,combinados,agenda,loja,jogadores,acessibilidade,guardioes}`, `/g/[guildaId]/minha-conta`, `/g/[guildaId]/nova-guilda`.
- Cookie do aparelho: `ludomus_aparelho`, httpOnly, sameSite lax, 400 dias.
- Erro de login: "E-mail ou senha incorretos." Campos vazios: "Preencha o e-mail." / "Preencha a senha."
- Commits Conventional citando `(US-W01)`; não rodar `db push`.

## Review Focus

1. Guardião abrindo `/g/<id de guilda de outra família>` → 404, nunca dados (testado na Task 6 com repositório falso e na Task 8 via e2e).
2. `registrar_entrada` falhando (rede, `sessao_encerrada`) não pode travar o login; o Guardião entra e o aviso de aparelho novo fica com o Cron (Task 4).
3. Cookie `ludomus_aparelho` com token inválido/antigo: o banco devolve token novo e o cookie é substituído (Task 4).
4. Sessão expirada no meio do uso: middleware manda para `/entrar` sem loop de redirecionamento em `/entrar` (Task 5).
5. Guardião sem guilda (conta nova) não pode quebrar `/`: vai para `/sem-guilda` (Task 5).

---

### Task 1: Projeto `apps/web` com Vitest

**Files:**
- Create: `apps/web/` (via `create-next-app`), `apps/web/vitest.config.ts`, `apps/web/vitest.setup.ts`, `apps/web/.env.example`, `apps/web/src/app/page.test.tsx` (temporário, removido na Task 5)
- Modify: `.gitignore` (raiz) se preciso

- [ ] **Step 1:** `cd apps && npx create-next-app@15 web --ts --eslint --app --src-dir --no-tailwind --import-alias "@/*" --use-npm --no-turbopack`
- [ ] **Step 2:** Instalar: `npm i @supabase/ssr @supabase/supabase-js` e `npm i -D vitest @vitejs/plugin-react jsdom @testing-library/react @testing-library/dom @testing-library/jest-dom @testing-library/user-event jest-axe @types/jest-axe vite-tsconfig-paths`
- [ ] **Step 3:** `vitest.config.ts` (jsdom, plugins react + tsconfig paths, `setupFiles: ['./vitest.setup.ts']`, `include: ['src/**/*.test.{ts,tsx}', 'scripts/**/*.test.mjs']`); `vitest.setup.ts` importa `@testing-library/jest-dom/vitest` e registra `toHaveNoViolations` do jest-axe. Scripts no `package.json`: `"test": "vitest run"`, `"typecheck": "tsc --noEmit"`.
- [ ] **Step 4:** Teste de fumaça `src/app/page.test.tsx`: renderiza a página inicial gerada e espera algum texto. Rodar `npm test` → PASS.
- [ ] **Step 5:** `.env.example` com as duas variáveis públicas e comentário "valores de `npx supabase status`". Conferir que `apps/web/.gitignore` cobre `.env*` e não ignora `.env.example`.
- [ ] **Step 6:** Commit `chore(web): projeto Next.js do Painel do Guardião (US-W01)`.

### Task 2: Tokens → variáveis CSS

**Files:**
- Create: `apps/web/scripts/gerar-tokens.mjs`, `apps/web/scripts/gerar-tokens.test.mjs`, `apps/web/src/core/ui/tokens.css` (gerado), `apps/web/src/app/globals.css` (substitui o do template)
- Modify: `apps/web/package.json` (script `"tokens": "node scripts/gerar-tokens.mjs"`), `apps/web/src/app/layout.tsx`

**Interfaces:**
- Produces: `export function gerarCss(tokens: object): string` em `gerar-tokens.mjs`; variáveis `--lm-color-web-<chave-kebab>`, `--lm-color-<grupo>-<chave>` para `neutral|status|reward`, `--lm-space-<k>: <n>px`, `--lm-radius-<k>: <n>px`, `--lm-font-size-<k>: <n>px`, `--lm-font-weight-<k>`, `--lm-a11y-min-touch: 44px`, `--lm-shadow-focus-ring: 4px`, `--lm-size-web-sidebar-min/max`.

- [ ] **Step 1: teste** `gerarCss` com um JSON mínimo: `{color:{web:{primaryDark:'#5a44b8'}}, space:{px16:16}, radius:{card:18}, font:{size:{base:14}, weight:{black:900}}, a11y:{minTouch:44}}` → contém `--lm-color-web-primary-dark: #5a44b8;`, `--lm-space-px16: 16px;`, `--lm-radius-card: 18px;`, `--lm-font-size-base: 14px;`, `--lm-font-weight-black: 900;`, `--lm-a11y-min-touch: 44px;`; chaves que começam com `$` são ignoradas; saída começa com `/* GERADO por scripts/gerar-tokens.mjs`.
- [ ] **Step 2:** `npm test` → FAIL (módulo não existe).
- [ ] **Step 3:** Implementar `gerarCss` e o `main` (lê `../../packages/design-tokens/ludomus-design-tokens.json`, escreve `src/core/ui/tokens.css` dentro de `:root{}`; só roda quando executado direto).
- [ ] **Step 4:** `npm test` → PASS; `npm run tokens` gera o arquivo.
- [ ] **Step 5:** `globals.css` importa `tokens.css`, define `body` (fundo `--lm-color-web-background`, texto `--lm-color-web-text`, fonte `var(--font-nunito), sans-serif`), `:focus-visible` com anel `--lm-shadow-focus-ring` em `--lm-color-web-primary`, e `@media (prefers-reduced-motion: reduce)` zerando transições/animações. `layout.tsx`: `next/font/google` Nunito (pesos 600–900, `variable: '--font-nunito'`), `<html lang="pt-BR">`, título "Ludomus · Painel do Guardião".
- [ ] **Step 6:** Commit `feat(web): variáveis CSS geradas dos tokens de design (US-W01)`.

### Task 3: Núcleo Supabase e tipos

**Files:**
- Create: `apps/web/src/core/supabase/env.ts`, `env.test.ts`, `server.ts`, `browser.ts`, `middleware.ts`, `database.types.ts` (gerado)

**Interfaces:**
- Produces: `lerEnvSupabase(env?: Record<string,string|undefined>): { url: string; anonKey: string }` (lança `Error('Falta NEXT_PUBLIC_SUPABASE_URL')`/`...ANON_KEY`); `criarClienteServidor(): Promise<SupabaseClient<Database>>` (usa `cookies()`); `criarClienteNavegador(): SupabaseClient<Database>`; `atualizarSessao(req: NextRequest): Promise<{ resposta: NextResponse; logado: boolean }>`.

- [ ] **Step 1: teste** `lerEnvSupabase`: devolve os dois valores; lança com a mensagem exata quando falta cada um; recusa chave com `service_role` no payload do JWT (`Error('Chave de serviço não pode ir para o painel')`) — decodificar o segmento do meio em base64url e checar `role`.
- [ ] **Step 2:** `npm test` → FAIL.
- [ ] **Step 3:** Implementar `env.ts`; `server.ts`/`browser.ts`/`middleware.ts` seguindo o padrão oficial do `@supabase/ssr` (`getAll`/`setAll`, `supabase.auth.getUser()` no middleware para `logado`).
- [ ] **Step 4:** `npm test` → PASS.
- [ ] **Step 5:** Gerar tipos do banco local: `npx supabase gen types typescript --local > apps/web/src/core/supabase/database.types.ts` (rodar na raiz, com `npx supabase start`); script `"tipos"` no `package.json` com o mesmo comando relativo. `npm run typecheck` → sem erros.
- [ ] **Step 6:** Commit `feat(web): clientes Supabase e tipos gerados do banco (US-W01)`.

### Task 4: Entrar (login + registrar_entrada)

**Files:**
- Create: `apps/web/src/features/autenticacao/domain/repositorio.ts`, `domain/entrar.ts`, `domain/entrar.test.ts`, `domain/nome-do-aparelho.ts`, `domain/nome-do-aparelho.test.ts`, `data/repositorio-supabase.ts`, `presentation/acoes.ts`, `presentation/FormularioEntrar.tsx`, `presentation/FormularioEntrar.test.tsx`, `apps/web/src/app/entrar/page.tsx`

**Interfaces:**
- Produces:
  - `interface RepositorioAutenticacao { entrarComSenha(email: string, senha: string): Promise<'ok' | 'credenciais_invalidas'>; registrarEntrada(token: string | null, nomeAparelho: string): Promise<string>; sair(): Promise<void> }`
  - `entrar(repo, { email, senha, tokenAparelho: string | null, userAgent: string }): Promise<{ ok: true; tokenAparelho: string | null } | { ok: false; erro: string; campo?: 'email' | 'senha' }>`
  - `nomeDoAparelho(userAgent: string): string`
  - Server Actions `entrarAction(prev, formData)` e `sairAction()`.

- [ ] **Step 1: testes de `nomeDoAparelho`**: UA do Chrome no Windows → "Chrome no Windows"; Safari no iPhone → "Safari no iPhone"; Firefox no Linux → "Firefox no Linux"; Edge no Windows → "Edge no Windows"; vazio → "Navegador".
- [ ] **Step 2: testes de `entrar`** com repositório falso:
  - e-mail vazio (só espaços) → `{ok:false, erro:'Preencha o e-mail.', campo:'email'}`, sem chamar o repositório; senha vazia → `'Preencha a senha.'`, campo `senha`;
  - credenciais inválidas → `'E-mail ou senha incorretos.'`, não chama `registrarEntrada`;
  - sucesso → chama `registrarEntrada(tokenAparelho, nomeDoAparelho(ua))` e devolve `{ok:true, tokenAparelho:<token devolvido>}`; e-mail vai sem espaços nas pontas;
  - token antigo devolvido diferente pelo repo → retorna o novo (Review Focus 3);
  - `registrarEntrada` lança → ainda `{ok:true, tokenAparelho: <o token de entrada>}` (Review Focus 2).
- [ ] **Step 3:** `npm test` → FAIL.
- [ ] **Step 4:** Implementar domínio; `repositorio-supabase.ts` (`signInWithPassword`; erro `invalid_credentials` → `'credenciais_invalidas'`, outros erros lançam; `rpc('registrar_entrada', {p_token, p_nome})` → `data[0].token`; `signOut`).
- [ ] **Step 5: teste do `FormularioEntrar`** (componente cliente com `useActionState`, recebe a action por prop): rótulos "E-mail" e "Senha" associados, botão "Entrar", mostra o erro em `role="alert"` e marca `aria-invalid` no campo indicado; jest-axe sem violações. FAIL → implementar → PASS.
- [ ] **Step 6:** `acoes.ts` (`'use server'`): lê cookie `ludomus_aparelho` e `user-agent`, chama `entrar`, grava o cookie (regras dos Global Constraints) e `redirect('/')`; `sairAction` chama `sair()` e `redirect('/entrar')`. `app/entrar/page.tsx` com o título "Entrar no painel" e o formulário, estilos só com variáveis.
- [ ] **Step 7:** `npm test` e `npm run typecheck` → PASS. Commit `feat(web): entrar com e-mail e senha e registrar o aparelho (US-W01, US-W03)`.

### Task 5: Proteção de rotas e guilda inicial

**Files:**
- Create: `apps/web/src/middleware.ts`, `apps/web/src/core/rotas/destino.ts`, `destino.test.ts`, `apps/web/src/features/guilda/domain/repositorio.ts`, `domain/guilda-inicial.ts`, `domain/guilda-inicial.test.ts`, `apps/web/src/features/guilda/data/repositorio-supabase.ts`, `apps/web/src/app/sem-guilda/page.tsx`
- Modify: `apps/web/src/app/page.tsx` (vira redirecionamento); remover `src/app/page.test.tsx`

**Interfaces:**
- Produces:
  - `destinoDaRota({ logado: boolean, caminho: string }): string | null` — `null` = segue.
  - `interface GuildaResumo { id: string; nome: string }`; `interface Jogador { id: string; nome: string; faixa: 'ate_10' | 'onze_mais' }` (mapear do enum real de `faixa_idade`, conferir em `database.types.ts`)
  - `interface RepositorioGuilda { minhasGuildas(): Promise<GuildaResumo[]>; jogadores(guildaId: string): Promise<Jogador[]>; contarValidar(guildaId: string): Promise<number>; alertas(guildaId: string): Promise<{ precisa: unknown[]; saber: { novo: boolean }[] }> }`
  - `guildaInicial(guildas: GuildaResumo[]): string` — caminho `/g/<id>` da primeira por nome (pt-BR, `localeCompare`), ou `/sem-guilda`.

- [ ] **Step 1: testes** `destinoDaRota`: deslogado em `/g/x` → `/entrar`; deslogado em `/entrar` → `null` (sem loop, Review Focus 4); logado em `/entrar` → `/`; logado em `/g/x` → `null`; caminhos `/_next/...` e `/favicon.ico` nunca chegam (garantido pelo `matcher`). `guildaInicial`: `[]` → `/sem-guilda` (Review Focus 5); duas guildas → a primeira em ordem alfabética.
- [ ] **Step 2:** `npm test` → FAIL.
- [ ] **Step 3:** Implementar; `middleware.ts` usa `atualizarSessao` + `destinoDaRota` (redirect preservando os cookies da resposta), `matcher` excluindo `_next/static`, `_next/image`, `favicon.ico` e arquivos com extensão. `repositorio-supabase.ts`: `minhasGuildas` = select de `guildas` (RLS já limita); `jogadores` = select `id,nome,faixa_idade` por `guilda_id` ordenado por nome; `contarValidar` = soma das contagens `head:true, count:'exact'` de `missoes_dia` (`status='aguardando'`), `pedidos_loja` (`status='aguardando'`) e `sugestoes` (`status='esperando'`) da guilda; `alertas` = `rpc('alertas_da_guilda', {p_guilda_id})`. `app/page.tsx` faz `redirect(guildaInicial(await repo.minhasGuildas()))`. `/sem-guilda`: texto "Você ainda não está em nenhuma guilda." e botão Sair.
- [ ] **Step 4:** `npm test` e `npm run typecheck` → PASS. Commit `feat(web): rotas protegidas e guilda inicial no endereço (US-W01)`.

### Task 6: Layout da guilda com menu, contadores e seletor

**Files:**
- Create: `apps/web/src/features/guilda/domain/painel.ts`, `domain/painel.test.ts`, `presentation/MenuLateral.tsx`, `presentation/MenuLateral.test.tsx`, `presentation/SeletorGuilda.tsx`, `presentation/SeletorGuilda.test.tsx`, `presentation/itens-do-menu.ts`, `apps/web/src/app/g/[guildaId]/layout.tsx`

**Interfaces:**
- Consumes: `RepositorioGuilda`, `sairAction`.
- Produces:
  - `carregarPainel(repo, guildaId): Promise<null | { guilda: GuildaResumo; guildas: GuildaResumo[]; contadores: { validar: number; alertas: number } }>` — `null` quando o id não está em `minhasGuildas()` (Review Focus 1); alertas = `precisa.length + saber.filter(a => a.novo).length`.
  - `ITENS_DO_MENU: { grupo: 'Dia a dia' | 'Planejar' | 'Guilda'; itens: { rotulo: string; segmento: string; contador?: 'validar' | 'alertas' }[] }[]` (segmento `''` para Visão geral).
  - `<MenuLateral guildaId guildaNome guildas contadores caminhoAtual sairAction />`, `<SeletorGuilda guildaAtualId guildas />` (cliente; `<select>` rotulado "Guilda" que navega para `/g/<id>`; com 1 guilda mostra só o nome).

- [ ] **Step 1: testes de `carregarPainel`** (repo falso): id fora da lista → `null` e não chama `jogadores/contarValidar/alertas`; dentro → contadores `{validar: 3, alertas: 2}` para `contarValidar=3`, `precisa=[a]`, `saber=[{novo:true},{novo:false}]`.
- [ ] **Step 2: testes de componente**: `MenuLateral` tem `nav` "Menu principal", os 3 títulos de grupo e os 11 itens com os rótulos exatos, links `/g/<id>/<segmento>`, `aria-current="page"` só no item do `caminhoAtual`, contador visível com rótulo acessível ("Validar, 3 esperando"), sem contador quando 0, link "Minha conta", "Criar ou entrar em outra guilda" e botão "Sair"; `SeletorGuilda` com 2 guildas mostra `select` rotulado e muda de rota (mock de `useRouter`); jest-axe sem violações nos dois.
- [ ] **Step 3:** `npm test` → FAIL.
- [ ] **Step 4:** Implementar. `layout.tsx` (Server Component): `carregarPainel`; `null` → `notFound()`; grade com barra lateral (largura entre `--lm-size-web-sidebar-min` e `-max`) e `<main id="conteudo">`; link "Pular para o conteúdo". `caminhoAtual` vem do cabeçalho `x-caminho` posto pelo middleware (adicionar no middleware). Itens com altura mínima `--lm-a11y-min-touch`.
- [ ] **Step 5:** `npm test` e `npm run typecheck` → PASS. Commit `feat(web): menu do painel com contadores e seletor de guilda (US-W01)`.

### Task 7: Visão geral e páginas em construção

**Files:**
- Create: `apps/web/src/features/guilda/presentation/ListaJogadores.tsx`, `ListaJogadores.test.tsx`, `apps/web/src/core/ui/EmConstrucao.tsx`, `apps/web/src/app/g/[guildaId]/page.tsx`, `apps/web/src/app/g/[guildaId]/[secao]/page.tsx`

**Interfaces:**
- Consumes: `RepositorioGuilda.jogadores`, `ITENS_DO_MENU`.
- Produces: `<ListaJogadores jogadores />`; `[secao]` aceita só os segmentos de `ITENS_DO_MENU` mais `minha-conta` e `nova-guilda` (`generateStaticParams` não; checagem em runtime, outro → `notFound()`).

- [ ] **Step 1: teste** `ListaJogadores`: título "Jogadores"; cada jogador com nome e faixa "até 10 anos" / "11 anos ou mais"; lista vazia → "Nenhum jogador ainda." ; jest-axe sem violações.
- [ ] **Step 2:** FAIL → implementar → PASS.
- [ ] **Step 3:** `page.tsx` da guilda: `<h1>` "Visão geral" com o nome da guilda e `ListaJogadores`. `[secao]/page.tsx`: `<h1>` com o rótulo do item e `EmConstrucao` ("Esta parte do painel ainda está sendo feita.").
- [ ] **Step 4:** `npm test`, `npm run typecheck` e `npm run build` → sem erros. Commit `feat(web): visão geral com os jogadores da guilda (US-W01)`.

### Task 8: Fluxo ponta a ponta (Playwright)

**Files:**
- Create: `apps/web/playwright.config.ts`, `apps/web/e2e/entrar.spec.ts`
- Modify: `apps/web/package.json` (`"e2e": "playwright test"`), `apps/web/.gitignore` (`/test-results`, `/playwright-report`)

- [ ] **Step 1:** `npm i -D @playwright/test && npx playwright install chromium`. Config: `baseURL http://127.0.0.1:3000`, `webServer: npm run dev -- -H 127.0.0.1` reaproveitando servidor existente; lê `.env.local`.
- [ ] **Step 2: spec** (pré-requisito: `npx supabase db reset`):
  - deslogado em `/` → vai para `/entrar`;
  - senha errada → "E-mail ou senha incorretos.";
  - `ana@souza.example` / `ludomus-dev` → URL `/g/<uuid>`, vê "Guilda Souza", "Lia", "Theo", item Validar com contador > 0 (o seed deixa missão esperando); cookie `ludomus_aparelho` existe;
  - `/g/00000000-0000-4000-8000-000000000000` → 404 (Review Focus 1);
  - "Sair" → volta para `/entrar`; `/g/...` de novo → `/entrar`.
- [ ] **Step 3:** Rodar `npm run e2e` → PASS (se falhar por bug, systematic-debugging).
- [ ] **Step 4:** Commit `test(web): fluxo de entrar, ver a guilda e sair (US-W01)`.

## Verificação final

- `cd apps/web && npm test && npm run typecheck && npm run build && npm run e2e` → tudo verde.
- `git grep -n -i -E 'service_role|sb_secret' -- apps/web ':!apps/web/src/core/supabase/env.ts' ':!apps/web/src/core/supabase/env.test.ts' ':!apps/web/src/core/supabase/database.types.ts'` → nada.
- `git grep -n -E '#[0-9a-fA-F]{3,6}\b' -- 'apps/web/src/**/*.tsx' 'apps/web/src/app/*.css'` → nada (cores só nas variáveis geradas).
- Na raiz: `npx supabase test db` continua passando (nada do banco mudou).

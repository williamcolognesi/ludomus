# Ludomus · Painel do Guardião (Next.js)

Painel web do Guardião. Regras do jogo ficam no banco (RPCs do Supabase); aqui só há telas, formulários e leitura.

## Rodar localmente

```bash
# na raiz do repositório
npx supabase start
npx supabase db reset            # migrations + seed da Guilda Souza

# em apps/web
cp .env.example .env.local       # preencha com `npx supabase status` (só URL e chave pública)
npm install
npm run dev                      # http://localhost:3000  (use localhost, não 127.0.0.1)
```

Guardiões do seed: `ana@souza.example`, `carlos@souza.example`, `rosa@souza.example`, senha `ludomus-dev`.

## Scripts

| Comando | O que faz |
|---|---|
| `npm test` | testes unitários e de componente (Vitest, Testing Library, jest-axe) |
| `npm run typecheck` | TypeScript sem emitir |
| `npm run e2e` | fluxo ponta a ponta (Playwright) contra o Supabase local com seed |
| `npm run tokens` | gera `src/core/ui/tokens.css` a partir de `packages/design-tokens` |
| `npm run tipos` | gera `src/core/supabase/database.types.ts` do banco local |

Primeira vez com Playwright: `npx playwright install chromium` e, no Linux/WSL,
`sudo npx playwright install-deps chromium` (bibliotecas do sistema do navegador).

## Estrutura

`src/core/` (Supabase, rotas, UI comum) e `src/features/<módulo>/{domain,data,presentation}`.
O domínio não conhece Next nem Supabase; `data` implementa as interfaces do domínio.
Nunca coloque a chave de serviço aqui: `lerEnvSupabase` recusa.

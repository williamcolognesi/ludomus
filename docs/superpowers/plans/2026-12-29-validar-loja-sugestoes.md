# Validar · Parte 2 (pedidos da loja e sugestões) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Abas Pedidos da loja e Sugestões no Validar, com entregar/recusar pedido e aprovar/deixar para depois a sugestão, todas com Desfazer de 5 s.

**Architecture:** Mesmo módulo `apps/web/src/features/validar` da Parte 1. A página lê `?aba=` e carrega as três listas no servidor; `TelaValidar` ganha as abas e uma única `FilaDesfazer` para todas as ações; cada ação é uma Server Action que chama a função do banco e revalida o layout da guilda.

**Tech Stack:** Next.js 15 (App Router, Server Actions), `@supabase/ssr`, Vitest + Testing Library + jest-axe, Playwright.

**Spec:** `docs/superpowers/specs/2026-12-29-validar-loja-sugestoes-design.md` (e a da Parte 1, `docs/superpowers/specs/2026-12-29-validar-missoes-design.md`).

## Global Constraints

- Nenhum cálculo de moedas, XP ou estado no painel: só `entregar_pedido`, `recusar_pedido`, `aprovar_sugestao`, `deixar_para_depois`.
- Recado de recusa: 2 a 280 letras (reusa `validarRecado(texto, true)`); recado de sugestão: opcional, até 280 (`validarRecado(texto, false)`).
- Moedas da sugestão: inteiro de 0 a 1000; mensagem "As moedas vão de 0 a 1000."
- Datas e horas em America/Sao_Paulo (reusa `quandoEnviou`, `horaSP`, `inicioDoDiaSP`).
- Só tokens `var(--lm-*)`; área de toque 44 × 44; `jest-axe` sem violações em cada componente novo.
- Nada vai para o banco antes dos 5 s; trocar de aba e desmontar enviam o pendente.
- Nomes sem artigo: "Lia pode cancelar pelo app", "Theo cancelou".
- Seed não muda.
- Teste e2e roda numa worktree na porta 3001 (nunca `next build` nem apagar `.next` com o dev do William rodando).

## Review Focus

1. Trocar de aba com um Desfazer pendente: a ação vai para o banco na hora (não se perde, não duplica). → teste em Task 4.
2. Pedido que o jogador cancelou durante os 5 s: `entregar_pedido` devolve `ja_estava_resolvido` → aviso "Este pedido já tinha sido resolvido…". → teste em Task 1.
3. Sexta-feira: sem botão Sábado e "esta semana" vira Amanhã; sábado: "Sábado" é o da semana seguinte. → teste em Task 1.
4. Moedas vazias, negativas, decimais ou acima de 1000 não enviam e mostram a mensagem. → teste em Task 3.
5. `?aba=` desconhecido abre Missões. → teste em Task 4.

---

### Task 1: Domínio de pedidos e sugestões

**Files:**
- Modify: `domain/tipos.ts`, `domain/repositorio.ts`, `domain/formatar.ts`
- Create: `domain/loja-sugestoes.ts`
- Test: `domain/formatar.test.ts`, `domain/loja-sugestoes.test.ts`

**Interfaces:**
- Produces (tipos):
  - `PedidoEsperando { id; titulo; jogadorNome; faixa: Faixa; preco: number; pedidoEm: Date }`
  - `PedidoResolvido { id; titulo; jogadorNome; faixa; preco; status: 'entregue'|'recusado'|'cancelado'; quando: Date; porId: string|null; porNome: string|null; recado: string|null }`
  - `SugestaoEsperando { id; titulo; jogadorNome; faixa; habilidade: {kid,teen}|null; quando: 'hoje'|'amanha'|'semana'; criadaEm: Date }`
  - `SugestaoRespondida { id; titulo; jogadorNome; faixa; status: 'virou_missao'|'para_depois'; quando: Date; porId: string|null; porNome: string|null }`
  - `CartaoPedido { id; titulo; jogador; kid: boolean; preco: number; texto: string }`
  - `CartaoSugestao { id; titulo; jogador; kid; linha: string; dias: DiaSugestao[]; diaPadrao: string }`
  - `DiaSugestao { rotulo: 'Hoje'|'Amanhã'|'Sábado'; data: string /* AAAA-MM-DD */; texto: 'hoje'|'amanhã'|'no sábado' }`
  - `CartaoResolvido { id; titulo; jogador; kid; linha: string }` (usado por pedidos resolvidos e sugestões respondidas)
- Produces (repositório, acrescenta a `RepositorioValidar`):
  - `pedidosEsperando(guildaId): Promise<PedidoEsperando[]>`, `pedidosResolvidosDesde(guildaId, desde: Date): Promise<PedidoResolvido[]>`
  - `sugestoesEsperando(guildaId): Promise<SugestaoEsperando[]>`, `sugestoesRespondidasDesde(guildaId, desde): Promise<SugestaoRespondida[]>`
  - `entregar(id): Promise<{ jaEstavaResolvido: boolean }>`, `recusar(id, recado): Promise<{ jaEstavaResolvido: boolean }>`
  - `aprovarSugestao(id, p: { dificuldade: Dificuldade; moedas: number; data: string; periodo: Periodo; recado: string|null }): Promise<void>`
  - `paraDepois(id, recado: string|null): Promise<void>`
  - `type Dificuldade = 'facil'|'media'|'dificil'|'desafio'`, `type Periodo = 'manha'|'tarde'|'noite'`
- Produces (formatar.ts): `rotuloMoedas(n): string` ("1 moeda", "120 moedas"); `diasDaSugestao(agora: Date): DiaSugestao[]`; `diaPadrao(quando, dias): string` (data).
- Produces (loja-sugestoes.ts):
  - `carregarLoja(repo, guildaId, usuarioId, agora): Promise<{ pedidos: CartaoPedido[]; resolvidos: CartaoResolvido[] }>`
  - `carregarSugestoes(repo, guildaId, usuarioId, agora): Promise<{ sugestoes: CartaoSugestao[]; respondidas: CartaoResolvido[] }>`
  - `entregar(repo, id): Promise<string|null>`, `recusar(repo, id, recado): Promise<string|null>`, `aprovarSugestao(repo, id, p): Promise<string|null>`, `paraDepois(repo, id, recado): Promise<string|null>` (erro em pt-BR ou `null`)
  - `PEDIDO_JA_RESOLVIDO = 'Este pedido já tinha sido resolvido (entregue, recusado ou cancelado). Veja em Resolvidos hoje.'`
  - `validarMoedas(texto: string): string | null` ("As moedas vão de 0 a 1000." para vazio, não inteiro, < 0 ou > 1000)

- [ ] **Step 1: Testes que falham** (`agora` fixo em São Paulo, repositório falso em memória):
  - `rotuloMoedas(1) === '1 moeda'`, `rotuloMoedas(120) === '120 moedas'`.
  - `diasDaSugestao` numa terça 29/12/2026 → Hoje 2026-12-29, Amanhã 2026-12-30, Sábado 2027-01-02; numa sexta → só Hoje e Amanhã; num sábado → Hoje, Amanhã (domingo) e Sábado = sábado seguinte. Perto da meia-noite UTC (ex. 2026-12-30T01:30Z = 29/12 22:30 em SP) Hoje é 2026-12-29.
  - `diaPadrao('hoje'|'amanha'|'semana', dias)`: hoje → Hoje; amanhã → Amanhã; semana → Sábado, ou Amanhã quando não há Sábado.
  - `carregarLoja`: texto "Trocou 120 moedas hoje, 11:05. As moedas já foram descontadas. Enquanto espera, Lia pode cancelar pelo app."; mais antigo primeiro; resolvidos mais recentes primeiro com "Entregue por você · 10:30", "Recusado por Carlos · 120 moedas devolvidas · “Vamos combinar esse juntos primeiro.”", "Theo cancelou · 250 moedas devolvidas · 09:15"; sem nome → "um Guardião".
  - `carregarSugestoes`: linha "Sugerida ontem · Cuidado · para hoje" (teen usa `teen`; "para amanhã"; "para esta semana"; sem habilidade, sem o trecho); respondidas "Virou missão · por você", "Ficou para outra vez · por Carlos".
  - `entregar` com `{jaEstavaResolvido:true}` → `PEDIDO_JA_RESOLVIDO`; com `ErroDoBanco('x')` → `'x'`; com erro qualquer → `MENSAGEM_PADRAO`; ok → `null`. Idem `recusar`; `aprovarSugestao` e `paraDepois` → `null` ou a mensagem do erro.
  - `validarMoedas`: '' / '-1' / '2.5' / '1001' / 'abc' → mensagem; '0', '10', '1000' → `null`.
- [ ] **Step 2:** `npx vitest run src/features/validar/domain` → FAIL (funções não existem).
- [ ] **Step 3:** Implementar. `quandoEnviou` dá "hoje, 11:05"; "Trocou … {quando}". "Sugerida {dia}" usa só a parte do dia de `quandoEnviou` (antes da vírgula).
- [ ] **Step 4:** `npx vitest run src/features/validar/domain && npx tsc --noEmit` → PASS (o `tsc` pode falhar só no repositório Supabase, que ganha os métodos na Task 2; nesse caso, adicionar stubs que lançam `Error('Task 2')` e anotar).
- [ ] **Step 5:** Commit `feat(web): domínio de pedidos da loja e sugestões no Validar (US-D03)`.

### Task 2: Dados e Server Actions

**Files:**
- Modify: `data/repositorio-supabase.ts`, `presentation/acoes.ts`

**Interfaces:**
- Consumes: interface do repositório da Task 1; funções `entregar/recusar/aprovarSugestao/paraDepois` do domínio.
- Produces: `entregarAction(id)`, `recusarAction(id, recado)`, `aprovarSugestaoAction(id, p)`, `paraDepoisAction(id, recado)`, todas `Promise<string|null>`, chamando a função do domínio e `revalidatePath('/g/[guildaId]', 'layout')`.

- [ ] **Step 1:** Implementar no Supabase:
  - pedidos: `pedidos_loja` com `jogadores(nome, faixa_idade)`; esperando = `status = 'aguardando'` ordem `pedido_em`; resolvidos = `resolvido_em >= desde` e status ≠ aguardando; nomes de `resolvido_por` via `guardioes` (mesmo `porNome` da Parte 1, primeiro nome).
  - sugestões: `sugestoes` com `jogadores(...)` e `habilidades`; esperando ordem `criado_em`; respondidas `respondido_em >= desde`.
  - escritas por RPC (`entregar_pedido`, `recusar_pedido` → `ja_estava_resolvido` da primeira linha; `aprovar_sugestao` com `p_sugestao_id, p_dificuldade, p_moedas, p_data, p_periodo, p_recado`; `deixar_para_depois`), erro → `ErroDoBanco(error.hint || MENSAGEM_PADRAO)`.
- [ ] **Step 2:** Actions em `acoes.ts`.
- [ ] **Step 3:** Verificar contra o banco local (`npx supabase db reset` já aplicado): script rápido com o cliente logado como Ana lendo `sugestoesEsperando` → 1 ("Regar as plantas") e `pedidosEsperando` → 0. `npx tsc --noEmit && npx eslint src` → limpo.
- [ ] **Step 4:** Commit `feat(web): leitura e ações de pedidos e sugestões (US-D03)`.

### Task 3: Componentes

**Files:**
- Create: `presentation/CartaoPedido.tsx`, `presentation/CartaoSugestao.tsx`, `presentation/ResolvidosDoDia.tsx`
- Modify: `presentation/fixtures.ts`, `presentation/validar.module.css`
- Test: `presentation/CartaoPedido.test.tsx`, `presentation/CartaoSugestao.test.tsx`, `presentation/ResolvidosDoDia.test.tsx`

**Interfaces:**
- `CartaoPedido({ cartao, onEntregar(): void, onRecusar(recado: string): void })` — `article` com `id="cartao-{id}"`, `tabIndex={-1}`, rotulado pelo título.
- `CartaoSugestao({ cartao, onAprovar(p: { dificuldade; moedas: number; data; periodo; recado: string|null }): void, onParaDepois(recado: string|null): void })` — idem.
- `ResolvidosDoDia({ titulo: string /* "Resolvidos hoje" | "Respondidas hoje" */, cartoes: CartaoResolvido[], nota: ReactNode })` — `<details>` "Resolvidos hoje (n)".

- [ ] **Step 1: Testes que falham:**
  - Pedido: mostra o texto; "Marcar como entregue" chama `onEntregar`; "Recusar com recado" abre o campo "Recado para Lia (obrigatório)", as duas sugestões rápidas preenchem o campo, o texto "As 120 moedas voltam para Lia na hora, e ela vê o recado na loja e no extrato."; "Recusar e devolver as moedas" com 1 letra mostra "Escreva um recado de 2 a 280 letras." e não chama; com recado chama `onRecusar('…')`; "Voltar" fecha; axe limpo.
  - Sugestão: linha; dificuldade padrão Média com `aria-pressed`; trocar para Difícil; moedas padrão 10; dia padrão vindo de `diaPadrao`; período padrão Tarde; "Aprovar missão" chama `onAprovar({dificuldade:'dificil', moedas:15, data:'2026-12-30', periodo:'noite', recado:'Adorei a ideia!'})`; moedas '1001' mostra "As moedas vão de 0 a 1000." e não chama; recado vazio vira `null`; "Fica para outra vez" chama `onParaDepois(null)` ou com o recado; axe limpo.
  - ResolvidosDoDia: fechado por padrão com "Resolvidos hoje (2)"; abre e mostra jogador, título e linha; mostra a nota; axe limpo.
- [ ] **Step 2:** `npx vitest run src/features/validar/presentation` → FAIL.
- [ ] **Step 3:** Implementar (reusa `validarRecado`, `validarMoedas`, estilos da Parte 1).
- [ ] **Step 4:** `npx vitest run src/features/validar && npx tsc --noEmit && npx eslint src` → PASS.
- [ ] **Step 5:** Commit `feat(web): cartões de pedido e sugestão do Validar (US-D03)`.

### Task 4: Abas na tela e uma fila de desfazer

**Files:**
- Modify: `presentation/TelaValidar.tsx`, `presentation/TelaValidar.test.tsx`, `app/g/[guildaId]/validar/page.tsx`

**Interfaces:**
- `type Aba = 'missoes' | 'loja' | 'sugestoes'`; `abaDoParametro(v: string | string[] | undefined): Aba` (em `domain/loja-sugestoes.ts`, desconhecido → `'missoes'`).
- `TelaValidar` recebe também `aba`, `pedidos`, `resolvidos`, `sugestoes`, `respondidas` e `AcoesValidar` ganha `entregar`, `recusar`, `aprovarSugestao`, `paraDepois`.
- `Acao` ganha `{tipo:'entregar', id}`, `{tipo:'recusar', id, recado}`, `{tipo:'aprovarSugestao', id, p}`, `{tipo:'paraDepois', id, recado}`.
- Abas: `role="tablist"` com `<Link role="tab" aria-selected href="?aba=…">` "Missões 4", "Pedidos da loja", "Sugestões 1"; setas esquerda/direita movem o foco entre abas; o painel tem `role="tabpanel"`.

- [ ] **Step 1: Testes que falham:**
  - mostra as três abas com os números (sem número quando zero) e só o painel da aba atual;
  - entregar esconde o cartão, mostra "Pedido entregue · Desfazer" e só chama `entregar` depois de 5 s; Desfazer cancela;
  - recusar, aprovar sugestão e fica para outra vez idem (avisos "Pedido recusado", "Sugestão aprovada", "Sugestão para outra vez");
  - `entregar` devolvendo `PEDIDO_JA_RESOLVIDO` aparece no `role="alert"`;
  - com um Desfazer pendente, clicar em outra aba chama a ação na hora, uma vez só;
  - `abaDoParametro('x') === 'missoes'`, `abaDoParametro(['loja']) === 'loja'`;
  - falha de rede numa ação de pedido devolve o cartão com `MENSAGEM_PADRAO`;
  - os testes da Parte 1 continuam passando.
- [ ] **Step 2:** `npx vitest run src/features/validar` → FAIL.
- [ ] **Step 3:** Implementar. A página lê `searchParams.aba` e carrega `carregarValidar`, `carregarLoja` e `carregarSugestoes` em paralelo (as contagens vêm do tamanho das listas).
- [ ] **Step 4:** `npx vitest run && npx tsc --noEmit && npx eslint src e2e` → PASS.
- [ ] **Step 5:** Commit `feat(web): abas de pedidos e sugestões no Validar (US-D03)`.

### Task 5: Ponta a ponta

**Files:**
- Modify: `apps/web/e2e/validar.spec.ts` (novo teste no mesmo arquivo)

- [ ] **Step 1:** Teste "Ana responde a sugestão": entra, vai em Validar, aba Sugestões (endereço com `?aba=sugestoes`), vê "Regar as plantas", escolhe Difícil, período Noite, recado "Adorei a ideia!", "Aprovar missão", espera o aviso sumir (5 s), recarrega, abre "Respondidas hoje (1)" e vê "Virou missão · por você"; o contador "Validar" do menu diminui 1. Aba Pedidos da loja mostra "Nenhum pedido esperando."
- [ ] **Step 2:** Rodar na worktree da porta 3001 depois de `npx supabase db reset`, duas vezes → 5 de 5.
- [ ] **Step 3:** `npx supabase test db` → PASS (nada mudou no banco).
- [ ] **Step 4:** Commit `test(web): e2e das sugestões no Validar (US-D03)`.

## Fechamento

- `npx vitest run`, `npx tsc --noEmit`, `npx eslint src e2e`, e2e na 3001 e `npx supabase test db`, todos verdes.
- Teste à mão da loja, no banco local: como Ana, aprovar pelas funções do banco missões do Theo até ele ter 60 moedas; como uma sessão do Theo (igual ao seed, `request.jwt.claims` com `sessao_id`), chamar `trocar_recompensa` para "Escolher o filme da sexta"; no painel (porta 3001), ver o pedido, entregar; repetir com outra troca e recusar com recado; conferir que o saldo voltou. Depois, `npx supabase db reset`.

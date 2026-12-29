# Validar · Parte 1, missões — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tela `/g/[guildaId]/validar` com a fila de missões esperando, aprovar (recado opcional), devolver (recado obrigatório), aprovar em lote, "Desfazer" de 5 s antes do banco, e "Validadas hoje" com Elogiar.

**Architecture:** Módulo novo `src/features/validar/{domain,data,presentation}`. O domínio tem formatadores puros, a fila de desfazer (timer injetável) e casos de uso sobre `RepositorioValidar`. `data` lê as tabelas com RLS e chama as RPCs. A página é Server Component; a tela é um componente cliente que segura as ações por 5 s e chama Server Actions, depois `router.refresh()`.

**Tech Stack:** a mesma do painel (Next 15, @supabase/ssr, Vitest, Testing Library, jest-axe, Playwright).

**Spec:** `docs/superpowers/specs/2026-12-29-validar-missoes-design.md`

## Global Constraints

- Textos exatos da spec (título, subtítulo, avisos de prova, prova expirada, nota de ajuda, vazio, nota de "Aprovar é definitivo", sugestões de elogio).
- Nada vai para o banco antes de 5000 ms; "Desfazer" cancela sem chamada; nova ação ou desmontar envia a pendente na hora.
- Painel não calcula pontos: XP/moedas mostrados vêm de `missoes_dia.xp`/`moedas`; com `autonomia = true` mostra só o XP.
- Recado de devolver: 2 a 280 letras (obrigatório). Recado de aprovar: opcional, até 280. Elogio: 2 a 280.
- Datas no fuso `America/Sao_Paulo`.
- Prova só por `createSignedUrl` de 600 s do bucket `provas`, gerado no servidor.
- Cores/medidas só `var(--lm-*)`; jest-axe sem violações em todo componente; alvos ≥ 44 px.
- Habilidade: `habilidades.habilidade_kid` para faixas `6_8`/`9_10`, `habilidade_teen` para `11_13`/`14_18`.
- Não rodar `next build` nem apagar `.next` com o `npm run dev` do William ligado; e2e final numa worktree na porta 3001.
- Commits Conventional com `(US-D03)`.

## Review Focus

1. Dois Guardiões: Carlos aprova enquanto Ana está com a tela aberta → a chamada da Ana não credita duas vezes (o banco garante) e o aviso/recarga não quebram (Task 3: erro do repositório vira mensagem; Task 5 e2e não cobre dois navegadores — revisor confere).
2. Lote com uma falha no meio: as outras são aprovadas e a mensagem cita a que falhou (Task 3).
3. Ação pendente e o Guardião aprova outra missão dentro dos 5 s: a primeira é enviada na hora, nunca perdida nem duplicada (Task 2).
4. Prova com link assinado que falha (arquivo já apagado): o cartão mostra a missão sem a imagem, sem quebrar a página (Task 3).
5. Missão de faixa 11+ mostra o nome teen da habilidade ("Intelecto"), não o kid (Task 3).

---

### Task 1: Formatadores do domínio

**Files:**
- Create: `apps/web/src/features/validar/domain/formatar.ts`, `formatar.test.ts`

**Interfaces:**
- Produces:
  - `quandoEnviou(quando: Date, agora: Date): string` — no fuso de SP: mesmo dia → `"hoje, 10:12"`; dia anterior → `"ontem, 09:40"`; 2–6 dias → `"seg, 08:30"`; 7–13 dias → `"seg passada, 08:30"`; ≥ 14 → `"12 dez, 08:30"`. Dias abreviados `dom seg ter qua qui sex sáb`; meses `jan fev mar abr mai jun jul ago set out nov dez`.
  - `inicioDoDiaSP(agora: Date): Date` — instante UTC da meia-noite de hoje em SP.
  - `rotuloPontos(xp: number, moedas: number, autonomia: boolean): string` — `"+15 XP · +10 moedas"`; autonomia → `"+15 XP"`.
  - `notaDeAjuda(etapa: number | null, motivo: string | null): string` — textos da spec.
  - `resumoDoLote(jogadores: string[]): string` — `["Lia","Theo","Lia"]` → `"Lia 2, Theo 1"` (ordem da primeira aparição).
  - `rotuloProva(confirmacao: 'guardiao' | 'foto' | 'audio' | 'frase'): string` — `Confirmação | Foto | Áudio | Frase`.

- [ ] **Step 1:** Testes com literais (agora fixo `2026-12-29T15:00:00Z` = 12:00 em SP):
  - `2026-12-29T13:12:00Z` → `"hoje, 10:12"`; `2026-12-28T12:40:00Z` → `"ontem, 09:40"`; `2026-12-29T02:30:00Z` (23:30 de 28 em SP) → `"ontem, 23:30"`; `2026-12-26T11:30:00Z` → `"sáb, 08:30"`; `2026-12-21T11:30:00Z` → `"seg passada, 08:30"`; `2026-12-12T11:30:00Z` → `"12 dez, 08:30"`.
  - `inicioDoDiaSP(agora)` → `2026-12-29T03:00:00.000Z`.
  - `rotuloPontos(15,10,false)` / `(15,10,true)`; `notaDeAjuda(2,'Não sei fazer essa parte')` → `"Pediu ajuda na etapa 2 (“Não sei fazer essa parte”) e depois terminou. Não muda nada nos pontos."`, `(2,null)`, `(null,null)` → `"Pediu ajuda e depois terminou. Não muda nada nos pontos."`; `resumoDoLote`.
- [ ] **Step 2:** `npx vitest run src/features/validar` → FAIL.
- [ ] **Step 3:** Implementar com `Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Sao_Paulo', ... })` (`formatToParts`) para obter dia/hora em SP; diferença de dias pela data civil, não por horas.
- [ ] **Step 4:** PASS. Commit `feat(web): formatadores do Validar (US-D03)`.

### Task 2: Fila de desfazer (5 s)

**Files:**
- Create: `apps/web/src/features/validar/domain/fila-desfazer.ts`, `fila-desfazer.test.ts`

**Interfaces:**
- Produces: `class FilaDesfazer<T> { constructor(enviar: (acao: T) => void | Promise<void>, ms = 5000, timer = { set: setTimeout, clear: clearTimeout }); agendar(acao: T): void; desfazer(): T | null; enviarAgora(): void; get pendente(): T | null }`.

- [ ] **Step 1:** Testes com `vi.useFakeTimers()`:
  - `agendar(a)` não chama `enviar` antes de 4999 ms; chama uma vez em 5000 ms; `pendente` volta a `null`.
  - `desfazer()` antes de 5000 ms devolve `a`, e `enviar` nunca é chamado (avançar 10 s).
  - `agendar(a)` e depois `agendar(b)` em 2 s: `enviar(a)` na hora; `enviar(b)` só em 7 s; cada um uma vez (Review Focus 3).
  - `enviarAgora()` envia a pendente uma vez e cancela o timer; sem pendente, não faz nada.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. Commit `feat(web): fila de desfazer de 5 segundos (US-D03)`.

### Task 3: Repositório e casos de uso

**Files:**
- Create: `apps/web/src/features/validar/domain/tipos.ts`, `domain/repositorio.ts`, `domain/validar.ts`, `domain/validar.test.ts`, `data/repositorio-supabase.ts`, `data/repositorio-servidor.ts`

**Interfaces:**
- Produces:
  - `type Faixa` (reusar o tipo de `@/features/guilda/domain/tipos` é proibido — módulo não importa outro; copiar `'6_8'|'9_10'|'11_13'|'14_18'` para `validar/domain/tipos.ts`).
  - `interface OcorrenciaEsperando { id; titulo; jogadorNome; faixa: Faixa; habilidade: { kid: string; teen: string } | null; confirmacao: 'guardiao'|'foto'|'audio'|'frase'; xp; moedas; autonomia: boolean; feitaEm: Date; frase: string | null; provaCaminho: string | null; provaExpirou: boolean; ajuda: { etapa: number | null; motivo: string | null } | null }`
  - `interface OcorrenciaValidada { id; titulo; jogadorNome; faixa; status: 'concluida' | 'devolvida'; quando: Date; porId: string; porNome: string; recadoAprovacao: string | null }`
  - `interface RepositorioValidar { esperando(guildaId: string): Promise<OcorrenciaEsperando[]>; validadasDesde(guildaId: string, desde: Date): Promise<OcorrenciaValidada[]>; linkDaProva(caminho: string): Promise<string | null>; aprovar(id: string, recado: string | null): Promise<void>; devolver(id: string, recado: string): Promise<void>; elogiar(id: string, recado: string): Promise<void> }` — os métodos de escrita lançam `ErroDoBanco` (`class ErroDoBanco extends Error`, mensagem = HINT em pt-BR, ou "Não foi possível salvar agora. Tente de novo.").
  - `carregarValidar(repo, guildaId, usuarioId, agora): Promise<{ fila: CartaoFila[]; validadas: CartaoValidada[] }>` com `CartaoFila = { id; titulo; jogador; kid: boolean; habilidade: string | null; quando: string; prova: 'Confirmação'|'Foto'|'Áudio'|'Frase'; pontos: string; frase: string | null; provaUrl: string | null; provaTipo: 'foto'|'audio'|null; provaExpirou: boolean; notaAjuda: string | null; selecionavel: boolean }` e `CartaoValidada = { id; titulo; jogador; kid; linha: string /* "Aprovada por você · 10:30" */; recado: string | null; podeElogiar: boolean }`.
  - `aprovarLote(repo, ids: string[]): Promise<string[]>` — devolve as mensagens de erro (vazio = tudo certo); continua depois de uma falha.
  - `validarRecado(texto: string, obrigatorio: boolean): string | null` — mensagem de erro ou `null` ("Escreva um recado de 2 a 280 letras." / "O recado pode ter até 280 letras.").

- [ ] **Step 1:** Testes com repositório falso:
  - fila: ordem por `feitaEm`; Theo (`11_13`) com habilidade `{kid:'Estudos',teen:'Intelecto'}` → `"Intelecto"`; Lia → nome kid (Review Focus 5); prova foto em uso → `provaUrl` do repositório e `provaTipo 'foto'`; `linkDaProva` devolvendo `null` → cartão sem URL, sem lançar (Review Focus 4); prova expirada → `provaUrl null`, `selecionavel false`; autonomia → `pontos "+20 XP"`; ajuda → `notaAjuda`.
  - validadas: `porId === usuarioId` → `"Aprovada por você · 10:30"`; outro → `"Aprovada por Carlos · 10:20"`; devolvida → `"Devolvida por você · 09:15"`; `podeElogiar` só para concluída sem recado; `validadasDesde` recebe `inicioDoDiaSP(agora)`; ordem mais recente primeiro.
  - `aprovarLote`: 3 ids, o 2º lança `ErroDoBanco('Essa missão já foi confirmada.')` → aprova 1 e 3, devolve `['Essa missão já foi confirmada.']` (Review Focus 2).
  - `validarRecado`: `' a '` obrigatório → erro; 281 letras → erro; `''` opcional → `null`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar domínio.
- [ ] **Step 4:** `repositorio-supabase.ts`:
  - `esperando`: `missoes_dia` `select('id,titulo,habilidade,confirmacao,xp,moedas,autonomia,feita_em,frase,prova_caminho,jogadores(nome,faixa_idade),pedidos_ajuda(etapa,motivo)')` com `guilda_id`, `status='aguardando'`, ordem `feita_em`; habilidades por um `select` de `habilidades` (código → kid/teen); `provaExpirou` via `rpc`-free: `.select('..., prova_expirou')` (função computada do PostgREST; conferir que aparece em `database.types.ts`, senão chamar `prova_expirou` por linha não — usar `confirmacao in (foto,audio) and prova_caminho is null`, registrar ruling).
  - `validadasDesde`: duas consultas (aprovadas com `aprovado_em >= desde`, devolvidas com `devolvido_em >= desde`) + nomes de `guardioes` por id; primeiro nome = `nome.split(' ')[0]`.
  - `linkDaProva`: `storage.from('provas').createSignedUrl(caminho, 600)`; erro → `null`.
  - escrita: `rpc(...)`; erro → `throw new ErroDoBanco(error.hint || 'Não foi possível salvar agora. Tente de novo.')`.
  - `repositorio-servidor.ts`: `repositorioValidar()` com `criarClienteServidor()` (`server-only`).
- [ ] **Step 5:** `npm test`, `npm run typecheck` → PASS. Commit `feat(web): leitura e ações do Validar (US-D03)`.

### Task 4: Componentes da tela

**Files:**
- Create em `apps/web/src/features/validar/presentation/`: `CartaoMissao.tsx`, `CartaoMissao.test.tsx`, `FormularioRecado.tsx`, `FormularioRecado.test.tsx`, `ValidadasHoje.tsx`, `ValidadasHoje.test.tsx`, `TelaValidar.tsx`, `TelaValidar.test.tsx`, `validar.module.css`

**Interfaces:**
- Consumes: `CartaoFila`, `CartaoValidada`, `FilaDesfazer`, `resumoDoLote`, `validarRecado`.
- Produces:
  - `<CartaoMissao cartao selecionado onSelecionar onAprovar(recado|null) onDevolver(recado) />` — botões "Aprovar" e "Devolver com recado" abrem `FormularioRecado` no próprio cartão.
  - `<FormularioRecado modo="aprovar"|"devolver"|"elogiar" sugestoes? onEnviar(texto) onCancelar />` — rótulos: aprovar "Recado de parabéns (opcional)" + botão "Aprovar"; devolver "Recado para o jogador" + "Devolver"; elogiar "Recado de parabéns" + sugestões como botões que preenchem o campo, "Agora não" e "Enviar recado".
  - `<ValidadasHoje cartoes guildaId onElogiar(id, recado) />` — `<details>` com `<summary>` "Validadas hoje (n)".
  - `type AcoesValidar = { aprovar(id, recado|null): Promise<string|null>; aprovarLote(ids): Promise<string[]>; devolver(id, recado): Promise<string|null>; elogiar(id, recado): Promise<string|null> }` (retornam mensagem de erro).
  - `<TelaValidar guildaId fila validadas acoes />` (cliente).

- [ ] **Step 1: testes** (jest-axe em todos):
  - `CartaoMissao`: mostra jogador, "Foto · hoje, 10:12", título, pontos, `<img>` com alt "Foto enviada por Lia: Arrumar a cama" e o aviso da foto; frase entre aspas; prova expirada mostra o texto exato e não tem caixa "Selecionar"; nota de ajuda; "Devolver com recado" → enviar vazio mostra "Escreva um recado de 2 a 280 letras." e não chama `onDevolver`; com texto chama `onDevolver('Faltou o travesseiro')`; "Aprovar" → "Aprovar" sem recado chama `onAprovar(null)`.
  - `ValidadasHoje`: summary "Validadas hoje (2)"; linha "Aprovada por você · 10:30"; com recado mostra "Recado enviado: “Arrasou na caminhada!” Theo vê em Conquistas."; "Elogiar" só em `podeElogiar`; clicar sugestão "Mandou muito bem!" preenche e "Enviar recado" chama `onElogiar(id,'Mandou muito bem!')`; link "Ver histórico completo ›" para `/g/souza/acompanhamento`.
  - `TelaValidar` com `vi.useFakeTimers({ shouldAdvanceTime: true })` e ações falsas:
    - aprovar um cartão → some da fila, aviso `role="status"` "Missão aprovada" com botão "Desfazer"; `acoes.aprovar` não chamado antes de 5 s, chamado em 5 s;
    - "Desfazer" → cartão volta, `acoes.aprovar` nunca chamado;
    - selecionar 2 de Lia e 1 de Theo → botão "Aprovar selecionadas (Lia 2, Theo 1)"; em 5 s `acoes.aprovarLote` com os 3 ids; aviso "3 missões aprovadas";
    - "Selecionar todas" ignora prova expirada;
    - erro devolvido pela ação aparece em `role="alert"`;
    - fila e validadas vazias → "Nada para validar ainda" e link "Criar a primeira missão ›" para `/g/souza/missoes`;
    - desmontar com ação pendente chama a ação na hora.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (`useRouter().refresh()` depois de cada envio; `FilaDesfazer` num `useRef`; `useEffect` cleanup chama `enviarAgora`). **Step 4:** PASS, typecheck. Commit `feat(web): tela do Validar com desfazer e lote (US-D03)`.

### Task 5: Página, Server Actions e fluxo ponta a ponta

**Files:**
- Create: `apps/web/src/features/validar/presentation/acoes.ts`, `apps/web/src/app/g/[guildaId]/validar/page.tsx`, `apps/web/e2e/validar.spec.ts`
- Modify: `apps/web/e2e/entrar.spec.ts` só se o seletor de cabeçalho mudar

**Interfaces:**
- Consumes: `repositorioValidar`, `carregarValidar`, `aprovarLote`, `TelaValidar`.
- Produces: Server Actions `aprovarAction(id, recado)`, `aprovarLoteAction(ids)`, `devolverAction(id, recado)`, `elogiarAction(id, recado)` — retornam `string | null` / `string[]`, chamam `revalidatePath('/g/[guildaId]', 'layout')`.

- [ ] **Step 1:** `page.tsx`: `params.guildaId`, usuário de `supabase.auth.getUser()`, `carregarValidar(repo, guildaId, user.id, new Date())`, título "Validar" + subtítulo da spec, `<TelaValidar …/>`.
- [ ] **Step 2: e2e** `validar.spec.ts` (seed recém-resetado; Ana):
  - abre Validar pelo menu; vê "Arrumar a cama" (Lia, foto com `<img>` carregada — `naturalWidth > 0`), "Ler 10 páginas" (frase), "Estudar matemática 30 min" (Theo) e "Guardar os brinquedos";
  - "Devolver com recado" em "Ler 10 páginas" sem texto → erro; com "Conta um pouco mais da história" → "Missão devolvida" → espera 6 s → recarrega → não está na fila; em "Validadas hoje" aparece "Devolvida por você";
  - aprovar "Guardar os brinquedos" → "Desfazer" → continua na fila após recarregar;
  - aprovar de novo → espera 6 s → contador do menu diminui e aparece em "Validadas hoje" com "Elogiar"; elogia com "Mandou muito bem!" → "Recado enviado".
- [ ] **Step 3:** Rodar o e2e numa worktree em `:3001` (Global Constraints) → PASS; `npm test`, `typecheck`, `eslint`, build na worktree → sem erros.
- [ ] **Step 4:** Commit `feat(web): página do Validar e fluxo ponta a ponta (US-D03)`.

## Verificação final

- `npm test && npm run typecheck && npx eslint .` em `apps/web`; build e e2e (todos os specs) numa worktree na porta 3001.
- `git grep -n -E '#[0-9a-fA-F]{3,6}\b' -- 'apps/web/src/**/*.tsx' 'apps/web/src/**/*.module.css'` → nada.
- `npx supabase test db` continua passando (banco intocado).

# Design: missões de ponta a ponta no banco (US-B03, parte 1)

Data: 19 de dezembro de 2026 · Frente: Dev 1 (backend) · Fase 2 do documento de requisitos

## 1. Intenção e porquê

A Fase 2 do Ludomus termina quando **uma missão é criada no painel web, feita no app, aprovada, e as moedas entram**.
Este trabalho entrega a parte do banco desse ciclo, para destravar o Dev 2 (Meu dia, Terminei) e o Dev 5 (Missões, Validar)
sem esperar o login do jogador por QR e PIN (US-B07).

Regras do produto que valem para tudo aqui (CLAUDE.md):
- Nada é tirado do jogador: sem castigo, sem X em dia vazio, devolver não tira nada, apagar missão não tira o que já ganhou.
- Regras do jogo ficam no banco (funções chamadas por RPC). App e web **nunca calculam pontos**.
- Moedas são um extrato de lançamentos, nunca um saldo solto. O saldo nunca fica negativo.
- Datas em `timestamptz`; o "dia" segue `America/Sao_Paulo`, numa constante única.

Referência visual: canvas do protótipo, telas **Missões** (painel) e **Conquistas** (app até 10).

## 2. Objetivos

1. Guardião cadastra, edita e remove missões de um ou mais jogadores da guilda.
2. As ocorrências da semana (segunda a domingo) existem no banco para cada jogador, geradas por uma função idempotente.
3. O jogador vê só as próprias ocorrências e marca como feita.
4. Missão "conta na hora" lança XP e moedas na hora; as outras vão para a fila de confirmação.
5. Guardião aprova (idempotente; o histórico mostra quem aprovou) ou devolve com recado (sem tirar nada).
6. Extrato de moedas e XP por habilidade como lançamentos, com saldo e totais calculados no banco.
7. Seed com as missões do protótipo para Lia e Theo, com a semana atual gerada.
8. Testes pgTAP para cada regra, escritos antes do SQL (TDD).

## 3. Fora do escopo (próximas etapas)

- Tipos "Eu escolho (1 de 3)" e "Eu escolho a ordem" (US-J10, US-D02).
- Execução guiada por etapas e temporizador (US-J09). As etapas e o tempo já são **guardados** aqui.
- Autonomia (dá XP e não dá moedas).
- Estrela do dia, desfazer aprovação, corrigir engano.
- Upload de foto e áudio de prova e apagamento no Storage (US-B06). A frase escrita entra aqui.
- Chefe da semana e baú (US-B04). A relação chefe × habilidade fica para essa história.
- Agendamento do Cron. Aqui só existe a função que a rotina de domingo vai chamar.
- Login do jogador (US-B07). Aqui só se define o formato da sessão do jogador (seção 5).
- Histórico geral da guilda (US-W07).

## 4. Anti-objetivos

- Qualquer caminho que tire moedas ou XP nesta etapa.
- Qualquer cálculo de pontos no cliente ou regra que dependa da hora do celular.
- Ocorrências duplicadas ao rodar a geração de novo.
- Editar uma missão mudar o que já foi feito, aprovado ou devolvido.

## 5. Restrições e decisões já tomadas

### 5.1 Abordagem escolhida (A): cadastro + ocorrências da semana

Consideradas:

| Abordagem | Como funciona | Por que sim / não |
|---|---|---|
| **A. Cadastro + ocorrências da semana (escolhida)** | `missoes` guarda a regra; `missoes_dia` tem uma linha por jogador e dia, gerada para a semana | Atende sem gambiarra "editar vale daqui pra frente", vida do chefe definida na segunda, remover baixa a vida, acompanhamento da semana inteira. Custo: uma função de geração idempotente. |
| B. Só cadastro + registro de conclusões | Lista do dia calculada a partir da regra | Editar muda o passado calculado; estrela, chefe e "para depois" viram cálculos frágeis. |
| C. Ocorrências geradas dia a dia | Rotina diária ou primeira abertura | O chefe e o acompanhamento precisam da semana inteira na segunda. |

### 5.2 Habilidades

Três habilidades fixas, com nome por versão do app (protótipo, tela Missões):

| Código | Até 10 (kid) | 11+ (teen) |
|---|---|---|
| `cuidado` | Cuidado | Vigor |
| `organizacao` | Organização | Ordem |
| `estudos` | Estudos | Intelecto |

Ficam numa tabela de referência `habilidades` (código, nome_kid, nome_teen, ordem), legível por qualquer usuário logado,
para app e web mostrarem os mesmos nomes.

### 5.3 Sessão do jogador (formato, sem o login)

O jogador entra como um usuário do Auth com `app_metadata = {"tipo": "jogador", "jogador_id": "<uuid>"}`.
O gatilho existente `criar_perfil_guardiao` já não cria perfil de Guardião para esse tipo.
A US-B07 vai emitir essa sessão pela Edge Function; até lá os testes simulam o JWT.
Função auxiliar `meu_jogador_id()`: devolve o `jogador_id` do JWT **só se** `tipo = 'jogador'` e o jogador existir.

### 5.4 Valores do formulário (protótipo)

- Dificuldade e XP: fácil 10, média 15, difícil 20, desafio 25.
- Confirmação (uma escolha só): `na_hora` (conta na hora), `guardiao` (Guardião confirma, sem anexo), `foto`, `frase`, `audio`.
- Período: manhã, tarde, noite; horário opcional.
- Repetição: só uma vez, todo dia, dias da semana (0 = domingo … 6 = sábado, como o protótipo).
- Moedas: número inteiro ≥ 0, padrão 5.
- Etapas: até 6 textos; tempo estimado em minutos (opcional).
- Ícone: chave de texto do conjunto do protótipo (bed, tooth, book, plant, box, bag, calc, run).
- Para quem: um ou mais jogadores da guilda.

## 6. Modelo de dados

Todas as tabelas de jogo têm `guilda_id` e RLS desde a migration que as cria.

### 6.1 `missoes` (o cadastro)

| Coluna | Tipo | Regra |
|---|---|---|
| id | uuid PK | |
| guilda_id | uuid → guildas | |
| titulo | text | 1 a 60 caracteres |
| icone | text | 1 a 30 caracteres |
| habilidade | text → habilidades.codigo | padrão `cuidado` |
| dificuldade | enum | padrão `facil` |
| moedas | int | 0 a 1000, padrão 5 |
| confirmacao | enum | padrão `na_hora` |
| periodo | enum | obrigatório |
| horario | time | opcional |
| repeticao | enum `uma_vez` / `todo_dia` / `dias_semana` | |
| dias_semana | smallint[] | obrigatório e não vazio só em `dias_semana`; valores 0–6 |
| data_unica | date | obrigatório só em `uma_vez` |
| etapas | text[] | até 6, cada uma 1 a 80 caracteres |
| minutos | int | opcional, 1 a 240 |
| removida_em | timestamptz | nulo = ativa |
| criado_por, criado_em, atualizado_por, atualizado_em | | |

### 6.2 `missoes_jogadores` ("para quem")

`(missao_id, jogador_id)` PK, `guilda_id`. O jogador precisa ser da mesma guilda da missão.

### 6.3 `missoes_dia` (ocorrências)

| Coluna | Tipo | Regra |
|---|---|---|
| id | uuid PK | |
| guilda_id, missao_id, jogador_id | | |
| data | date | dia em São Paulo |
| titulo, icone, habilidade, periodo, horario, confirmacao | cópia da missão | o histórico mostra o que valia naquele dia |
| xp, moedas | int | cópia, calculada pelo banco na geração |
| status | enum `pendente` / `aguardando` / `devolvida` / `concluida` | |
| frase | text | até 280 caracteres, só em confirmação `frase` |
| feita_em | timestamptz | última vez que o jogador marcou |
| aprovado_por, aprovado_em | | nulo em missão que conta na hora |
| devolvido_por, devolvido_em, recado_devolucao | | último devolver |
| recado_aprovacao | text | opcional, até 280 |

Única por `(missao_id, jogador_id, data)`. "Para depois" **não é um estado guardado**: é `pendente` com `data < hoje`.

**"Para depois" não tem prazo (decisão do Guardião-produto, 19/12):** uma ocorrência pendente de qualquer dia passado
pode ser concluída a qualquer momento, com os valores copiados naquele dia. Exceções na seção 7.

### 6.4 `lancamentos_moedas` (extrato)

`id, guilda_id, jogador_id, valor (int ≠ 0), tipo (enum, nesta etapa só 'missao'), ocorrencia_id, criado_por, criado_em`.
Única por `ocorrencia_id` quando `tipo = 'missao'`: garante crédito uma vez só, mesmo com aprovação dupla ou concorrente.
Nesta etapa `valor > 0` sempre; missão com 0 moedas não gera lançamento.

### 6.5 `lancamentos_xp`

`id, guilda_id, jogador_id, habilidade, xp (int > 0), ocorrencia_id (única), criado_em`.

### 6.6 `semanas_geradas` (controle da geração)

`semana date PK` (segunda-feira), `gerada_em`. Marca até onde a geração já foi, para criar e editar missão saberem
até que domingo gerar (seção 7.2). Tabela de controle sem dado de família: sem leitura para clientes.

### 6.7 Leituras calculadas no banco

- `saldo_moedas(jogador_id)`: soma dos lançamentos.
- `xp_por_habilidade`: view com jogador, habilidade e XP total (as 3 habilidades aparecem mesmo com 0).
- Nível e título por habilidade ficam para a etapa de herói e conquistas (US-J08), porque as faixas de XP por nível
  ainda não estão definidas.

## 7. Regras e funções (RPC)

Todas `security definer`, `search_path = ''`, erros `P0001` com chave estável na mensagem e texto em `HINT`,
como nas RPCs de convites.

### 7.1 Datas
- `hoje_sp()`: data atual em `America/Sao_Paulo` (constante única do fuso).
- `inicio_semana(data)`: segunda-feira da semana da data.

### 7.2 Geração (`gerar_ocorrencias`)
- Interna (sem execute para clientes). Recebe a missão e um intervalo de datas.
- Para cada jogador da missão e cada data do intervalo que casa com a regra, insere a ocorrência com cópia dos campos
  e `xp` pela dificuldade. `on conflict do nothing`: rodar de novo não duplica.
- Nunca gera datas antes de hoje, salvo pelo caminho interno usado só no seed (parâmetro interno, sem execute para clientes).
- **Até onde gerar:** do dia de hoje até o domingo da **última semana já gerada** (`semanas_geradas`), nunca antes do
  domingo atual. Assim, criar ou editar uma missão no domingo à noite, depois que a rotina já gerou a semana seguinte,
  também cobre a semana seguinte.
- `gerar_semana(segunda)`: gera a semana para todas as missões ativas. É a função que a rotina de domingo 23h59 vai chamar
  para a semana seguinte; idempotente. Execução só para `service_role`.

### 7.3 Guardião
- `salvar_missao(...)`: cria (id nulo) ou edita. Valida campos (seção 6.1) e que todos os jogadores são da guilda.
  - Criar: insere a missão e os jogadores e gera de hoje até domingo.
  - Editar: atualiza a missão; apaga as ocorrências **pendentes** de hoje em diante dessa missão
    (de todos os jogadores, inclusive os que saíram da lista) e gera de novo (mesma janela da seção 7.2).
    Pendentes de dias passados ficam com os valores antigos e continuam podendo ser concluídas,
    inclusive as de um jogador que saiu da lista.
    Ocorrências aguardando, devolvidas ou concluídas não mudam. Vale a última edição; `atualizado_por` registra quem.
  - Devolve o id da missão.
- `remover_missao(id)`: marca `removida_em`; apaga as ocorrências pendentes de hoje em diante. As pendentes de dias
  passados ficam no histórico mas **deixam de poder ser concluídas** ("a missão sai do app a partir de agora").
  Concluídas, aguardando, devolvidas e lançamentos ficam: nada é tirado.
- `aprovar_missao(ocorrencia, recado opcional)`:
  - `aguardando` → `concluida`, grava quem e quando, lança XP e moedas.
  - Já `concluida`: não faz nada e não dá erro (aprovar duas vezes conta uma vez). Devolve quem aprovou.
  - Outros estados: `missao_nao_aguardando`.
- `devolver_missao(ocorrencia, recado obrigatório)`: `aguardando` → `devolvida`. Não lança nada.

### 7.4 Jogador
- `concluir_missao(ocorrencia, frase opcional)`: só o próprio jogador (`meu_jogador_id()`).
  - Só ocorrências com `data <= hoje_sp()`, sem limite para trás, em estado `pendente` ou `devolvida`.
  - Não conclui ocorrência de missão removida (`missao_removida`).
  - Confirmação `frase` exige frase (1 a 280).
  - `na_hora` → `concluida` e lança XP e moedas.
  - Outras → `aguardando`.
  - Foto e áudio: nesta etapa vão para `aguardando` sem anexo; o anexo entra na US-B06.

### 7.5 Lançamentos
- Uma função interna lança XP e moedas de uma ocorrência. Os índices únicos por ocorrência garantem crédito único.

## 8. Segurança (RLS)

- Guardião (`eh_guardiao(guilda_id)`): lê tudo da guilda; altera **só** por RPC (sem insert/update/delete direto).
- Jogador (`meu_jogador_id()`): lê só as próprias ocorrências, lançamentos, XP, o próprio cadastro em `jogadores`,
  e as missões ligadas a ele. Nunca lê dados de outro jogador, nem da mesma guilda.
- Jogador também lê **nome e papel dos Guardiões da própria guilda** (`guardioes` e `guardioes_guildas`), para o app
  mostrar quem aprovou ou devolveu (o protótipo mostra o papel: "Recado da Mãe").
- `habilidades`: leitura para qualquer usuário logado.
- `anon`: nada.

## 9. Seed (US-B10)

Missões do protótipo, com valores da tela Missões:
- Lia: Escovar os dentes (cuidado, todo dia, manhã, na hora, fácil, 5), Arrumar a cama (organização, seg a sex, manhã,
  foto, média, 10, 3 etapas), Guardar os brinquedos (organização, todo dia, noite, Guardião confirma, média, 10).
- Theo: Estudar matemática 30 min (estudos, seg a sex, tarde 15:00, foto, desafio, 20), Organizar a mochila
  (organização, dom a qui, manhã, na hora, fácil, 5), Ler 10 páginas (estudos, todo dia, noite, frase, média, 10).
- As duas missões "Eu escolho" do protótipo ficam fora até esse tipo existir.
- A semana atual é gerada a partir de **segunda-feira** (não de hoje) para a demo ter a semana inteira;
  o seed chama a geração com esse intervalo.
- Login provisório de jogador para Lia e Theo: `lia@souza.example` e `theo@souza.example`, senha `ludomus-dev`,
  com `app_metadata = {"tipo": "jogador", "jogador_id": ...}`. Vale até a US-B07 trocar pelo QR e PIN; o Dev 2 usa
  isso no login provisório do app.
- A semana do seed traz também ocorrências já **concluídas** (com lançamentos), **aguardando** e **devolvidas**, criadas
  pelas próprias RPCs com a sessão simulada, para Validar, Extrato e Conquistas terem dados na demo.

## 10. Testes pgTAP (escritos antes do SQL)

- Geração: regra de cada repetição; idempotência; não gera passado; jogador de outra guilda recusado.
- Editar: pendentes futuras mudam; concluídas, aguardando e devolvidas não; jogador removido perde as pendentes futuras.
- Remover: pendentes futuras somem; concluídas e lançamentos ficam.
- Concluir: só o próprio jogador; não conclui dia futuro; na hora lança XP e moedas; com confirmação vai para aguardando;
  frase obrigatória.
- Aprovar: lança uma vez; segunda aprovação não lança de novo; mostra quem aprovou; Guardião de outra guilda não aprova.
- Devolver: recado obrigatório; não lança nada; devolvida pode ser feita de novo.
- RLS: jogador não vê outro jogador; Guardião de outra guilda não vê nada; anon nada; insert direto bloqueado.
- Extrato: saldo é a soma; nenhum lançamento negativo.

## 11. Decisões da revisão do design (19/12)

| Ponto | Decisão | De quem |
|---|---|---|
| Prazo do "para depois" | Sem prazo | Usuário |
| Pendente passada de missão removida | Não pode mais ser concluída; o ganho fica | Proposta aceita |
| Pendente passada depois de editar | Mantém valores antigos e pode ser concluída | Claude |
| Janela de geração ao criar/editar | Até a última semana gerada (`semanas_geradas`) | Claude |
| Jogador vê quem aprovou | Lê nome e papel dos Guardiões da guilda | Claude |
| Login provisório dos jogadores do seed | E-mail e senha de exemplo com `app_metadata` de jogador | Claude |
| Seed com estados variados | Sim, pelas RPCs | Claude |
| Aprovação automática no domingo (citada no documento) | Não existe: missão esperando só sai da fila pelo Guardião | Equipe (21/12) |
| Permissões no remoto | Tudo explícito; `service_role` com acesso às tabelas e às funções do servidor | William (21/12) |

**Para a história da estrela do dia:** com o "para depois" sem prazo, falta decidir se uma ocorrência antiga concluída
hoje conta para a estrela do dia dela ou de hoje. Não afeta esta etapa.

## 12. O que fica para quem constrói

- Nomes exatos de enums, índices e funções auxiliares internas.
- Se `saldo_moedas` é função ou view (desde que o cliente não some nada).
- Organização em uma ou mais migrations e arquivos de teste.
- Mensagens de HINT.

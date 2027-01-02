# Ludomus: divisão da equipe, histórias de usuário e arquitetura

> Cópia em Markdown do doc da equipe, gerada a partir do Claude Doc. Os diagramas aparecem completos no PDF desta mesma pasta. Não edite aqui: as mudanças vão no doc e esta cópia é gerada de novo.

16 de dez. de 2026 · @Queity

## Sobre o Ludomus

**Princípio do produto:** nada é tirado da criança. Sem castigo, sem sorteio, sem ranking e sem sequência que zera. A recompensa vem do domínio das habilidades, não da quantidade de missões.

**Bases teóricas**

- Montessori: autonomia, uma coisa por vez e o ambiente preparado (Meu dia em destaque, missão passo a passo, Eu escolho).
- Disciplina Positiva: consequências lógicas no lugar de castigo; os 4 critérios dos combinados (relacionado, respeitoso, razoável e útil) vêm de Jane Nelsen.
- Teoria da Autodeterminação: autonomia (sugerir missões, escolher a ordem), competência (habilidades, níveis e o chefe da semana) e pertencimento (guilda e recados dos Guardiões).

### Matriz de rastreabilidade

| Requisito | Histórias | Telas | Teste |
| --- | --- | --- | --- |
| Cadastro e login do Guardião, guilda e jogadores | US-W03, US-W04, US-W06, US-B01, US-B02 | Entrar, Criar conta, Sua guilda, Jogadores | Playwright do cadastro; pgTAP do RLS por guilda |
| Login do jogador e celular conectado | US-B07, US-E02, US-E03, US-E04 | Castelo, Quem vai jogar, Senha de figuras, PIN, QR | Edge Function testada; integration\_test do login |
| Cadastro de missões | US-D02 | Missões (web) | Playwright: criar missão |
| Meu dia, missão passo a passo e concluir | US-J01, US-J02, US-J03, US-J09 | Meu dia, Missão passo a passo, Prova, Missão feita | integration\_test; golden dos componentes |
| Confirmação e semana | US-D03, US-D08, US-E06, US-B03, US-B13 | Validar, Acompanhamento, Área do Guardião | pgTAP da aprovação; Playwright: concluir → aprovar |
| Moedas e loja | US-J07, US-D07, US-B05 | Loja, Minhas moedas, Loja de recompensas | pgTAP do extrato; Playwright: trocar |
| Progresso, habilidades e conquistas | US-J06, US-J08 | Herói, Conquistas | pgTAP de XP e níveis |
| Acessibilidade | US-W08, US-E07, US-B14 | Acessibilidade, Meu dia acessível | jest-axe; VoiceOver e TalkBack |
| Agenda, alertas e vários Guardiões | US-D05, US-D04, US-B08, US-W07 | Agenda escolar, Alertas, Guardiões | Playwright; Realtime entre dois navegadores |
| Diferenciais: chefe, autonomia, combinados, foco e ajuda | US-B04, US-D06, US-J09, US-J10 | Chefes, Combinados, Modo foco, Preciso de ajuda | pgTAP do chefe e da autonomia |
| Privacidade (LGPD) | US-B06, US-B09, US-B12, US-W09 | Excluir jogador, Excluir conta, Minha conta | pgTAP: arquivo apagado na validação |

## Divisão da equipe

Cinco frentes, uma por pessoa: backend, duas no app Flutter e duas no painel web. Cada frente entrega telas inteiras, do layout à chamada ao Supabase, para ninguém ficar esperando outra pessoa terminar só a “parte visual”.

| Frente | Responsável | O que entrega | Depende de |
| --- | --- | --- | --- |
| Dev 1 · Backend | William e Queity | Banco no Supabase, segurança por guilda (RLS), regras do jogo em funções, fotos e áudios, login do jogador, tempo real | Ninguém: começa primeiro e destrava os outros |
| Dev 2 · App do jogador | Queity | Base do projeto Flutter, tema e componentes, Meu dia, missões, provas, herói, chefe, loja, conquistas, ideias, combinados, tarefa guiada e foco, sem internet | Dev 1 (tabelas e funções de missão) |
| Dev 3 · App: entrada e Área do Guardião | a definir | Castelo, Quem vai jogar, senha e PIN, conectar celular, Área do Guardião, preferências aplicadas, tour | Dev 1 (login do jogador e do Guardião), Dev 2 (base, tema e componentes) |
| Dev 4 · Web: conta, guilda e jogadores | a definir | Base do projeto web, menu e seletor de guilda, boas-vindas, entrar e cadastro, criar guilda e convites, jogadores, Guardiões, acessibilidade, Minha conta, excluir e sair | Dev 1 (auth, guildas, convites) |
| Dev 5 · Web: dia a dia | a definir | Visão geral, missões, validar, alertas, agenda escolar, combinados, loja de recompensas, acompanhamento | Dev 4 (layout do painel), Dev 1 (funções de aprovação) |

Dev 2 tem a frente mais pesada e também monta a base do app. Todas as telas do jogador (US-J) são da Dev 2, inclusive Conquistas, Meu diário e Minhas ideias; o Dev 3 faz só a entrada e a Área do Guardião (US-E).

Combinados para não travar:

- Na primeira semana, Dev 1 entrega o banco com dados de exemplo (Guilda Souza, Lia e Theo) e os tipos gerados; até lá, os apps usam dados falsos com o mesmo formato.
- Dev 2 e Dev 4 montam a base de cada projeto (pastas, tema, rotas, cliente do Supabase) antes de os outros começarem as telas.
- Toda regra do jogo fica numa função do banco. App e web só chamam a função, nunca recalculam.

## Ordem de entrega

O trabalho anda em quatro fases, e cada uma termina com algo que dá para mostrar funcionando. As datas de cada fase ficam para a equipe definir pelo prazo do hackathon.

*Diagram: Cada fase termina com algo que funciona de ponta a ponta (ordem de entrega · 4 fases, cada uma com o critério de pronto)*

Fase 1 · Base · Dev 1: banco, RLS por guilda, dados de exemplo e tipos gerados · Dev 3 e Dev 4: projetos Flutter e web com tema, rotas, menu e login do Guardião · Dev 2 e Dev 5: telas com dados falsos no formato combinado com o Dev 1\
Pronto quando: o Guardião entra no painel e vê a Guilda Souza com Lia e Theo\
Fase 2 · Uma missão de ponta a ponta · Web: Dev 5 cadastra missão e faz Validar; Dev 4 conecta o celular por QR code · App: Dev 3 faz castelo, perfis e senha; Dev 2 faz Meu dia, Terminei e prova com foto · Dev 1: funções de marcar feita, aprovar, devolver e apagar a foto\
Pronto quando: missão criada no web, feita no app, aprovada, e as moedas entram\
Fase 3 · Cobrir o briefing · Chefe e baú, loja e pedidos, herói, alertas em tempo real, convites e seletor de guilda · Área do Guardião no celular: alertas, pedidos de ajuda e confirmar em lote · Agenda escolar, combinados, acompanhamento, conquistas e minhas ideias\
Pronto quando: a cobertura mínima do briefing funciona no web e no celular\
Fase 4 · Polir e apresentar · Sem internet, falha no envio, preferências de acessibilidade e tour do primeiro acesso · Excluir dados e sair da guilda, página de boas-vindas e estados vazios · Revisão pela definição de pronto e ensaio da demo com os dados de exemplo\
Pronto quando: demo ensaiada do cadastro à recompensa, sem dado falso na tela

A fase 2 é a mais importante: um único ciclo de missão funcionando cedo mostra se banco, app e web conversam antes de crescer o resto.

## Arquitetura

Baseada no documento de arquitetura da equipe (18 de dez), ajustada às regras deste doc. Atende aos três requisitos da pós: Clean Architecture, modularização e componentização.

### Stack

| Camada | Tecnologia | Papel |
| --- | --- | --- |
| App | Flutter (Dart) | App do jogador e Área do Guardião no celular |
| Web | Next.js (TypeScript) | Painel do Guardião. O jogador usa só o app |
| Backend | Supabase | Postgres com RLS por guilda, Auth, Storage, Realtime, Edge Functions e Cron |

### Decisão central: regras do jogo no backend

- As regras ficam no Supabase, em funções SQL chamadas por RPC, ou em Edge Functions quando forem mais complexas: concluir missão, aprovar, devolver com recado, pedir ajuda, estrela do dia, chefe e baú, extrato, autonomia, combinados, troca e cancelamento na loja.
- App e web não calculam pontos. No cliente ficam só validação de formulário, estado da tela e preferências visuais.
- Por quê: uma fonte da verdade para app e web, e o jogador não consegue se dar moedas mexendo no app.
- Extrato é feito de lançamentos, nunca de um saldo solto. Nada é tirado do jogador: o único lançamento negativo é a troca na loja, e o saldo nunca fica negativo.
- Rotinas no Supabase Cron, sempre no horário de Brasília e idempotentes: diária às 7h (avisos da agenda, lembretes, provas vencidas e limpeza de arquivos) e semanal no domingo às 23h59 (fechamento da semana).

### Clean Architecture nos clientes

- Cada funcionalidade tem três camadas: apresentação (telas, componentes e estado), domínio (entidades, casos de uso e interfaces dos repositórios) e dados (implementação dos repositórios, chamadas RPC, Storage, Realtime e modelos).
- Regra de dependência: apresentação → domínio ← dados. O domínio não conhece Flutter, Next.js nem Supabase; a camada de dados implementa as interfaces que o domínio define, e a injeção de dependência liga as duas pontas.
- Fluxo: a tela chama um caso de uso, o caso de uso chama a interface do repositório e a implementação chama a RPC. Assim os casos de uso são testados com um repositório falso.
- Flutter: Riverpod para estado e injeção (Bloc só se o grupo já dominar; decidir antes da fase 1) e modelos com freezed.
- Next.js: App Router, Server Components para leitura, TanStack Query no cliente e tipos gerados com supabase gen types.

### Camadas e repositório

Os dois clientes têm as mesmas três camadas e terminam no mesmo lugar: as funções de regra do Supabase.

*Diagram: Os apps só chamam as regras; quem decide é o Supabase (arquitetura do Ludomus · 2 clientes, 1 backend)*

design-tokens: tema do Flutter e CSS do Next.js\
App · Flutter · Apresentação: telas e componentes · Domínio: casos de uso e interfaces · Dados: repositórios chamam as RPCs\
Web · Next.js · Apresentação: páginas e componentes · Domínio: casos de uso e interfaces · Dados: repositórios chamam as RPCs\
RPC + Realtime\
RPC + Realtime\
Supabase · Regras (RPC) · estrela, chefe, · moedas, autonomia · Postgres + RLS · uma guilda não · vê a outra · Auth + Edge Fn. · Guardião: e-mail · jogador: PIN e QR · Realtime + Cron · fila de confirmação · rotinas 7h e domingo

A apresentação nunca calcula pontos: chama um caso de uso, que usa a interface do repositório; a implementação na camada de dados chama a RPC. Os tokens de design dão o mesmo visual aos dois clientes.

Estrutura do repositório (monorepo):

```
ludomus/
  apps/
    mobile/          Flutter: app do jogador + Área do Guardião
      lib/core/        cliente Supabase, sessão, fila offline, fuso, rotas, ui/
      lib/features/    um módulo por funcionalidade (presentation, domain, data)
    web/             Next.js: Painel do Guardião
      src/core/        cliente Supabase, sessão, rotas, components/ui
      src/features/    um módulo por funcionalidade (presentation, domain, data)
  supabase/
    migrations/      esquema do banco, RLS, funções das regras
    functions/       Edge Functions: login por PIN, conexão por QR, rotinas do Cron
    tests/           testes das regras em SQL (pgTAP)
    seed.sql         guilda de exemplo (Guilda Souza: Lia e Theo)
  packages/
    design-tokens/   cores, fontes, espaçamentos e temas em JSON
  docs/              requisitos, arquitetura, decisões (ADRs)
```

### Modularização

- Monorepo: apps/mobile, apps/web, supabase (migrations, functions, tests com pgTAP e seed com a Guilda Souza, Lia e Theo), packages/design-tokens e docs (requisitos, arquitetura e ADRs).
- Dentro de cada app, um módulo por funcionalidade (feature-first), cada um com as suas três camadas: Flutter em lib/features/\<módulo>/ e Next.js em src/features/\<módulo>/.
- Módulos do app: entrada e perfis, meu\_dia, missao\_guiada, heroi, loja, conquistas, ideias, combinados, novidades e area\_guardiao. Módulos do web: visao\_geral, validar, alertas, acompanhamento, missoes, combinados, agenda, loja, jogadores, acessibilidade, guardioes e conta.
- Módulo core em cada app: cliente Supabase, sessão, erros, fila offline das missões, fuso de Brasília e rotas.
- Um módulo não importa outro diretamente; o que é comum sobe para o core ou para os componentes. Isso casa com a divisão da equipe: cada dev é dono dos seus módulos.

### Componentização

- Tokens de design num JSON único em packages/design-tokens (cores com nome de uso, fontes — Nunito, Atkinson Hyperlegible para leitura facilitada e Lexend para dislexia —, os 4 tamanhos de letra, espaçamentos e os temas claro, escuro e alto contraste claro e escuro), que gera o ThemeData do Flutter e as variáveis CSS do Next.js, por exemplo com Style Dictionary.
- Contraste: texto sobre cor sempre com 4,5:1 ou mais. Botão e etiqueta com texto usam a cor de ação (`action` nos tokens: verde #38842a no Faísca, roxo #6a52c4 no Brasa, vermelho #b3403a); o verde #5bb34a e o vermelho #e05a3a ficam para barras, ícones e fundos sem texto.
- Nas telas, toda cor, tamanho de letra, raio e espaço vem dos tokens, nunca de um valor fixo. Heróis, moeda, estrela e baú são arquivos SVG (como no protótipo), não montados com tokens.
- Biblioteca de componentes em cada app, feita antes das telas: card de missão, barra da estrela do dia, card do chefe, card vazio, folha de baixo, confirmação, sino de Novidades, etiqueta de status, item da loja, linha do extrato e teclado de PIN. Cada componente tem os estados normal, foco, desabilitado, carregando, erro e sucesso, quando fizer sentido.
- Uma tela, vários estados: o Meu dia é um componente só com estados (normal, esperando ajuda, dia livre, chefe derrotado, semana de descanso), e não uma cópia por estado como no protótipo. As versões até 10 e 11+ usam os mesmos componentes, com tema e textos diferentes.
- Textos montados com o nome do jogador usam “de” + nome, sem artigo e sem “dela/dele”, porque o sistema não guarda o gênero (“Celular de Lia”, “Lia entra com a senha de figuras”).

### Autenticação e segurança

- Guardião: Supabase Auth com e-mail e senha; outros Guardiões entram por convite com link ou código.
- Jogador: uma Edge Function. O celular conectado por QR code guarda um token; o jogador entra com senha de figuras (até 10) ou PIN de 4 números (11+) e recebe uma sessão ligada a ele, sem e-mail nem senha.
- Área do Guardião no celular: PIN de 6 números da conta do Guardião, conferido no servidor.
- RLS desde o primeiro dia: toda tabela filtra por guilda, e uma guilda nunca vê dados de outra.
- Fotos e áudios no Storage, abertos só por link assinado e apagados na validação ou depois de 7 dias sem resposta.

### Testes e entrega

- Regras: pgTAP no banco, cobrindo estrela do dia, chefe, extrato e autonomia (ex.: nenhuma função gera lançamento negativo fora da troca na loja).
- Flutter: testes unitários dos casos de uso, de widget e golden dos componentes, e 2 ou 3 fluxos com integration\_test.
- Next.js: Vitest, Testing Library com jest-axe e Playwright no fluxo criar missão → concluir → aprovar → trocar.
- Manual: leitura de tela com TalkBack no app e um fluxo do painel só com teclado; resultados e limitações registrados em docs/acessibilidade.md.
- CI no GitHub Actions com filtro por pasta; web na Vercel com prévia por PR; app como APK de Android gerado na CI; README com o diagrama das camadas e como rodar.

### Acessibilidade na parte técnica

- Flutter: Semantics em todo elemento de toque, textScaler respeitando a escala de letra do sistema, temas de alto contraste e escuro vindos dos tokens e animações que desligam com o movimento reduzido.
- Next.js: atributos ARIA, navegação completa por teclado com foco visível e ordem lógica, CSS com as variáveis dos tokens e prefers-reduced-motion.
- Preferências salvas por jogador no Supabase (US-B14), valendo em qualquer aparelho.

### Padrões da equipe

- Commits no padrão Conventional Commits (feat, fix, docs, test…).
- Quadro de tarefas no GitHub, com uma tarefa por história (US).
- Decisões de arquitetura registradas como ADRs na pasta docs.
- Pull request revisado por outra pessoa antes de entrar.

### Entrega do trabalho

- Repositório público.
- README com o diagrama das camadas, o passo a passo para rodar (web, APK e Supabase com migrations e seed), o .env.example sem segredos, a conta de demonstração da Guilda Souza (dados fictícios), a versão entregue (tag) e o link de uma execução da CI que passou.
- Em docs/regras.md: o diagrama de estados da missão e da troca, 1 cenário feliz e 2 de exceção com o resultado esperado (ex.: missão devolvida e refeita; dois Guardiões aprovando a mesma missão; troca com moedas insuficientes), ligados aos testes que os cobrem.
- Na plataforma da FIAP: um .txt com o nome do projeto, a equipe, os links do repositório, da versão (tag), do vídeo, da web publicada, do APK e do README.
- Vídeo de até 15 minutos.
- O avaliador instala o APK de Android gerado na CI (só Android, dito no README).

### Pontos de atenção

- Testar cedo o login do jogador por PIN e QR code (Edge Function), a parte técnica mais delicada.
- Nome Ludomus: verificado no INPI, sem registro. Falta conferir nas lojas de apps e o domínio.
- Definir Riverpod ou Bloc antes da fase 1.

### Requisitos não funcionais

| Código | Requisito |
| --- | --- |
| RNF01 | Acessibilidade WCAG 2.2 AA: contraste mínimo de 4,5:1 e área de toque de no mínimo 44 × 44 px |
| RNF02 | Personalização: letra em 4 tamanhos respeitando a escala do sistema, alto contraste, fonte para dislexia e movimento reduzido |
| RNF03 | Regras do jogo centralizadas no backend e expostas por funções; app e web não calculam pontos |
| RNF04 | Privacidade (LGPD): jogador só com nome e faixa de idade, foto e áudio apagados após a validação |
| RNF05 | Qualidade: CI com lint, tipos e testes em todo PR, com cobertura mínima definida para as regras |
| RNF06 | Sincronia: o que um Guardião aprova aparece para os outros em tempo real |
| RNF07 | Arquitetura: Clean Architecture por módulo, módulos por funcionalidade e componentes reutilizáveis a partir de tokens únicos |

## Dev 1 · Backend (Supabase)

O backend guarda as regras do jogo e a segurança: os dois apps só chamam funções e leem tabelas que o banco já filtra pela guilda.

**US-B01 · Guildas e Guardiões no banco** Como Guardião, quero ver só os dados das guildas em que participo, para que outra família nunca veja meus jogadores.

- Tabelas de guilda, vínculo Guardião × guilda (com papel: mãe, pai, avó, outro) e convite.
- Toda tabela com dados de jogo tem `guilda_id`, com RLS que libera só para quem tem vínculo.
- Um jogador pertence a uma guilda só; uma guilda nunca fica sem Guardião.
- Teste: um Guardião da Guilda Martins não consegue ler nada da Guilda Souza, nem pela API.

**US-B02 · Convites** Como Guardião, quero convidar outra pessoa por link ou código, para cuidarmos juntos dos jogadores.

- Convite vale 7 dias, só para o e-mail convidado, com aceitar e recusar.
- Quem já tem conta aceita sem sair dela; o convite aparece no seletor de guilda.

**US-B03 · Missões e regras do jogo em funções** Como jogador, quero que estrelas, moedas e XP sejam calculados do mesmo jeito no app e no painel, para nunca ver números diferentes.

- Funções (RPC) para: marcar feita, enviar prova, aprovar e devolver com recado. Aprovar é definitivo: o “Desfazer” existe só nos 5 segundos do aviso na tela, antes de a aprovação ir para o banco, e não há estorno.
- Estrela do dia: 75% das missões do dia, arredondando, mínimo 1. Conta quando a missão é feita ou enviada, no dia em que a criança fez, sem esperar a aprovação; devolver não tira e refazer não conta de novo.
- XP pela dificuldade (fácil 10, média 15, difícil 20, desafio 25) e nunca diminui.
- Níveis do herói: subir do nível n para o n+1 custa **100 × n XP**, contados dentro do nível (no nível 4, “320/400 XP”). XP total para chegar: nível 2 = 100, 4 = 600, 7 = 2.100 (primeiro raro), 10 = 4.500, 12 = 6.600; depois do 12 a conta continua igual. Nível das habilidades em Conquistas: 50 × n, porque cada habilidade recebe só parte das missões.
- Aprovar duas vezes a mesma missão conta uma vez só; o histórico mostra quem aprovou.
- Missão com “autonomia” dá XP e deixa de dar moedas. Só vale para missão que se repete e para todos os jogadores da missão (se só um domina, o Guardião cria a missão separada para ele). Vale de hoje em diante: missão já enviada para confirmar mantém as moedas prometidas. Desfazer volta a dar moedas e tira só o selo, sem aviso no app.
- Ao virar autonomia, o jogador recebe em Novidades: Novo selo “Já sei fazer sozinho”: Tomar banho. Ela continua no seu dia e dá XP. O selo fica sempre no masculino, como os títulos. No Meu dia, nas duas idades, a missão de autonomia mostra o XP (“+15 XP”) no lugar das moedas.
- Função `pode_refazer`, usada pelo app e pelo painel: a missão devolvida pode ser refeita se for das que se repetem e o dia dela for hoje, ou se for de uma vez só (ela não tem prazo). Fora disso, está encerrada como “devolvida”.

**US-B04 · Chefe da semana e baú** Como jogador, quero que só as missões da habilidade do chefe tirem vida dele, para entender o que preciso treinar.

- Rodízio dos 4 chefes; só missões da habilidade certa contam, e tiram vida quando são feitas ou enviadas, sem esperar a aprovação (devolvida não devolve a vida ao chefe; refazer não tira vida de novo). O rodízio pula a habilidade com menos de 3 missões na semana; se nenhuma tiver 3, é semana de descanso, sem chefe. Vida: 80% das missões da habilidade na semana, arredondando para cima, mínimo 3 e máximo 10, recalculada sempre que entra ou sai uma missão dessa habilidade (missão nova aumenta, removida diminui). A vida nunca passa do número de missões da habilidade na semana: se sobrarem só 2, a vida é 2 (o mínimo de 3 vale só para o chefe aparecer). O dano já feito continua; se uma remoção deixar a vida igual ou menor que o dano, o chefe é derrotado e dá o baú; derrotado não volta. Se não sobrar nenhuma missão da habilidade e ainda não houver dano, o chefe sai: se outra habilidade já tiver 3 missões, o próximo do rodízio aparece na mesma hora; se não, volta para “Sem chefe por enquanto”. O chefe que saiu não volta na mesma semana (missões dele cadastradas de novo não trocam o chefe), e o rodízio da semana seguinte continua a partir do chefe novo. Se a troca acontecer depois que o jogador já viu o chefe anterior naquele dia, Novidades mostra uma vez “Novo chefe: Sofá Gigante”. Sem chefe (primeiro cadastro no meio da semana ou semana de descanso), ele aparece assim que uma habilidade tiver 3 ou mais missões no resto da semana, na ordem do rodízio. O domingo só fecha a semana: manda o chefe embora e prepara o da semana seguinte.
- Derrotou: baú fixo de 5 estrelas, sem sorteio (ECA Digital). Não derrotou até domingo: o chefe vai embora sem tirar nada.

**US-B05 · Loja, sugestões e combinados** Como Guardião, quero cadastrar recompensas, receber pedidos e sugestões, para combinar tudo pelo app.

- Troca na loja desconta moedas só uma vez (bloqueio contra toque duplo) e vira pedido “Aguardando o Guardião”. Pedido recusado pelo Guardião ou cancelado pelo jogador antes da entrega devolve as moedas na hora.
- Limite de trocas por recompensa (sem limite, 1 por semana, 1 por mês).
- Sugestão de missão com status: esperando, virou missão, fica para outra vez (com recado).

**US-B06 · Fotos e áudios de prova** Como Guardião, quero que as provas sumam depois que eu confirmo, para não guardar dado da criança sem necessidade (LGPD).

- Bucket privado por guilda; só Guardiões da guilda leem.
- O arquivo é apagado ao aprovar ou devolver; o recado de voz de ajuda, ao responder ou depois de 7 dias sem resposta (o pedido continua em Alertas).
- Só o Guardião aprova, sem aprovação automática. A missão esperando continua esperando até ele responder; a estrela do dia e o chefe já contaram no envio, e moedas e XP entram quando ele aprovar. Lembretes ao Guardião na sexta e no domingo de manhã. A prova tem prazo: depois de 7 dias sem resposta, a foto ou o áudio é apagado e a missão continua esperando, com o aviso “A prova expirou” no Validar; o Guardião ainda pode aprovar ou devolver. Rotina diária no Supabase Cron chama uma Edge Function que faz os lembretes, apaga as provas vencidas e apaga pela API do Storage os arquivos que sobraram por erro (aprovados cujo apagamento falhou, uploads abandonados). Nunca apagar só o registro na tabela: o arquivo precisa sair do Storage.
- Duas rotinas no Supabase Cron, sempre no horário de Brasília:
  - **Diária às 7h:** avisos da agenda escolar do dia (alerta para os Guardiões e lembrete no sino do jogador), lembretes de missões esperando (sexta e domingo de manhã), provas e recados de voz de ajuda esperando há mais de 7 dias apagados, limpeza de arquivos que sobraram no Storage e exclusão de itens da agenda com mais de 30 dias.
  - **Semanal no domingo às 23h59:** fechamento da semana (para cada jogador: 1) fecha o chefe da semana e grava no histórico se foi derrotado ou foi embora, com vida e dano, sem tirar nada; 2) escolhe o chefe da semana seguinte no rodízio, pulando a habilidade com menos de 3 missões, ou marca semana de descanso; 3) calcula a vida inicial, 80% das missões dessa habilidade planejadas de segunda a domingo, de 3 a 10). Idempotente: rodar duas vezes não cria dois chefes. Não aprova nada, não mexe em moedas e não encerra missões. Durante a semana, o chefe e a vida são recalculados pela própria função que salva ou remove a missão, sem rotina.
  - **Sem rotina para as missões:** os estados que dependem da data são calculados na consulta, não gravados à meia-noite. “Não feita” é a missão que se repete (ou que vale só naquele dia) cuja data passou sem ser feita; a missão com data futura só aparece no Meu dia quando chega o dia; a de uma vez só com data passada aparece como “Quando puder” até ser feita. O Acompanhamento lê do mesmo jeito.
- As duas rotinas precisam poder rodar de novo sem duplicar nada (idempotentes): guardar o que já foi feito em cada dia ou semana.

**US-B07 · Login do jogador e conexão de aparelho** Como Guardião, quero conectar o celular do jogador por QR code, para a criança entrar sem e-mail nem senha.

- Edge Function gera o QR ou código de 6 caracteres e troca por uma sessão do aparelho, presa a uma guilda.
- Senha de figuras (até 10) ou PIN de 4 números (11+) conferidos no servidor, com limite de tentativas.
- PIN do Guardião (6 números), guardado na conta e válido em todos os celulares da guilda; “Esqueci o PIN” pede e-mail e senha. Lista de aparelhos com Desconectar.

**US-B08 · Alertas em tempo real** Como Guardião, quero ser avisado na hora de pedidos de ajuda e missões para confirmar, para responder rápido.

- Tabela de alertas (ajuda, escola, loja, combinado) com lido, não lido e resolvido; alertas com mais de 7 dias saem da consulta, menos os de “Precisa de você” ainda sem resolver (ajuda e “Quero conversar”), que ficam até alguém resolver.
- Realtime ligado nessa tabela: alertas e contadores atualizam na hora com o app ou o painel abertos. Sem notificação push nesta versão (ver Próximas versões); pelas regras do hackathon, push é opcional e a central de alertas é o obrigatório.

**US-B09 · Excluir dados** Como Guardião, quero baixar e excluir os dados de um jogador ou da minha conta, para exercer meus direitos da LGPD.

- Exportar os dados do jogador em arquivo antes de excluir.
- Excluir jogador apaga perfil, missões, moedas e provas e desconecta o celular em que ele joga: se um irmão usa o mesmo celular, é preciso ler o QR code de novo. O celular dele sai da lista de aparelhos. Celular de Guardião não é desconectado. Avisa os outros Guardiões.
- Excluir conta apaga nome, e-mail, PIN, os celulares de Guardião da pessoa e os convites que ela mandou e ninguém aceitou; os celulares dos jogadores continuam conectados, mesmo os que ela conectou. No histórico aparece “Ex-Guardião”, e o aviso aos outros Guardiões diz “Um Guardião excluiu a conta”, sem nome. Avisos da guilda são apagados depois de 14 dias.

**US-B10 · Dados de exemplo** Como equipe, quero um banco populado igual ao protótipo, para testar e apresentar.

- Seed com Guilda Souza (Ana, Carlos, Rosa), Lia (até 10) e Theo (11+), missões da semana, chefe ativo e loja.
- Tipos gerados (`supabase gen types`) publicados para o web.

**US-B11 · Segurança da conta e dos aparelhos** Como Guardião, quero saber quando minha conta entra num aparelho novo e poder encerrar tudo, para proteger os dados da guilda.

- “Sair de todos os aparelhos” em Minha conta, no web, com confirmação: encerra a conta em todo lugar, inclusive neste navegador. Os celulares “Só meu” saem das guildas; o celular da família continua para os jogadores, mas a Área do Guardião pede e-mail e senha de novo; os celulares dos jogadores continuam conectados.
- Trocar a senha (também por “Esqueci minha senha”) encerra as outras sessões na hora; a atual continua (no “Esqueci minha senha”, a aberta pelo link). Nos celulares, o efeito é o mesmo de “Sair de todos”, mas ninguém sai da guilda: o “Só meu” e a Área do Guardião no da família pedem para entrar de novo.
- E-mail de aviso a cada entrada num aparelho novo, enviado pela `registrar_entrada`. O aviso também sai quando uma entrada não chama `registrar_entrada` em 5 minutos (alguém entrou sem passar pelo app ou pelo web): o login coloca o aviso na fila, um job do Supabase Cron a cada minuto confere as entradas pendentes e uma Edge Function envia o e-mail. A entrada que cria a conta não avisa. Depois de “Sair de todos”, todo aparelho conta como novo.
- App e web chamam `registrar_entrada` logo depois do login do Guardião e guardam o token devolvido no aparelho (no web, no navegador: limpar os dados do navegador faz ele contar como novo).
- Registro de entradas (tipo de aparelho, sistema ou navegador, data e hora, se é novo) guardado por 6 meses, junto com os registros de segurança.
- Token do aparelho no armazenamento seguro do sistema; desconectar pelo web invalida na hora.
- Chave de administrador só no servidor; toda Edge Function confere o vínculo com a guilda.
- Limite de tentativas no login do web, na senha de figuras e nos PINs, contado no servidor.

**US-B12 · Guarda dos dados** Como Guardião, quero saber por quanto tempo os dados ficam guardados, para confiar no app.

- Histórico de missões e moedas por 12 meses. Depois disso, as moedas antigas viram um lançamento “saldo anterior” e o XP antigo vira uma soma por habilidade: saldo, XP e nível não mudam. Estrelas, chefes derrotados e combinados ficam.
- Também saem com 12 meses: pedidos da loja, ideias respondidas, novidades e alertas.
- Saem com 6 meses: registros de segurança (inclui o registro de entradas), códigos de conexão e convites que ninguém aceitou.
- O que está aberto nunca é apagado: missão esperando o Guardião, missão de uma vez só por fazer, pedido da loja esperando, ideia esperando e pedido de ajuda sem resposta. A limpeza é feita por uma rotina agendada.
- A política aparece na página de privacidade e na tela de excluir dados.

**US-B13 · Novidades do jogador e Dica do Guardião** Como jogador, quero ver no sino o que mudou desde a última vez, como uma missão confirmada ou devolvida com recado, para saber o que fazer sem ninguém me avisar.

- Tabela própria `novidades` (id, guilda\_id, jogador\_id, tipo, referencia\_id, texto, criado\_em, vista\_em), separada dos alertas do Guardião da US-B08.
- Tipos iniciais: `missao_confirmada` e `missao_para_revisar`. As outras histórias só acrescentam tipos: `ideia_aprovada` e `pedido_entregue` / `pedido_recusado` (US-B05), `chefe_vencido` (US-B04).
- As funções de aprovar e devolver da US-B03 gravam a novidade na mesma transação, para não existir devolução sem aviso.
- RLS: o jogador lê só as dele (`meu_jogador_id()`, da US-B07); o Guardião lê as dos jogadores da guilda. Ninguém faz UPDATE direto: o app marca como vista pela função `marcar_novidades_vistas(ids)`, que só muda `vista_em` e só nas do próprio jogador.
- O sino mostra os últimos 7 dias e qualquer novidade ainda não vista, filtrando na própria consulta (como os alertas da US-B08). Sem rotina de limpeza: o texto repete o que já está no histórico da missão, e as novidades saem junto quando o jogador ou a conta é excluído (US-B09, on delete cascade).
- Dica do Guardião: não é um campo guardado, é calculada. É o recado da devolução mais recente daquela missão que se repete, se não houver aprovação depois dela. Aparece na próxima vez que a missão vier.

**US-B14 · Preferências do jogador** Como Guardião, quero que as preferências de acessibilidade de cada jogador fiquem salvas, para o app abrir do jeito certo em qualquer aparelho.

- Tabela `preferencias_jogador`: uma linha por jogador, com `guilda_id`. Campos: tamanho da letra (`padrao`, `grande`, `maior`, `maximo`), tipo de letra (`padrao`, `leituraFacil`, `dislexia`), tema (`claro`, `escuro`), alto contraste, modo simples, menos movimento e sons.
- RLS: o Guardião da guilda lê e altera; o jogador só lê as dele, pela sessão do jogador da US-B07. Jogador sem linha salva usa o padrão (claro, sem alto contraste, letra padrão, tamanho padrão, movimento e sons ligados).
- Valem em qualquer aparelho em que o jogador entrar. A mudança feita no painel chega ao app quando ele abre ou volta do segundo plano, sem tempo real.
- Antes de entrar, o castelo e o “Quem vai jogar” usam sempre o tema padrão, porque ainda não se sabe quem vai jogar. Escolhido o jogador, a senha de figuras ou o PIN já abrem com as preferências dele: a lista de jogadores do aparelho traz as preferências junto.
- Teste pgTAP: Guardião de outra guilda não lê nem altera; o jogador não altera; jogador sem linha recebe o padrão.

## Dev 2 · App do jogador (Flutter)

O app do jogador é o coração do Ludomus: cada tela existe em duas versões, até 10 anos (Faísca, mais simples) e 11 anos ou mais (Brasa, com XP e números). As telas de referência estão no canvas do protótipo, página App da criança.

**US-J01 · Meu dia** Como jogador, quero ver a missão de agora em destaque, para saber o que fazer sem me perder.

- Linha do tempo em manhã, tarde e noite; abre no primeiro período com missão pendente. Os períodos só organizam o dia: ficam todos abertos, e o jogador pode adiantar uma missão de outro período (de manhã, fazer a da tarde).
- Uma missão em destaque com ícone grande; o resto do período numa lista curta, junto com a agenda escolar. A agenda não pertence a um período: os itens dos próximos 7 dias aparecem no fim da lista em Manhã, Tarde e Noite, e também no dia livre e no dia só com missões sem pressa. O título aparece como o Guardião escreveu, sem “Escola:” na frente (o ícone já diz que é da escola). A data aparece como “hoje”, “amanhã” ou “em N dias”; a hora só hoje e amanhã (“amanhã às 08:00”).
- Até 10: só a missão, as bolinhas até a estrela do dia, o herói, o chefe pequeno e o saldo; o resto aparece ao toque.
- Botão Mais com Sugerir missão, Minhas ideias, Combinados da guilda e Meu diário.
- Novidades: tudo o que muda para o jogador (ideia aprovada, missão confirmada ou para revisar, pedido entregue ou recusado, chefe vencido) fica num só lugar. O quadro abre sozinho uma vez ao abrir o app quando há algo novo; depois fica no sino do Meu dia, com contador, por 7 dias. Não há outros avisos soltos ao abrir o app.
- Jogador novo: Herói, Loja, Conquistas e Minhas moedas nunca aparecem vazios; cada um mostra um card que explica como ganhar a primeira estrela, moeda ou medalha.
- Telas: Meu dia com Novidades; Jogador novo (Herói, Loja, Conquistas e Minhas moedas), nas duas idades.
- Telas: Meu dia · até 10 e 11+.

**US-J02 · Terminar uma missão** Como jogador, quero tocar em Terminei e ver uma comemoração, para sentir que avancei.

- Missão que conta na hora: moedas e XP entram já e o app diz quanto falta para a estrela.
- Missão que precisa de confirmação: “Missão enviada ao seu Guardião”. A estrela do dia e o chefe já contam no envio; moedas e XP entram quando ele confirmar.
- Telas: Missão feita (as 4 variantes).

**US-J03 · Enviar prova** Como jogador, quero mandar foto, áudio ou frase quando a missão pede, para o Guardião ver o que fiz.

- Foto da tarefa, nunca da criança; áudio sugerido para menores de 8; frase para os maiores. A foto vai sem localização (EXIF apagado no app) e nunca é salva na galeria.
- Aviso de que só o Guardião vê e que foto e áudio são apagados depois.
- Telas: Comprovação com foto, áudio e frase.

**US-J04 · Sem internet e falha no envio** Como jogador, quero que nada se perca se a internet cair, para não ter que fazer de novo.

- Sem internet: a missão fica guardada no celular e é enviada sozinha quando a conexão volta.
- Falha ao enviar foto ou áudio: “Nada foi perdido”, com Tentar de novo e Tentar depois.
- Telas: Sem internet e Falha no envio (até 10 e 11+).

**US-J05 · Chefe da semana e baú** Como jogador, quero ver o chefe perdendo vida, para ter um objetivo na semana.

- Card do chefe com a habilidade que conta e a vida da semana (ex.: “Vida 5 · 6 missões de Cuidado esta semana”); semana de descanso mostra “Sem chefe por enquanto” e que o chefe aparece quando uma habilidade tiver 3 missões; a missão que conta mostra “conta para o chefe”. Quando entra missão nova da habilidade e a vida sobe, o card mostra uma vez “+2 missões de Cuidado: o chefe ficou mais forte!”.
- Derrotado: tela de vitória e baú com 5 estrelas.
- Telas: Chefes da semana, Baú do chefe, Chefe derrotado.

**US-J06 · Herói** Como jogador, quero personalizar meu dragão com estrelas, para ele ficar do meu jeito.

- Acessórios comprados com estrelas; os raros liberam por nível (7 a 12) e custam 25 a 50 estrelas.
- Itens comuns (nível, preço em estrelas). Fofo: laço (1, 4), chapéu de festa (2, 6), óculos redondos (3, 8), cachecol (4, 10), coroa (5, 12), capa de herói (6, 15). Radical: boné (1, 4), tênis neon (2, 6), óculos escuros (3, 8), fone de ouvido (4, 10), skate (5, 12), jaqueta (6, 15).
- Os comuns são de um visual só: ao trocar de visual, ficam guardados e voltam como estavam. Os raros são comprados uma vez e valem nos dois, com o nome de cada visual. A gravata existe só no Fofo; item em uso que não existe no outro visual some do desenho e volta quando o jogador volta.
- Trocar estrelas por um item (comum ou raro) pede confirmação, porque não existe devolução: ao tocar no preço de um item que já pode trocar, abre “Trocar por Óculos redondos?”, com a figura do item no círculo claro e “Vão sair 8 das suas 13 estrelas. O item fica com você para sempre.”, e os botões “Agora não” e “Confirmar troca”. Desistir não gasta nada; colocar e tirar um item que já é do jogador não pede confirmação. Sem estrelas suficientes, o botão responde ao toque com “Faltam 8 estrelas para esse item.”, sem abrir a confirmação. Item bloqueado por nível: só a figura fica apagada; o nome e o nível mantêm o contraste normal. O recado concorda com o item: “Coroa é sua!”, “Óculos redondos são seus!”, “Laço é seu!”. O fundo redondo das figuras é claro em todos os temas, porque elas têm traço escuro. O item comprado já entra em uso. Um item por lugar: colocar um tira o outro, que continua guardado. Cabeça: laço, chapéu de festa, coroa, boné, fone, chapéu de cogumelo. Olhos: todos os óculos. Pescoço: cachecol e gravata. Os outros têm lugar próprio (costas: capa; corpo: jaqueta; pés: tênis; embaixo: skate; orelha: brinco; mão: espada; boca: dentinho) e podem ser usados juntos.
- O nome acompanha o visual (Fofo = Faísca, Radical = Brasa); o título do nível acompanha a idade. No nível em que não há item novo (no Radical, o 12; nos dois, do 13 em diante), a frase é só “Faltam X XP para o nível N.”
- O herói do Meu dia e das comemorações aparece com o visual e os itens em uso; sem nenhum em uso, aparece sem acessório (o Faísca sem laço, o Brasa sem tênis). Na comemoração, a espada sobe junto com a mão e, com o skate, o herói fica um pouco menor para as rodas caberem. Nada aparece de graça: sem os óculos em uso, o Brasa comemora com uma piscadinha.
- Troca de visual Fofo ou Radical a qualquer momento. O tema da tela segue a idade, não o visual: um jogador de até 10 anos com o Radical continua com as cores verdes, e um de 11+ com o Fofo continua com as roxas.
- Telas: Herói, Herói Raros, Herói confirmar troca e Herói com o outro visual (Radical até 10 anos, Fofo 11+).

**US-J07 · Loja e minhas moedas** Como jogador, quero trocar moedas por recompensas combinadas, para ver meu esforço virar algo real.

- Sem saldo: botão desativado e quanto falta, com barrinha. No limite de trocas: “Trocar” desativado e, ao lado do preço, “volta na segunda” (1 por semana) ou “volta no mês que vem” (1 por mês), sem barrinha. Filtros só das categorias que têm recompensa: Tela e jogos, Diversão, Comidinhas (11+: Comida), Amigos, Passeios (11+: Rolês). Loja sem nenhuma recompensa: no lugar da lista e dos filtros, “Sua loja ainda está vazia” / “Conte para o seu Guardião o que você quer ver aqui. Suas moedas ficam guardadas!” (11+: “A loja ainda está vazia” / “Combine com a família quais recompensas entram aqui. Suas moedas ficam guardadas.”). O aviso “Você ainda não tem moedas” aparece com saldo 0 e nenhum pedido.
- Toda troca pede confirmação e vira pedido “Aguardando o Guardião”; o botão trava depois do toque. Depois de confirmar, o aviso “Pedido enviado ao seu Guardião.”.
- Extrato com ganhos e trocas. Trocas mostram o valor que saiu (ex.: −120). Mostra uma semana por vez (segunda a domingo), abrindo em “Esta semana”, com setas até 3 semanas atrás; “Ganhou” e “Trocou” são da semana mostrada e o saldo é sempre o total. Pedido recusado ou cancelado não entra no “Trocou”; no extrato aparecem as duas linhas, a que saiu e a que voltou. O que tem mais de 4 semanas só aparece no Acompanhamento da web. Semana vazia: “Nada nesta semana.” no filtro Tudo e “Nada nesta semana com este filtro.” em Ganhos e Trocas. Sem nada ainda: “Quando o seu Guardião aprovar uma missão, as moedas aparecem nesta lista!” (vale também para quem já gastou tudo). Missão de só marcar mostra só o dia (“dom 13”), nas duas idades.
- “Seus pedidos” na Loja mostra sempre os que estão esperando, com “Cancelar pedido”. Entregues e recusados aparecem só no dia em que foram resolvidos (o recusado traz o recado do Guardião e avisa que as moedas voltaram) e saem no dia seguinte; o histórico fica em Minhas moedas. Sem nenhum pedido, o card some e fica só o link Minhas moedas.
- Telas: Loja, Confirmar troca, Loja sem recompensas, Minhas moedas.

**US-J08 · Conquistas, Meu diário e Minhas ideias** Como jogador, quero ver minha evolução, para perceber que estou crescendo.

- Conquistas: habilidades com nível, medalhas, chefes vencidos e recados, sem ranking.
- “Quase lá”: das últimas 14 vezes que a missão veio, quantas foram feitas no dia, sem pedir ajuda e sem ser devolvidas. Aparece a partir de 10 (“Quase lá: Arrumar a cama, 11 de 14 dias sem ajuda”), só para missão que se repete e ainda não é autonomia; se houver mais de uma, mostra a mais perto de 14. Sem sequência que zera: dia sem fazer só não soma. O mesmo número aparece para o Guardião em Missões, embaixo de “Virou autonomia”.
- Medalhas (8): Primeira missão (a primeira confirmada), 7 estrelas (7 estrelas do dia no total), Semana cheia (estrela do dia em 5 dias da mesma semana, de segunda a domingo), Primeiro chefe (derrotar o primeiro), Caçador de chefes (derrotar cada chefe do rodízio pelo menos uma vez), Ideia aprovada (a primeira), 10 de estudos (10 missões confirmadas da habilidade Estudos; no 11+, “10 de intelecto”, da habilidade Intelecto) e 50 missões (50 confirmadas). Contam só missões confirmadas, inclusive as de autonomia. A medalha é guardada quando é ganha e fica para sempre, mesmo depois da limpeza de 12 meses, e avisa em Novidades (“Medalha nova: 7 estrelas!”; no 11+, sem exclamação). “Faltam N” só em 7 estrelas, 10 de estudos, 50 missões e Caçador de chefes; nas outras, a tela mostra só a regra.
- Recordes: “Melhor semana” é o maior número de estrelas do dia numa semana (até 7, sem as do baú); “Mês com mais missões” conta missões confirmadas no mês em que o jogador fez. Ficam guardados como número e só sobem, então não diminuem com a limpeza de 12 meses.
- Chefes vencidos: cada chefe conta uma vez (“2 de 4”), com o desenho “derrotado” do Meu dia e fundo claro também no tema escuro, porque o traço é escuro. Conquistas mostra o recado mais recente do Guardião, só quando existe. Habilidades mostram nome, nível e barra de XP, sem título; cada nível pede 50 × nível de XP (nível 1 = 50, nível 2 = 100, nível 3 = 150). “Já sei fazer sozinho” só aparece quando há missão com autonomia ou “Quase lá”. A tela abre com a última medalha ganha escolhida; sem nenhuma, em “Primeira missão”. O texto embaixo das medalhas tem o mesmo formato em todas: ganha, sempre com o dia (“50 missões: 50 missões confirmadas em 13 de dez.”); não ganha, “50 missões: ainda não. Tenha 50 missões confirmadas. Faltam 12.” (“Falta 1.” quando falta uma), com “Faltam N” só em 7 estrelas, 10 de estudos (10 de intelecto no 11+), 50 missões e Caçador de chefes. Datas: “hoje”, “ontem” ou “13 de dez”; o ano só aparece quando não é o atual. Com letra grande, medalhas e chefes ficam em 2 colunas.
- Meu diário: calendário do mês com um pontinho por missão feita, no dia em que foi feita, sem X em dia vazio. Missão de uma vez só ainda por fazer não aparece em dia que passou. Setas ‹ › em volta do nome do mês, como em Minhas moedas, levam aos meses anteriores, até o mês da primeira missão do jogador; a seta › fica desativada no mês atual e a ‹ no primeiro mês. Mês que passou abre no último dia; o atual, em hoje. Os totais do topo valem para o mês que está na tela. Assim, no dia 1º a criança ainda revê o mês que acabou. A tela abre com hoje escolhido; o dia escolhido usa a cor de ação (verde escuro até 10), por contraste com o número branco; dia futuro tem número mais fino e apagado (no escuro e no alto contraste, o texto suave). Dia sem missão: “Nenhuma missão neste dia.” (hoje: “Nenhuma missão hoje.”), sem etiqueta; dia que passou com 0 feitas também fica sem etiqueta. A etiqueta “2 feitas” usa a cor da borda como fundo. Situação de cada missão: “Feita”, “Aguardando” (também em dia que passou, enquanto o Guardião não responde), “Para revisar” (só hoje; depois do dia, a devolvida aparece como “Feita”), “Para fazer” (11+: “Pra fazer”) e “Não feita”. “Aguardando” e “Para revisar” contam como feitas, como na estrela do dia: ganham pontinho e entram em “missões feitas”, “N de 6 missões”, na etiqueta “N feitas” e no texto do leitor de tela; a bolinha delas tem contorno e ✓ na cor primária, e o círculo cheio fica só para “Feita”. No leitor de tela, dia que passou com 0 feitas diz só a data; dia sem missão diz “nenhuma missão”. Seta desativada (aqui e em Minhas moedas): ícone na cor apagada; no alto contraste, sem o contorno do círculo. O dia 1 aparece como “1º de dezembro”. Em tela estreita, a margem do calendário encolhe para cada dia manter 44 de toque; com letra grande, os dois totais ficam um embaixo do outro e a situação vai para baixo do nome da missão.
- Sugerir missão e Minhas ideias com o status de cada sugestão e o aviso quando o Guardião responde. Ideia que virou missão mostra a situação: “Vai aparecer amanhã à tarde” / “no sábado à tarde” / “em 28 de dez, à tarde” (7 dias ou mais); “Já está no seu Meu dia, de manhã”, com “Ver no Meu dia”; “Feita hoje” / “Feita ontem” / “Feita em 11 de dez”, sem o link (“Feita” vale desde o envio, mesmo esperando a aprovação); passou o prazo sem fazer ou a missão saiu do app: só “Aprovada por Mãe Ana”, nunca “não feita”. Sem moedas, mostra só o XP. Data de envio: hoje, ontem, dia da semana (até 6 dias), “semana passada” (7 a 13 dias), depois “em 16 de nov”. Filtro sem nenhuma ideia não aparece. Sem nenhuma ideia, no lugar da lista e dos filtros, com “Nova ideia” ativo: “Suas ideias aparecem aqui!” / “Pense numa missão que você quer fazer e conte para o seu Guardião. Se o Guardião aprovar, ela entra no seu Meu dia.” (11+: “Suas ideias aparecem aqui” / “Manda uma missão que você quer fazer. Se o Guardião aprovar, ela entra no seu Meu dia.”). No formulário, o título tem de 3 a 60 letras, com contador; ao enviar, o botão mostra “Enviando...” e, se der erro, o aviso aparece dentro do quadro e o texto escrito continua lá (“Tentar de novo”). Sugestão enviada no 11+: “Quando o seu Guardião aprovar, ela aparece no seu Meu dia.”. O botão Mais não mostra contagem de ideias: ela já está no formulário e em Minhas ideias.
- Limite de 3 ideias esperando ao mesmo tempo, por jogador. Ao chegar em 3, “Nova ideia” fica desativado e o Sugerir mostra “Você já tem 3 ideias esperando”; a vaga volta quando o Guardião responde (aprovar ou deixar para outra vez). O formulário mostra quantas estão esperando. Em Minhas ideias, as esperando ficam sempre; as respondidas aparecem por 30 dias e depois saem (a missão aprovada continua no Meu dia). Ideia repetida não é bloqueada.

**US-J09 · Missão passo a passo, modo foco e pedir ajuda** Como jogador, quero fazer tarefas longas em etapas, para não desistir no meio.

- Uma etapa por vez com temporizador visual; acabou o tempo, o app oferece mais minutos e nada é perdido.
- Modo foco: tela sem distrações e relógio grande.
- Sair no meio: a seta de voltar pergunta antes e avisa que a missão fica guardada na etapa em que parou. A tela não repete a lista de etapas; a barra do topo e o card mostram onde está.
- Depois de pedir ajuda, a missão aparece no Meu dia com “Esperando ajuda · parou na etapa 2” e o botão “Continuar quando quiser”; o jogador pode fazer outras missões enquanto espera.
- Dia sem missões: o Meu dia mostra “Hoje é dia livre!” com o botão Sugerir uma missão, e a estrela do dia não aparece. Se só houver uma missão de uma vez só que ficou de antes, não é dia livre (o Guardião deu uma missão, para fazer quando puder): o Meu dia mostra a missão com a etiqueta “Quando puder” e o recado “Faça quando puder: ela vale a estrela do dia”. Com duas ou mais, o balão diz “Hoje só tem missões sem pressa. Bora?” e o recado vira “Faça quando puder: uma delas já vale a estrela do dia”. Feita, dá a estrela (meta 1): o balão do herói passa a dizer “Uhuul! Você ganhou a estrela do dia!” e, embaixo dele, aparecem a bolinha e a estrela preenchidas, sem repetir a frase. Não feita, o dia fica neutro e ela continua lá. No painel, o dia aparece como 0/1 ou 1/1.
- Telas: Meu dia esperando ajuda e Meu dia livre, nas duas idades, e Meu dia só com a missão de uma vez só, sem pressa, e Meu dia com missão só hoje (as duas até 10 anos).
- Preciso de ajuda: escolhe o motivo e pode gravar um recado; nada é descontado.

**US-J10 · Eu escolho e Combinados** Como jogador, quero escolher algumas missões e ver os combinados da guilda, para ter autonomia.

- Eu escolho: 1 entre 3 opções, cada uma com o seu ícone, ou mudar a ordem das missões do período (link “Mudar a ordem”). A missão escolhida passa a usar o ícone da opção. O jogador escolhe no dia e pode trocar (“Escolher outra”) até tocar “Terminei” ou mandar a prova; pedido de ajuda continua valendo para a opção em que foi feito. Devolvida, refaz a mesma opção; no dia seguinte, escolhe de novo. A Dica do Guardião só aparece quando ele escolhe a mesma opção que recebeu o recado. Eu escolho não vira autonomia e não entra no “Quase lá”.
- “Mudar a ordem” aparece com 2 ou mais missões por fazer no período (o Eu escolho conta) e some quando a primeira é feita. Missão de uma vez só que ficou de antes (“Quando puder”) não entra na ordem nem na conta das 2: continua por último no período, sem pressa. Se o período começou ou o Guardião desligou a liberação com a tela aberta, ela mostra “Agora não dá para mudar a ordem. Dá para mudar antes de começar, quando o seu Guardião deixa.”, com o botão “Voltar para o Meu dia”. Setas de 44 × 44 e o número 1 na cor de ação, por contraste. Vale só para hoje: no dia seguinte volta a ordem do Guardião, e missão que entra depois vai para o fim.
- Combinados da guilda com o botão “Quero conversar”, que vira alerta para o Guardião.
- Combinado alterado mostra “Mudou hoje” com o antes e o depois; pausado mostra “Pausado”; depois de pedir para conversar, aparece “Na próxima reunião”.

## Dev 3 · App: entrada, celular e Área do Guardião (Flutter)

Dev 3 faz tudo o que acontece antes de jogar, além da área do adulto no celular, que o briefing exige no mobile.

**US-E01 · Base do app (feita pelo Dev 2)** Como equipe, quero um projeto Flutter com tema e componentes prontos, para todas as telas ficarem iguais ao protótipo.

- Duas paletas (até 10 verde, 11+ roxa), fonte Nunito, botões, cards, chips e o herói em todas as poses.
- Rotas, cliente do Supabase e armazenamento local para a fila offline (usada por Dev 2).

**US-E02 · Castelo e Quem vai jogar?** Como jogador, quero abrir o app e tocar no meu perfil, para entrar rápido.

- Castelo com Ludomus, o slogan, Jogar e Sou o Guardião.
- Quem vai jogar? mostra só os jogadores da guilda do aparelho; o rodapé diz o tipo do aparelho. Com um jogador só (como no celular do jogador), o cartão fica centralizado, no mesmo tamanho; com dois ou mais, em grade de 2 colunas. O botão Área do Guardião fica sempre no mesmo lugar.
- Celular da família: o jogador sai sozinho depois de 5 min parado. Celular do jogador: pede a senha de novo após 1 h fechado.
- Estados vazios: celular sem guilda e guilda sem jogadores.

**US-E03 · Senha de figuras e PIN** Como jogador, quero entrar com figuras ou PIN, para não precisar de e-mail.

- Até 10: senha de 3 figuras. 11+: PIN de 4 números.
- Errou: mensagem gentil, sem bloquear de forma assustadora; esqueceu: “Chame seu Guardião para trocar”.

**US-E04 · Conectar o celular do jogador** Como Guardião, quero ler o QR code do painel com o celular da criança, para ele virar o celular dela.

- Sou o Guardião › Ler QR code › “Pronto! Este celular agora é de Lia”.
- Depois disso a Área do Guardião não aparece nesse aparelho.
  - O QR vale 10 minutos e uma vez só. Aparelho sem guilda conecta direto.
  - QR de outra guilda: aviso “Este QR code é de outra guilda” com o antes e o depois, PIN de um Guardião da guilda atual, missões guardadas enviadas antes e aviso aos Guardiões dela. QR da mesma guilda num celular da família também pede o PIN.

**US-E05 · Guardião no celular da família** Como Guardião, quero entrar uma vez e depois usar um PIN, para confirmar missões pelo celular.

- Ao criar o PIN, diz se o celular é “Só meu” ou “Também das crianças”; biometria só no primeiro caso. Primeiro login com e-mail e senha; se o Guardião estiver em 2 ou mais guildas, escolhe “Este celular é de qual guilda?” (a conta pode ter várias guildas, o aparelho tem uma só); depois cria o PIN de 6 números (duas vezes) e biometria opcional. O PIN é da conta: é criado só na primeira vez e vale em qualquer celular da guilda; nos próximos aparelhos, o Guardião só escolhe de quem é o celular. Em Este celular dá para trocar a guilda do aparelho, com PIN.
- Com mais de um Guardião no aparelho: “Quem é você?” antes do PIN. Só Guardiões da guilda do aparelho entram; conta de outra guilda vê “Você não é Guardião da Guilda Souza”, com o caminho do convite pelo painel web.
- 3 erros: 1 minuto de pausa; esqueceu: entrar de novo com e-mail e senha.
  - Três níveis de sair: “Fechar” só tranca a área e volta para Quem vai jogar?; em Este celular ficam Trocar meu PIN, Sair da minha conta neste celular (os jogadores continuam jogando) e Desconectar este celular da guilda (volta para a tela de configurar). As duas saídas pedem o PIN e enviam antes as missões guardadas sem internet.

**US-E06 · Área do Guardião: alertas e confirmar** Como Guardião, quero ver pedidos de ajuda e confirmar missões pelo celular, para não depender do computador.

- Alertas com resposta rápida ao pedido de ajuda.
- Fila de confirmação, uma a uma ou em lote, com foto e áudio.
- Mostra só a guilda do aparelho, sem filtro nem etiqueta de guilda. As outras guildas do Guardião ficam no painel web e nos aparelhos delas; pedido de ajuda de outra guilda aparece no painel web e na Área do Guardião do aparelho daquela guilda.
- Telas: Área do Guardião (alertas e confirmar).
- Segue as mesmas regras do Validar e dos Alertas da web. Aba **Confirmar**: missões (Ver abre a foto grande com Aprovar e Devolver com recado obrigatório; seleção em lote, com as mesmas regras do Validar) e **pedidos da loja** (Entregue ou Recusar com recado; as moedas voltam). O que foi resolvido sai da fila com o aviso “Desfazer” por 5 segundos; no app não há “Validadas hoje”, o histórico fica só na web. Aba **Alertas**: “Precisa de você” (ajuda, Quero conversar com “Já conversamos”) e “Para saber” (com “Lido”). Ficam só na web: histórico de validadas, sugestões de missão, alertas anteriores, criar missões e recompensas.

**US-E07 · Preferências aplicadas e primeiro acesso** Como jogador, quero que o app respeite minhas preferências, para usar do jeito que me ajuda.

- Tamanho da letra, letra para dislexia, tema escuro, contraste alto, modo simples, menos movimento e sem som, vindos do painel.
- Tour de 3 passos com o Faísca (até 10) ou tela única com o Brasa (11+), que dá para pular.
- Depende da US-B14 (preferências salvas no banco). As telas antes de entrar usam o tema padrão; a partir da senha do jogador, as preferências dele.

## Dev 4 · Web: conta, guilda e jogadores

Dev 4 monta a base do painel e cuida de quem entra, de qual guilda está aberta e de quem são os jogadores. As telas estão na página Painel do tutor do canvas.

**US-W01 · Base do painel** Como equipe, quero o layout do painel pronto, para Dev 5 só encaixar as telas.

- Menu lateral em Dia a dia, Planejar e Guilda, com contadores de Alertas e Validar.
- Proteção das rotas por login; Sair no rodapé do menu.
- Cliente do Supabase e tipos gerados.

**US-W02 · Boas-vindas** Como visitante, quero entender o Ludomus antes de criar conta, para decidir se vale a pena.

- Página pública com como funciona, um herói para cada idade e segurança.
- Botões Criar minha guilda e Já tenho conta; link para quem recebeu convite.
- Carrega rápido e aparece em buscadores (renderizada no servidor).

**US-W03 · Entrar e criar conta** Como adulto, quero criar minha conta em poucos passos, para começar a usar.

- Entrar com e-mail e senha; esqueci a senha.
- Criar conta: dados e aceite da LGPD, depois código no e-mail.
- Senha da conta: 8 caracteres ou mais, com pelo menos uma letra e um número (a mesma regra configurada no Supabase Auth); a tela mostra as regras enquanto a pessoa digita.
- São 3 passos: dados e aceite, código no e-mail e a guilda. A relação com os jogadores (Mãe, Pai, Avó, Avô, Tia, Tio, Professora, Professor, Outro) é perguntada só no passo da guilda, porque muda de uma guilda para outra; a mesma lista vale ao convidar um Guardião e ao entrar em outra guilda. Para o jogador, o Guardião aparece como relação + primeiro nome (“Mãe Ana”, “Avó Rosa”, “Professor Marcos”); com Outro, só o nome (“Rosa”). Isso resolve também duas mães ou dois pais na mesma guilda.
- Faixa de idade aparece sempre como faixa (6 a 8, 9 a 10, 11 a 13, 14 a 18 anos) no painel; “até 10” e “11+” são só os nomes das duas versões do app.

**US-W04 · Criar guilda, convites e outra guilda** Como Guardião, quero criar minha guilda ou entrar por convite, para começar com a minha família.

- “Sua guilda no app”: nome e papel, ou Recebi um convite.
- Convidar Guardião por link ou código; aceitar convite com ou sem conta.
- Já logado: Outra guilda abre sem sair da conta; convites pendentes aparecem ali e no seletor.

**US-W05 · Seletor de guilda** Como Guardião em mais de uma guilda, quero trocar de guilda no menu, para cuidar de cada uma separadamente.

- Com uma guilda: só o nome e o link Criar ou entrar em outra guilda.
- Com duas ou mais: lista com o que está esperando em cada uma; trocar muda o painel inteiro.

**US-W06 · Jogadores e aparelhos** Como Guardião, quero cadastrar os jogadores com o mínimo de dados, para proteger as crianças.

- Só nome e faixa de idade (nunca data de nascimento), estilo inicial do herói e jeito de entrar (figuras ou PIN). Só salva depois de marcar “Sou responsável legal por este jogador ou tenho autorização de quem é”.
- Conectar aparelho por QR code ou código de 6 caracteres; desconectar.
- Primeiro acesso: guia de 3 passos na Visão geral (adicionar jogador, conectar celular, criar a primeira missão).
- Guardião novo: Missões, Loja, Combinados, Agenda e Validar sem nada mostram um card que explica o primeiro passo (Missões com modelos prontos, Loja com ideias de experiências), nunca uma tela em branco. Telas: versões “Guardião novo” dessas cinco páginas.
- Níveis do herói, sempre no masculino para todos os jogadores. Até 10: Aprendiz (1–3), Aventureiro (4–6), Campeão (7–9), Lenda (10+). 11+: Novato, Veterano, Elite, Lenda. “Guardião” é só o nome do adulto, nunca de nível.

**US-W07 · Guardiões e segurança** Como Guardião, quero ver quem cuida da guilda e quais aparelhos estão conectados, para manter o controle.

- Lista de Guardiões com convidar, reenviar, cancelar convite e remover.
- Histórico da guilda: quem fez cada ação, só ações de Guardiões. Excluir jogador aparece como “excluiu um jogador e os dados dele”, sem o nome. Liberar ou desligar a ordem: “deixou Lia escolher a ordem das missões da noite” e “voltou a definir a ordem das missões da noite de Lia”. Mudar a mesma coisa várias vezes em 10 minutos conta uma vez.
- Segurança no app: aparelhos da guilda (tipo, quem entra, último acesso) com Desconectar. A tela Guardiões não tem ações da sua conta: excluir conta e baixar dados ficam em Minha conta; “Sair da guilda” aparece no seu cartão e também em Minha conta.
- Histórico da guilda: só os últimos 30 dias, 5 por vez com “Ver mais” e filtro por Guardião. Ações com mais de 30 dias são apagadas pela rotina diária. O histórico de moedas de cada jogador fica em Acompanhamento.

**US-W08 · Acessibilidade do jogador** Como Guardião, quero ajustar o app de cada jogador, para respeitar as necessidades dele.

- Tamanho da letra, tipo de letra, tema, contraste, modo simples, movimento e sons, com prévia ao vivo.
- Depende da US-B14: o painel grava na tabela de preferências, e o app aplica quando o jogador abre ou volta para ele.

**US-W09 · Privacidade: excluir e sair** Como Guardião, quero excluir dados e sair da guilda com segurança, para exercer meus direitos.

- Baixar ou excluir os dados de um jogador, com confirmação.
- Sair da guilda pelo meu cartão em Guardiões; o último Guardião não sai sem convidar alguém ou excluir a guilda. Ao sair ou ser removido, saem só os celulares de Guardião da pessoa nesta guilda; os celulares dos jogadores continuam conectados, mesmo os que ela conectou. O PIN é da conta e só é apagado se a pessoa não estiver em outra guilda. Os convites que ela mandou e ninguém aceitou são apagados.
- Excluir minha conta pedindo a senha. Fica em Minha conta, que abre ao tocar no nome no rodapé do menu, junto com dados, trocar e-mail e senha, sair de todos os aparelhos, sair de cada guilda e baixar meus dados.
- Menu do **Painel do Guardião**: Dia a dia (Visão geral, Validar, Alertas, Acompanhamento) · Planejar (Missões, Combinados, Agenda escolar, Loja) · Guilda (Jogadores, Acessibilidade, Guardiões). O número do Validar soma missões, pedidos da loja e sugestões.

## Dev 5 · Web: dia a dia

Dev 5 faz as telas que o Guardião usa toda semana: planejar missões, confirmar, responder e acompanhar.

**US-D01 · Visão geral** Como Guardião, quero ver de cara o que está me esperando, para resolver tudo em poucos minutos.

- Esperando você: pedidos de ajuda, missões para validar, pedidos da loja e sugestões. Quando há mais de um, o texto cita o mais antigo (“4 missões para validar · a mais antiga é de Lia, de anteontem”).
- Um card por jogador com missões de hoje, chefe da semana e habilidades. A semana usa os mesmos estados do Acompanhamento: feita, aguardando, devolvida, pendente e não feita.

**US-D02 · Cadastrar missões** Como Guardião, quero criar missões rápido, para montar a rotina sem esforço.

- Essencial visível: tipo, nome, ícone, para quem, confirmação, período, horário e repetição.
- Com foto, áudio ou frase, campo opcional **Pedido para o jogador** (até 80 caracteres, ex.: “Tire uma foto da cama arrumada”). Vazio, o app usa o padrão: foto “Tire uma foto de como ficou.” (11+: “Manda uma foto de como ficou.”), áudio “Grava contando como foi.” (11+: “Grava um áudio contando como foi.”), frase “Conta pra gente como foi.” (11+: “Conta em uma frase como foi.”).
- Em Mais opções: habilidade, dificuldade (define o XP), moedas, autonomia, etapas e tempo estimado.
- Tipo Eu escolho: 3 opções diferentes, de 3 a 60 letras, cada uma com um ícone do mesmo seletor do tipo Missão (já vem com o livro marcado; duas opções podem usar o mesmo ícone), que dividem habilidade, dificuldade (XP), moedas, confirmação, tipo de prova e “Pedido para o jogador”; na lista aparece “Eu escolho: A, B ou C”, sempre com o ícone de lista. Sem “Virou autonomia”. Tipo Eu escolho a ordem: é uma liberação por jogador e período, ligada ou desligada, que vale todos os dias; o formulário mostra só “Para quem” e “Período”. Não é missão: não conta para a estrela do dia, o chefe nem o “Quase lá”. Em Missões, a faixa “Liberado” acima da lista mostra o que está ligado (“Lia escolhe a ordem das missões da noite”) com o botão Desligar.
- Prévia de como o jogador vai ver. Editar ou apagar vale só daqui para frente; com dois Guardiões editando, vale a última edição e o histórico mostra quem mudou.
- Filtro **Ativas** e **Concluídas**. A missão de uma vez só fica em Ativas enquanto espera (com o selo “Aguardando” quando foi enviada) ou foi devolvida. Concluída (aprovada ou, sem confirmação, quando o jogador termina), ela passa para Concluídas com a data e quem aprovou; não dá para remover, porque faz parte do histórico. “Usar de novo” copia a missão para o formulário de Nova missão.
- Missão **Só uma vez** tem o campo **Data**, que já vem com hoje e aceita até 3 meses à frente. Antes da data, o jogador não vê nada e a lista mostra o selo “Começa em 10 de jan”. Opção **Vale só neste dia**, desligada por padrão: desligada, a partir da data a missão fica no Meu dia até ser feita (“Quando puder” nos dias seguintes); ligada, aparece só na data com a etiqueta “Só hoje” e, se não for feita, encerra no fim do dia como “não feita”, só no histórico do Guardião.

**US-D03 · Validar** Como Guardião, quero aprovar missões uma a uma ou em lote, para dar retorno rápido.

- Ver foto, ouvir áudio ou ler a frase; aprovar com recado de parabéns opcional ou devolver com recado.
- No app, o recado aparece como “Recado · Mãe Ana” e a aprovação como “Mãe Ana aprovou” (relação + primeiro nome; com Outro, só o nome). O mesmo vale em Novidades, em Conquistas e na Dica do Guardião, que aparece como “Dica · Mãe Ana: …”.
- Se outro Guardião já confirmou, o card mostra quem e quando. Missão esperando mostra há quantos dias espera; depois de 7 dias sem resposta, o card mostra “A prova expirou. Para proteger a privacidade do jogador, fotos e áudios são apagados depois de 7 dias sem resposta” e ainda dá para aprovar ou devolver.
- A fila mostra só o que espera. Aprovada ou devolvida, a missão sai da fila (aviso “Desfazer” por 5 segundos; depois, é definitivo) e vai para **Validadas hoje**, que vem fechado, com Elogiar (um recado por missão, de 2 a 280 letras, só em missão concluída; se a aprovação já teve recado, não dá para elogiar de novo; o jogador recebe em Novidades como “Recado · Mãe Ana” com o texto); inclui as aprovadas por outro Guardião. Link “Ver histórico completo” para Acompanhamento. Pedidos da loja e sugestões seguem a mesma regra.
- Aprovar em lote: o botão mostra de quem são (“Aprovar selecionadas (Lia 2, Theo 1)”); um só aviso “Desfazer · 5 s” desfaz o lote inteiro, e depois disso todas ficam definitivas. Missão com a prova expirada fica fora da seleção e é vista uma a uma.
- Visão geral: o cartão do chefe de cada jogador mostra vida (x de 3 a 10, com barra) e a habilidade, “Derrotado!” ou “Semana de descanso” com link para Missões.
- Sugestões: aprovar definindo dificuldade, moedas, dia e período, ou Fica para outra vez.
- Pedidos da loja: marcar como entregue ou recusar com recado obrigatório (as moedas voltam). É o único lugar do painel com essas ações: a tela Loja fica só com o catálogo e não mostra pedidos. Pedido entregue, recusado ou cancelado pelo jogador vai para “Resolvidos hoje” (fechado); os dias anteriores ficam em Acompanhamento › Histórico de moedas.
- Sugestões: aprovada ou “fica para outra vez” sai da fila e vai para **Respondidas hoje** (fechado, só o dia). Não há histórico de sugestões no painel: as aprovadas viram missões (em Missões) e o jogador vê todas as respostas em Minhas ideias.

**US-D04 · Alertas** Como Guardião, quero uma central de avisos, para não perder um pedido de ajuda.

- Três grupos: “Precisa de você” (pedido de ajuda sem resposta e “Quero conversar”, que sai com “Já conversamos”; ficam até alguém resolver, mesmo depois de 7 dias), “Para saber” (escola, pedido cancelado, lembrete de missões esperando e outros avisos; somem ao marcar como lido ou quando a data passa) e “Anteriores”, fechado, com os respondidos ou lidos dos últimos 7 dias. Missões e pedidos da loja esperando não entram na lista: ficam no Validar e na Visão geral. A única exceção são os lembretes de sexta e domingo: às 7h entra em “Para saber” um aviso só (“4 missões esperando você”), com o número calculado na hora, que leva ao Validar e some quando não há mais nada esperando ou quando o dia acaba. “Lido” é de cada Guardião; “resolvido” (ajuda respondida ou marcada como resolvida, “Já conversamos”) vale para todos, e o card mostra quem resolveu (“Respondido por Pai Carlos”). Se o jogador terminar a missão antes da resposta, o pedido de ajuda continua lá com a etiqueta “Já terminou a missão”, e o Guardião ainda pode responder ou marcar como resolvido. Depois de 7 dias sem resposta, o recado de voz da ajuda é apagado e o card mostra “O recado de voz expirou”. No topo, um resumo das pendências, o mesmo “Esperando você” da Visão geral (pedidos de ajuda, missões para validar, pedidos da loja e sugestões, com links); o resumo não entra na lista nem tem lido. Ele também aparece na Área do Guardião do celular. A tela não tem preferências de aviso. Filtro por ajuda, escola, loja e combinados; lido e não lido.
- Resposta rápida ao pedido de ajuda; chega em tempo real.

**US-D05 · Agenda escolar** Como Guardião, quero cadastrar provas e entregas, para o jogador se preparar.

- Data, horário, para quem e aviso (no dia, 1 ou 2 dias antes). Título de 3 a 40 letras; data de hoje até 3 meses à frente.
- Prova pode criar missão de estudo nos 2 dias antes: “Estudar: \<título do item>” (ex.: “Estudar: Prova de Ciências”), 20 min, Estudos (Intelecto no 11+), média (15 XP), 10 moedas, à tarde, conta na hora e vale só naquele dia. Etapas: “Separe o caderno e o livro”, “Leia e marque o mais importante”, “Explique em voz alta o que lembrou”. Prova amanhã cria só a missão de hoje; prova hoje, nenhuma. O Meu dia mostra os itens dos próximos 7 dias (“em 5 dias”), para uma prova distante não ocupar a tela todo dia.
- Cada item tem **Editar** (abre o formulário preenchido; a mudança aparece no Meu dia na hora; mudar a data de uma prova move só o estudo por fazer, com as mesmas regras de prova amanhã ou hoje; o que já foi feito fica, e estudo por fazer em dia que já passou é apagado. Missão de estudo apagada em Missões não volta ao mudar só o nome ou a hora da prova) e Remover com Desfazer, que fica 5 segundos na tela antes de ir para o banco.
- Ao passar a data, o item sai do Meu dia e vai para **Já passaram**, que vem fechado e mostra os últimos 30 dias (data, tipo, jogador, quem cadastrou e, nas provas, quantos dias de estudo foram feitos). Item que já passou não se edita: “Usar de novo” copia para Novo na agenda. Depois de 30 dias, o item é apagado do banco pela rotina diária.
- Sem rotina para mostrar e esconder: o Meu dia busca itens dos próximos 7 dias, e “Já passaram” busca os de até 30 dias atrás. As missões de estudo da prova são criadas ao salvar, já com as datas dos 2 dias antes. Os avisos (“1 dia antes”, “2 dias antes”) saem da rotina diária das 7h (ver US-B06). Item criado depois do horário do aviso é avisado na manhã seguinte; se essa manhã já for depois do item, não avisa. Alerta para os Guardiões: “Amanhã: Levar uma foto” / “Entrega de Lia. Já aparece no Meu dia.” Sino do jogador: “Escola: Prova de Ciências, quinta, 17/12, às 08:00” (sem horário, só a data).

**US-D06 · Combinados** Como Guardião, quero registrar combinados com consequências justas, para educar sem punir.

- Só salva depois de conferir os 4 critérios: relacionado, respeitoso, razoável e útil.
- “Mostrar para o jogador antes” vem ligado. Ligado, o combinado novo vale a partir de amanhã; desligado, vale já. Nos dois casos o jogador recebe o aviso e vê o combinado na hora.
- Lista **Para a reunião de família**: rascunhos e pedidos “Quero conversar”, com Ativar, Descartar, Editar combinado e Manter como está.
- Cada combinado com **Editar**, **Pausar/Retomar** e **Encerrar** (confirmação; vai para o histórico). Editar pede os 4 critérios de novo, vale a partir do dia seguinte e avisa o jogador.
- No formulário de edição, atalho “Prefere conversar antes? Levar para a reunião”.
- **Histórico** na própria tela (abre e fecha), só para Guardiões: combinado, jogador, consequência, período em que valeu e quem encerrou. “Usar de novo” copia para Novo combinado, que passa pelos 4 critérios.

**US-D07 · Loja de recompensas** Como Guardião, quero cadastrar recompensas com preço justo, para a loja motivar sem exagero.

- Para quem, categoria, preço (com a conta de quantos dias de missões dá) e limite de trocas.
- Pausar ou remover; prévia de como aparece na loja.

**US-D08 · Acompanhamento** Como Guardião, quero ver a semana de cada jogador, para conversar sobre o progresso.

- Tabela por dia (feitas/total, aguardando, devolvidas, não feitas), filtro por jogador e troca de semana. “Feitas” são as que já valem (confirmadas ou de só marcar); “aguardando” conta separado; a estrela do dia soma as duas. Devolvida não é “não feita”: entra no total do dia, não em feitas, e aparece como “1 devolvida”, em laranja. Missão de uma vez só conta no dia em que foi feita; ainda por fazer, só aparece no dia dela. “Não feita” é a missão que se repete e encerrou sem ser feita, em cinza e sem X; a de uma vez só não entra aí: continua pendente, para depois, até ser feita. A Visão geral usa os mesmos nomes.
- Histórico de moedas com filtro (ganhos e trocas) e quem fez. Quem saiu da guilda ou excluiu a conta aparece como “Ex-Guardião”, igual ao histórico da guilda; missão de só marcar mostra “Contou na hora”. Não existe ajuste de moedas.
- A semana sempre vai de segunda a domingo (a mesma do chefe e do fechamento). A coluna de hoje aparece como “Hoje, seg 14”; dias que ainda não chegaram mostram “—”. As setas trocam para as semanas anteriores.
- O histórico de moedas segue a mesma semana escolhida nas setas (título “Histórico de moedas · 14 a 20 de dez”). Os filtros de jogador e de tipo continuam valendo dentro da semana.

## Regras do jogo e controles

Esta tabela reúne todas as regras do Ludomus num lugar só. A coluna Frente diz quem implementa; quando aparecem duas, a primeira faz a regra no banco e a outra mostra na tela.

### Missões e pontos

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| Estados da missão: pendente → feita (conta na hora) ou aguardando confirmação → aprovada ou devolvida com recado | App e web | Dev 1, Dev 2, Dev 5 | US-B03, US-J02, US-D03 |
| Missão que se repete e não foi feita encerra no fim do dia como “não feita”, só no histórico do Guardião: a criança não vê X nem perde nada, e no dia seguinte ela vem de novo. Missão de uma vez só fica “para depois” e não tem prazo: continua no Meu dia, de uma semana para a outra, até ser feita ou até o Guardião remover em Missões (ex.: plantar uma muda). Depois de concluída, sai das ativas e vai para Concluídas, com “Usar de novo”. O Guardião escolhe a data (já vem com hoje) e ligar “Vale só neste dia”: aí a missão aparece só naquela data, com “Só hoje”, conta para a estrela daquele dia e, se não for feita, encerra como “não feita”, como as que se repetem | App | Dev 1, Dev 2 | US-B03, US-J01 |
| Estrela do dia: 75% das missões do dia, arredondando, mínimo 1 (2 → 2; 3 → 2; 4 → 3; 5 → 4; 6 → 5). Regra fixa: o Guardião não muda. O contador para na meta (ex.: 3/3); missões além dela seguem dando XP e moedas, mas não dão segunda estrela. A missão conta para a estrela quando é feita ou enviada, no dia em que a criança fez, sem esperar a aprovação; devolver não tira a estrela e refazer não conta de novo. A missão de uma vez só entra no total só no dia em que foi marcada; nos dias seguintes é extra: feita, conta como feita e ajuda a chegar na meta; não feita, não muda o total (ex.: 4 missões hoje e a muda de feijão de ontem → meta 3 sobre 4). Dia em que só há missões de uma vez só que ficaram de antes (uma ou mais): não é dia livre; meta 1, e a primeira feita já dá a estrela | App | Dev 1, Dev 2 | US-B03, US-J01 |
| XP pela dificuldade (fácil 10, média 15, difícil 20, desafio 25), soma na habilidade e nunca diminui. Subir do nível n para o n+1 custa 100 × n XP (habilidades: 50 × n) | App e web | Dev 1 | US-B03 |
| Estrelas compram acessórios do herói; moedas compram recompensas da loja | App | Dev 2 | US-J06, US-J07 |
| Moedas e XP só entram quando a missão é aprovada (nas de só marcar, na hora); devolver não tira nada. Estrela do dia e chefe contam já no envio | App e web | Dev 1 | US-B03 |
| Missão devolvida volta ao Meu dia com a etiqueta “Para revisar” e o recado à mostra, e pode ser refeita quantas vezes for preciso. Missão que se repete só pode ser refeita no próprio dia: se o dia acabar, ela encerra como “devolvida” (nunca “não feita”, porque a criança fez), sem moedas e sem tirar nada, e o recado aparece como “Dica do Guardião” na próxima vez que a missão vier (nunca duas iguais no mesmo dia). Isso vale também quando o Guardião devolve no dia seguinte: a missão de ontem não volta ao Meu dia e fica só no histórico como “devolvida”; o recado chega na hora em Novidades (“O Guardião pediu para revisar: Arrumar a cama”) e, se a mesma missão estiver no dia de hoje, a Dica do Guardião já aparece nela; se não estiver, fica guardada para a próxima vez. Missão de uma vez só fica no Meu dia até ser refeita, sem prazo, ou até o Guardião remover em Missões. A estrela do dia e o chefe já contaram quando a missão foi enviada: devolver não tira, e refazer não conta de novo | App e web | Dev 1, Dev 2 | US-B03, US-J01 |
| Aprovar é definitivo. Ao aprovar ou devolver, o aviso “Desfazer” fica 5 segundos na tela e só depois a ação vai para o banco; desfeita ali, nada chegou ao jogador. Depois disso não há estorno nem ajuste: moedas que entraram não saem. Aprovar duas vezes a mesma missão (dois Guardiões ao mesmo tempo) conta uma vez só | Web | Dev 1, Dev 5 | US-B03, US-D03 |
| Dois Guardiões aprovando a mesma missão: vale a primeira, os pontos contam uma vez e o card mostra quem aprovou | Web e celular | Dev 1 | US-B03 |
| Autonomia: a missão continua dando XP, para de dar moedas e o jogador ganha o selo “Já sei fazer sozinho”. Só para missão que se repete, vale para todos os jogadores dela e de hoje em diante (o que já foi enviado mantém as moedas); desfazer volta a dar moedas e tira só o selo | Web e app | Dev 1, Dev 5 | US-B03, US-D02 |
| Comprovação escolhida por missão: só marcar, foto, frase ou áudio (áudio sugerido para menores de 8) | Web e app | Dev 5, Dev 2 | US-D02, US-J03 |
| Pedir ajuda não muda o estado da missão nem os pontos | App | Dev 2 | US-J09 |
| Editar ou apagar uma missão vale só daqui para frente: o que já foi feito e aprovado não muda, e apagar não tira moedas ganhas | Web | Dev 1, Dev 5 | US-B03, US-D02 |
| Dois Guardiões editando a mesma missão: vale a última edição, e o histórico mostra quem mudou o quê | Web | Dev 1, Dev 5 | US-D02 |
| O “dia” (estrela do dia, chefe da semana, fechamento da semana no domingo às 23h59) segue sempre o horário de Brasília (America/Sao\_Paulo). As datas ficam em UTC no banco e o fuso fica numa constante única, para virar opção da guilda no futuro se precisar | Tudo | Dev 1, Dev 4 | US-B01, US-W04 |

### Chefe, baú e loja

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| 4 chefes em rodízio; só missões da habilidade do chefe tiram vida, quando são feitas ou enviadas (sem esperar a aprovação; devolvida não devolve a vida). Vida = 80% das missões dessa habilidade na semana, arredondando para cima, mínimo 3, máximo 10, recalculada quando entra ou sai missão da habilidade (nova aumenta, removida diminui). A vida nunca passa do número de missões da habilidade na semana (com 2, a vida é 2). O dano feito continua; se a vida ficar igual ou menor que o dano, o chefe é derrotado; derrotado não volta. Sem nenhuma missão da habilidade e sem dano, o chefe sai e o próximo do rodízio com 3 missões aparece na hora (ou “Sem chefe por enquanto”); o que saiu não volta na semana, e o rodízio segue a partir do novo | App | Dev 1, Dev 2 | US-B04, US-J05 |
| Habilidade de cada chefe (até 10 / 11+): Cogumelo do Depois = Cuidado / Ordem; Monstro da Bagunça = Organização / Ordem; Sofá Gigante = Cuidado / Vigor; Nuvem da Distração = Estudos / Intelecto | App | Dev 1 | US-B04 |
| O rodízio pula a habilidade com menos de 3 missões na semana; nenhuma com 3 = semana de descanso, sem chefe. Sem chefe (primeiro cadastro no meio da semana ou descanso), ele aparece assim que uma habilidade chegar a 3 missões no resto da semana. Chefe não derrotado até domingo só vai embora, sem tirar nada | App | Dev 1 | US-B04 |
| Baú do chefe sempre com 5 estrelas: sem sorteio e nunca vendido (ECA Digital, Lei 15.211/2025) | App | Dev 1, Dev 2 | US-B04, US-J05 |
| Itens raros do herói liberados por nível e comprados com estrelas: óculos (nível 7, 25), brinco (8, 30), chapéu de cogumelo (9, 35), espada (10, 40), dentinho de morcego (11, 45), gravata-borboleta (12, 50, só no Faísca) | App | Dev 2 | US-J06 |
| Troca na loja pede confirmação, vira pedido “Aguardando o Guardião” e o botão trava depois do toque | App | Dev 1, Dev 2 | US-B05, US-J07 |
| Limite de trocas por recompensa: sem limite, 1 por semana ou 1 por mês | Web | Dev 1, Dev 5 | US-B05, US-D07 |
| O Guardião pode recusar um pedido da loja com recado, só pelo Validar; as moedas voltam na hora e o extrato mostra “pedido recusado, moedas devolvidas” | Web e app | Dev 1, Dev 5, Dev 2 | US-B05, US-D03, US-J07 |
| O jogador pode cancelar um pedido enquanto ele ainda espera o Guardião; as moedas voltam na hora | App | Dev 1, Dev 2 | US-B05, US-J07 |

### Autonomia e respeito ao jogador

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| Nunca punir: nada tira moedas, estrelas ou XP; dia sem estrela fica neutro | Tudo | Todas | Definição de pronto |
| Sem ranking e sem sequência de dias que zera | Tudo | Todas | Definição de pronto |
| Sugestão de missão só vira missão depois de aprovada; o Guardião define XP, moedas, dia e período; a resposta chega ao jogador em Novidades | App e web | Dev 1, Dev 2, Dev 5 | US-B05, US-J08, US-D03 |
| Eu escolho: 1 entre 3 opções, ou mudar a ordem do período; o link aparece no período aberto na tela com 2 ou mais missões por fazer e some quando a primeira é feita; a ordem vale só para hoje. A escolha pode ser trocada até fazer; Eu escolho não vira autonomia | App e web | Dev 2, Dev 5 | US-J10, US-D02 |
| Combinado só salva depois dos 4 critérios (relacionado, respeitoso, razoável, útil) e vai para o jogador ver antes | Web | Dev 5 | US-D06 |
| “Quero conversar” num combinado vira alerta para o Guardião | App e web | Dev 2, Dev 5 | US-J10, US-D04 |
| “Levar para a reunião de família” salva o combinado como rascunho, sem valer e sem os 4 critérios; o “Quero conversar” do jogador entra na mesma lista | Web e app | Dev 5, Dev 2 | US-D06, US-J10 |
| Ativar um rascunho ou editar um combinado pede os 4 critérios de novo; a mudança vale a partir do dia seguinte e o jogador recebe o aviso “Mudou hoje” antes | Web e app | Dev 5, Dev 2, Dev 1 | US-D06, US-J10 |
| Combinado pode ser pausado (aparece como pausado no app), retomado ou encerrado (sai do app e fica no histórico); nada disso apaga o que já aconteceu | Web e app | Dev 5, Dev 1 | US-D06 |
| Enquanto um pedido “Quero conversar” espera, o combinado continua valendo como está; “Manter como está” avisa o jogador que vocês conversaram | Web e app | Dev 5, Dev 2 | US-D06, US-J10 |
| Missão passo a passo: o tempo é só um guia; acabou, o app oferece mais minutos; dá para pausar | App | Dev 2 | US-J09 |
| Modo foco: os avisos do Ludomus ficam pausados até sair do foco (os do celular não; a tela diz “Avisos do Ludomus pausados”) | App | Dev 2 | US-J09 |
| O estilo inicial do herói vem da faixa de idade; o jogador troca Fofo ou Radical quando quiser, sem mudar nível nem itens | App | Dev 2 | US-J06 |

### Acesso, aparelhos e sessão

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| Cada Guardião vê só as guildas em que tem vínculo; o banco filtra por `guilda_id` (RLS) | Tudo | Dev 1 | US-B01 |
| Um jogador pertence a uma guilda só; uma guilda nunca fica sem Guardião | Web | Dev 1, Dev 4 | US-B01, US-W09 |
| Todos os Guardiões da guilda têm as mesmas permissões | Web | Dev 1 | US-B01 |
| Convite vale 7 dias, só para o e-mail convidado; quem já tem conta aceita sem sair dela | Web | Dev 1, Dev 4 | US-B02, US-W04 |
| Cada aparelho pertence a uma guilda só, escolhida na configuração (pergunta só aparece para quem está em 2 ou mais guildas; o QR code já traz a guilda); o jogador nunca vê seletor de guilda | App | Dev 1, Dev 3 | US-B07, US-E02 |
| Jogador entra sem e-mail: senha de 3 figuras (até 10) ou PIN de 4 números (11+); esqueceu, o Guardião troca | App e web | Dev 1, Dev 3, Dev 4 | US-B07, US-E03, US-W06 |
| Celular do jogador só pelo QR code ou código de 6 caracteres gerado no painel, válido por 10 minutos e uma vez só; a Área do Guardião aparece no mesmo lugar de sempre e, nele, só troca o jogador ou desconecta (validar e alertas ficam no celular do Guardião ou na web). QR de outra guilda num aparelho já conectado equivale a trocar a guilda: pede o PIN de um Guardião da guilda atual e avisa os Guardiões dela | App e web | Dev 1, Dev 3, Dev 4 | US-B07, US-E04, US-W06 |
| O botão Área do Guardião fica no mesmo lugar em todo celular. O PIN de 6 números é da conta do Guardião: criado uma vez, vale em qualquer celular da guilda, inclusive o do jogador; “Esqueci o PIN” pede e-mail e senha | App e backend | Dev 3, Dev 1 | US-E04, US-E05 |
| PIN do Guardião: 6 números, diferente do PIN do jogador; 3 erros pedem 1 minuto; esqueceu, entra com e-mail e senha | App | Dev 1, Dev 3 | US-B07, US-E05 |
| Mais de um Guardião no aparelho: “Quem é você?” antes do PIN, para o histórico saber quem confirmou. Só Guardiões da guilda do aparelho abrem a Área do Guardião; conta de outra guilda recebe aviso e o caminho do convite. O login de quem está em várias guildas não muda a guilda do aparelho. Trocar a guilda ou desconectar pede o PIN de um Guardião da guilda atual | App | Dev 3 | US-E05 |
| Sessão: no celular da família o jogador sai após 5 min parado; no celular do jogador a senha volta após 1 h fechado. A missão aberta não se perde | App | Dev 3 | US-E02 |
| Área do Guardião fecha sozinha ao sair | App | Dev 3 | US-E05 |
| Sem notificação push nesta versão: tudo fica na central de alertas, com resumo das pendências no topo e atualizada em tempo real com o app ou o painel abertos | App e web | Dev 1, Dev 5 | US-B08, US-D04 |
| A Área do Guardião mostra só a guilda do aparelho; pedido de ajuda de outra guilda aparece no painel web | Celular do Guardião | Dev 3 | US-E06 |

### Dados e privacidade (LGPD e ECA Digital)

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| Jogador só com nome e faixa de idade, nunca data de nascimento | Web | Dev 4 | US-W06 |
| Foto da tarefa, nunca da criança; só os Guardiões veem | App | Dev 2 | US-J03 |
| Foto e áudio apagados ao aprovar ou devolver; recado de voz da ajuda apagado ao responder ou depois de 7 dias sem resposta; a frase escrita fica guardada. Missão sem resposta: lembretes ao Guardião na sexta e no domingo de manhã; não há aprovação automática, só o Guardião aprova. A prova nunca fica mais de 7 dias: depois disso o arquivo é apagado e a missão continua esperando, com o aviso “A prova expirou” | Tudo | Dev 1 | US-B06 |
| Quem cria a conta é sempre um adulto, com aceite da LGPD | Web | Dev 4 | US-W03 |
| Baixar os dados do jogador antes de excluir; excluir apaga na hora e as cópias de segurança somem em até 30 dias | Web | Dev 1, Dev 4 | US-B09, US-W09 |
| Quem sai da guilda ou exclui a conta aparece como “Ex-Guardião” no histórico | Web | Dev 1 | US-B09 |
| Sem compra com dinheiro de verdade e sem caixa de recompensa | Tudo | Todas | US-B04 |

### Segurança

| Regra | Onde vale | Frente | História |
| --- | --- | --- | --- |
| Biometria só no celular pessoal: ao criar o PIN, o Guardião diz se o celular é “Só meu” ou “Também das crianças”; no segundo caso, só o PIN abre a Área do Guardião | App | Dev 3 | US-E05 |
| Senha de figuras e PIN do jogador só funcionam num aparelho conectado à guilda; 5 erros pedem 1 minuto, contados no servidor | App | Dev 1, Dev 3 | US-B07, US-E03 |
| Token do aparelho no armazenamento seguro do sistema (Keychain ou Keystore); desconectar pelo web invalida na hora | App | Dev 1, Dev 3 | US-B11 |
| A chave de administrador do Supabase nunca fica no app nem no web; toda Edge Function confere se quem chamou é Guardião daquela guilda | Backend | Dev 1 | US-B11 |
| Foto de prova: localização e outros metadados (EXIF) apagados no app antes do envio; a foto nunca vai para a galeria | App | Dev 2 | US-J03 |
| Foto e áudio abertos só por link assinado que expira em poucos minutos, nunca por link público | Web e app | Dev 1 | US-B06 |
| Arquivos com limite de tipo e tamanho: foto até 5 MB, áudio até 60 segundos | App e backend | Dev 1, Dev 2 | US-B06 |
| Textos livres (frase, sugestão, recado) com limite de caracteres e limpeza contra código antes de mostrar no painel; até 3 ideias esperando o Guardião ao mesmo tempo, por jogador (US-J08) | App, web e backend | Dev 1 | US-B05 |
| E-mail ao Guardião quando a conta entra num aparelho novo (via `registrar_entrada`) ou quando a entrada não se identifica em 5 minutos; “sair de todos os aparelhos” no web; trocar a senha encerra as outras sessões; registro de entradas por 6 meses | Web | Dev 1, Dev 4 | US-B11, US-W07 |
| Login no web: depois de várias senhas erradas, captcha ou espera | Web | Dev 1, Dev 4 | US-W03 |
| Remover outro Guardião avisa todos os Guardiões e fica no histórico; nunca é possível remover o último | Web | Dev 1, Dev 4 | US-B01, US-W07 |
| Ao adicionar jogador, quem cadastra confirma ser responsável legal ou ter autorização (LGPD art. 14); sem isso, não salva | Web | Dev 4 | US-W06 |
| Guarda dos dados: histórico de missões e moedas, pedidos da loja, ideias respondidas, novidades e alertas por 12 meses (moedas viram “saldo anterior” e XP vira soma por habilidade); registros de segurança (login, PIN, desconexões), códigos de conexão e convites não aceitos por 6 meses; o que está aberto nunca é apagado | Backend | Dev 1 | US-B12 |
| Sem anúncios, sem ferramentas de análise que criem perfil da criança, sem bibliotecas de terceiros que coletem dados | Tudo | Todas | Definição de pronto |
| Sem notificações no celular nesta versão, nem para o jogador; o lembrete da agenda aparece no sino do Meu dia. Nunca há aviso do tipo “volte para o app” | App | Dev 1, Dev 3 | US-B08 |
| Estrela do dia, prazos e chefe usam a hora do servidor; mudar a data do celular não muda nada | Tudo | Dev 1 | US-B03 |
| QR code vale 10 minutos e uma vez só | App e web | Dev 1 | US-B07 |

## Definição de pronto

Uma história só está pronta quando passa por todos os itens abaixo, em qualquer frente.

- [ ] A tela confere com o protótipo (textos, estados vazios e de erro incluídos).
- [ ] Os dados vêm do Supabase, não de valores fixos no código.
- [ ] Nunca pune: nada tira moedas, estrelas ou XP do jogador; dia sem missão fica neutro, sem X.
- [ ] Sem ranking e sem comparar jogadores. Sem anúncios, sem ferramentas de análise que criem perfil da criança e sem bibliotecas de terceiros que coletem dados.
- [ ] Dados mínimos: jogador só com nome e faixa de idade; foto e áudio apagados depois da validação.
- [ ] Acessibilidade: botões com no mínimo 44 px, textos alternativos e contraste conferido.
- [ ] Vocabulário: guilda, Guardião, jogador, missão e loja, iguais no app e no web.
- [ ] Revisado por outra pessoa da equipe antes de juntar na branch principal.

## Próximas versões

Fica fora desta entrega, para não aumentar o escopo:

- Entrar com Google (Guardião). Nesta versão, toda conta tem e-mail e senha.
- Notificações no celular (push, com Firebase Cloud Messaging), no celular “Só meu” do Guardião. Nesta versão, tudo fica na central de alertas; pelas regras do hackathon, push é opcional.

## Glossário

| Termo | O que é |
| --- | --- |
| Guilda | A família no app (ex.: Guilda Souza). Um jogador pertence a uma guilda só. |
| Guardião | Adulto que cuida dos jogadores: mãe, pai, avó, tio, professor. Todos com as mesmas permissões. |
| Jogador | A criança ou o adolescente, de 6 a 18 anos. |
| Faixa de idade | Até 10 anos (Faísca, verde) ou 11 anos ou mais (Brasa, roxo). |
| Missão | Uma tarefa da rotina. Pode contar na hora ou precisar de confirmação, com ou sem prova. |
| Prova | Foto, áudio ou frase que o jogador envia. Foto e áudio são apagados depois da validação. |
| Estrela do dia | Ganha ao completar 75% das missões do dia. Compra acessórios do herói. |
| Moedas | Ganhas nas missões. Compram recompensas da loja. |
| XP | Vem da dificuldade da missão, soma na habilidade e nunca diminui. |
| Chefe da semana | Inimigo que perde vida com as missões da habilidade dele. Derrotado dá baú fixo de 5 estrelas. |
| Autonomia | Missão que o jogador já domina: continua dando XP, para de dar moedas. |
| Combinado | Acordo com consequência justa, que passa pelos 4 critérios da Disciplina Positiva. |
| Área do Guardião | Parte do app para o adulto: alertas e confirmação de missões, protegida por PIN. |

# Ludomus

App de rotina gamificada para famílias com jogadores de 6 a 18 anos (FIAP School · Hackathon Fase 5 da Pós Tech).
Slogan: "jogue junto, cresça do seu jeito". Documento completo de requisitos e histórias: `docs/` (divisão da equipe, histórias de usuário e arquitetura).

## Princípio do produto (vale para todo código)

Nada é tirado do jogador. Sem castigo, sem sorteio, sem ranking e sem sequência que zera.
A recompensa vem do domínio de habilidades, não da quantidade de missões.
Se uma mudança contrariar isso, pare e pergunte antes de implementar.

## Vocabulário

- **Guilda**: a família. **Guardião**: responsável (mãe, pai, avó, outro). **Jogador**: a criança ou adolescente.
- Faixas: **até 10 anos** (herói Faísca, tema `kid`) e **11+** (herói Brasa, tema `teen`). Painel web: tema `web`.
- Missão, estrela do dia, XP, habilidade, moedas, loja, chefe da semana, baú, combinados, autonomia.

## Stack

| Camada | Tecnologia | Papel |
|---|---|---|
| App | Flutter (Dart) | App do jogador e Área do Guardião no celular |
| Web | Next.js (TypeScript, App Router) | Painel do Guardião |
| Backend | Supabase | Postgres + RLS por guilda, Auth, Storage, Realtime, Edge Functions, Cron |

Projeto Supabase: `slwtpmummxeqvhkxrevm` (região São Paulo).

## Estrutura do repositório

```
apps/mobile/          Flutter: lib/core/ (cliente Supabase, sessão, fila offline, fuso, rotas, ui) e lib/features/<módulo>/
apps/web/             Next.js: src/core/ e src/features/<módulo>/
supabase/migrations/  esquema, RLS e funções das regras
supabase/functions/   Edge Functions: login por PIN, conexão por QR, rotinas do Cron
supabase/tests/       testes pgTAP das regras
supabase/seed.sql     Guilda Souza (Ana, Carlos, Rosa), Lia (até 10) e Theo (11+)
packages/design-tokens/  tokens em JSON (gera ThemeData do Flutter e variáveis CSS do Next)
docs/                 documento da equipe (.md e .pdf), protótipo de telas (docs/prototipo/), ADRs
```

## Onde consultar antes de implementar

- **Regras e histórias:** `docs/Ludomus divisão da equipe, histórias de usuário e arquitetura.md`
  (o PDF ao lado tem os diagramas). Procure pela história (ex.: `US-B07`, `US-J01`) antes de começar.
- **Visão geral do fluxo:** `docs/fluxograma.md` (Mermaid): da conta do Guardião até o que a missão rende, em uma página.
- **Telas:** `docs/prototipo/app/` (app) e `docs/prototipo/web/` (painel). Cada pasta tem um `INDICE.md`.
  `telas/<Tela>.html` mostra o visual; `fonte/<Tela>.dc.html` tem todos os estados (`sc-if`) e os links entre telas.
- **Cores, fontes e medidas:** `packages/design-tokens/ludomus-design-tokens.json`. No Flutter, use `context.cores` e `LmTokens`.
- **Se doc e protótipo divergirem:** o doc manda nas regras, o protótipo manda no visual. Pergunte antes de decidir.
- `docs/`, `docs/prototipo/` e `docs/fluxograma.md` são gerados a partir do doc, do protótipo e do fluxograma originais: não edite à mão.

## Regras de arquitetura

1. **Regras do jogo ficam no banco.** Funções SQL chamadas por RPC (ou Edge Functions quando mais complexas):
   concluir missão, aprovar, devolver com recado, pedir ajuda, estrela do dia, chefe e baú,
   extrato, autonomia, combinados, troca e cancelamento na loja.
   App e web **nunca calculam pontos**; no cliente ficam só validação de formulário, estado da tela e preferências visuais.
2. **Clean Architecture por módulo** nos dois clientes: presentation → domain ← data.
   O domínio não conhece Flutter, Next.js nem Supabase; a camada de dados implementa as interfaces do domínio.
3. **Feature-first:** um módulo não importa outro diretamente; o que é comum vai para `core` ou para os componentes.
4. **Componentes antes das telas**, todos a partir dos tokens de `packages/design-tokens`. Uma tela com vários estados é
   um componente só com estados, nunca uma cópia por estado.
   **Contraste:** texto sobre cor usa `cores.acao` + `cores.sobreAcao` (4,5:1 ou mais); `primaria` do Faísca (#5bb34a) é só para barras, ícones e bordas. Temas escuro e alto contraste, as 3 fontes e os 4 tamanhos de letra vêm de `LudomusTheme.para(faixa, prefs: ...)`.
   **Sem valor fixo:** toda cor, tamanho de letra, raio e espaço vem de `LmTokens` ou de `context.cores`, nunca um valor fixo. Heróis, moeda, estrela e baú são arquivos SVG, não montados com tokens.
5. Flutter: Riverpod para estado e injeção, modelos com `freezed`. Next.js: Server Components para leitura,
   TanStack Query no cliente, tipos gerados com `supabase gen types`.

## Regras do Supabase

- **Tudo por migration** (`npx supabase migration new <nome>`). Nunca criar nada só pelo painel.
- **RLS em toda tabela desde a migration que a cria.** Toda tabela de jogo tem `guilda_id`; só lê quem tem vínculo com a guilda.
- Datas como `timestamptz`; funções e rotinas convertem para `America/Sao_Paulo`.
- Extrato de moedas é feito de lançamentos, nunca um saldo solto. Lançamento negativo só na troca na loja
  (não existe estorno nem ajuste). O saldo nunca fica negativo.
- Rotinas do Cron sempre idempotentes (rodar de novo não duplica nada).
- Fotos e áudios de prova em bucket privado por guilda, link assinado, apagados do Storage na validação ou depois de 7 dias sem resposta.
- **Segredos:** a chave de serviço (service_role / secret) só no servidor e nas Edge Functions. Nunca no Flutter,
  no Next.js, no repositório ou em logs. Arquivos `.env*` ficam no `.gitignore`.

## Regras de negócio principais

- Estrela do dia: 75% das missões do dia, arredondando, mínimo 1.
- XP pela dificuldade (fácil 10, média 15, difícil 20, desafio 25); XP nunca diminui.
- Aprovar é definitivo: o "Desfazer" aparece só por 5 segundos no aviso da tela, antes de a aprovação ir para o banco. Não existe estorno nem ajuste de moedas; o único lançamento negativo é a troca na loja.
- Aprovar duas vezes a mesma missão conta uma vez só; o histórico mostra quem aprovou.
- Missão com autonomia dá XP e não dá moedas. Só para missão que se repete; vale para todos os jogadores dela e de hoje em diante (o já enviado mantém as moedas). Desfazer volta a dar moedas e tira só o selo, sem aviso. Ao virar autonomia, Novidades mostra: Novo selo "Já sei fazer sozinho" (sempre no masculino). No Meu dia, mostra o XP no lugar das moedas.
- "Quase lá" em Conquistas: das últimas 14 vezes que a missão veio, quantas foram feitas no dia, sem pedir ajuda e sem devolução; aparece a partir de 10, só para missão que se repete e ainda não é autonomia; mostra a mais perto de 14. O mesmo número aparece no web, em Missões, embaixo de "Virou autonomia".
- Medalhas (8): Primeira missão, 7 estrelas (no total), Semana cheia (estrela em 5 dias da mesma semana), Primeiro chefe, Caçador de chefes (cada chefe do rodízio uma vez), Ideia aprovada, 10 de estudos (habilidade Estudos; no 11+, "10 de intelecto") e 50 missões. Contam só missões confirmadas; a medalha é guardada ao ganhar e fica para sempre.
- Medalha ganha avisa em Novidades ("Medalha nova: 7 estrelas!"; 11+ sem exclamação). "Faltam N" só em 7 estrelas, 10 de estudos, 50 missões e Caçador de chefes. Recordes: "Melhor semana" = maior número de estrelas do dia numa semana (até 7, sem as do baú); "Mês com mais missões" = confirmadas, no mês em que foram feitas; guardados como número, só sobem. Chefes vencidos: cada chefe uma vez ("2 de 4"). Habilidades sem título (nome, nível e XP). Meu diário: missão no dia em que foi feita; de uma vez só por fazer não aparece em dia que passou.
- Elogiar (Validar): um recado por missão, 2 a 280 letras, só em missão concluída; se a aprovação já teve recado, não elogia de novo. Novidades: "Recado · Mãe Ana" com o texto; Conquistas mostra o recado mais recente.
- Acompanhamento e Visão geral: "feitas" são as que já valem (confirmadas ou de só marcar); "aguardando" conta separado; a estrela soma as duas. Devolvida não é "não feita": entra no total do dia, com nome próprio ("devolvida"). Missão de uma vez só conta no dia em que foi feita; por fazer, só aparece no dia dela. Histórico de moedas: "Ex-Guardião" para quem saiu ou excluiu a conta; só marcar mostra "Contou na hora"; não existe ajuste de moedas. "Esperando você" cita o mais antigo quando há mais de um.
- Chefe da semana: só missões da habilidade do chefe tiram vida; prêmio fixo e anunciado, sem sorteio. Vida = 80% das missões da habilidade na semana (para cima, de 3 a 10), recalculada quando entra ou sai missão dessa habilidade; a vida nunca passa do número de missões da habilidade na semana (com 2, é 2; o mínimo de 3 vale só para o chefe aparecer); o dano feito continua; se a vida ficar igual ou menor que o dano, o chefe é derrotado, e derrotado não volta; sem nenhuma missão da habilidade e sem dano, o chefe sai e o próximo do rodízio com 3 missões aparece na hora (ou "Sem chefe por enquanto"); o que saiu não volta na mesma semana, e o rodízio segue a partir do novo. Sem chefe (cadastro no meio da semana ou semana de descanso), ele aparece assim que uma habilidade tiver 3 missões no resto da semana. O domingo só manda o chefe embora e prepara o próximo.
- Estrela do dia e vida do chefe contam quando a missão é feita ou enviada (no dia em que a criança fez), sem esperar a aprovação; devolver não tira e refazer não conta de novo. Moedas e XP entram só na aprovação (nas de só marcar, na hora). Missão de uma vez só entra no total da estrela só no dia em que foi marcada; nos dias seguintes é extra (feita, conta como feita; não feita, não muda o total). Dia em que só há missões de uma vez só que ficaram de antes (uma ou mais): não é dia livre; o Meu dia mostra com "Quando puder", meta 1; a primeira feita dá a estrela; nenhuma feita, o dia fica neutro.
- Pedir ajuda não muda estado nem pontos.
- Níveis do herói: subir do nível n para o n+1 custa 100 × n XP, contados dentro do nível; habilidades em Conquistas, 50 × n.
- Para o jogador, o Guardião aparece como relação + primeiro nome ("Recado · Mãe Ana", "Avó Rosa aprovou", "Dica · Mãe Ana: …"); com Outro, só o nome. Relações: Mãe, Pai, Avó, Avô, Tia, Tio, Professora, Professor, Outro.
- Missão com foto, áudio ou frase pode ter "Pedido para o jogador" (até 80 caracteres); vazio, o app usa o texto padrão da prova e da faixa.
- Ideias: até 3 esperando o Guardião ao mesmo tempo, por jogador (não é limite por dia).
- Combinados: "Mostrar para o jogador antes" ligado faz o combinado novo valer a partir de amanhã; desligado, vale já. Nos dois casos o jogador recebe o aviso e vê o combinado.
- Minhas moedas: pedido recusado ou cancelado não entra no "Trocou"; o extrato mostra as duas linhas (a que saiu e a que voltou).
- Alertas: "Lido" é de cada Guardião; "resolvido" (ajuda respondida ou marcada, "Já conversamos") vale para todos e mostra quem resolveu. Ajuda e "Quero conversar" ficam em "Precisa de você" até alguém resolver, mesmo depois de 7 dias; os 7 dias valem para "Para saber" e "Anteriores". Lembrete de sexta e domingo às 7h é um aviso só em "Para saber", com o número calculado na hora, e some quando nada mais espera ou o dia acaba. Recado de voz da ajuda é apagado ao responder ou depois de 7 dias.
- Sair da guilda, ser removido ou excluir a conta: saem só os celulares de Guardião da pessoa; os celulares dos jogadores continuam conectados, mesmo os que ela conectou. O PIN é da conta e só é apagado se ela não estiver em outra guilda. Convites que ela mandou e ninguém aceitou são apagados. O aviso de conta excluída diz "Um Guardião", sem nome; avisos da guilda são apagados depois de 14 dias.
- Excluir jogador desconecta o celular em que ele joga (irmão no mesmo celular lê o QR de novo); celular de Guardião não é desconectado. O celular do jogador sai da lista de aparelhos.
- Guarda dos dados (rotina): com 12 meses, moedas antigas viram um lançamento "saldo anterior" e XP antigo vira soma por habilidade (saldo, XP e nível não mudam; estrelas, chefes derrotados e combinados ficam); também saem pedidos da loja, ideias respondidas, novidades e alertas. Com 6 meses saem registros de segurança, códigos de conexão e convites não aceitos. O que está aberto nunca é apagado (missão esperando o Guardião, missão de uma vez só por fazer, pedido da loja esperando, ideia esperando, ajuda sem resposta).
- Histórico da guilda: só ações de Guardiões; excluir jogador aparece sem o nome ("excluiu um jogador e os dados dele"); a mesma mudança várias vezes em 10 minutos conta uma vez.
- Segurança da conta: "Sair de todos os aparelhos" (Minha conta, web, com confirmação) encerra a conta em todo lugar; celulares "Só meu" saem das guildas; no celular da família os jogadores continuam e a Área do Guardião pede e-mail e senha de novo. Trocar a senha (também por "Esqueci minha senha") encerra as outras sessões, com o mesmo efeito nos celulares, mas sem tirar ninguém da guilda. App e web chamam registrar_entrada logo depois do login do Guardião e guardam o token; ela manda o e-mail de aparelho novo (não na entrada que cria a conta; depois de "Sair de todos", todo aparelho é novo). O aviso também sai quando uma entrada não chama registrar_entrada em 5 minutos: o login põe o aviso na fila, um job do Supabase Cron a cada minuto confere as pendentes e uma Edge Function envia o e-mail. Registro de entradas por 6 meses, fora do "Baixar meus dados".
- Login do Guardião só com e-mail e senha nesta versão; "Entrar com Google" fica para uma próxima versão.
- Sem notificação push nesta versão (push é opcional no hackathon; não precisa de Firebase). Tudo fica na central de Alertas, que tem no topo o resumo "Esperando você" (pedidos de ajuda, missões para validar, pedidos da loja e sugestões), também na Área do Guardião do celular; atualiza em tempo real com Realtime quando o app ou o painel estão abertos. "Só meu" vale só para a biometria. O lembrete da agenda para o jogador aparece no sino do Meu dia. Push fica em Próximas versões.
- Eu escolho (1 de 3): cada opção tem nome e ícone, escolhido no mesmo seletor do tipo Missão (padrão: livro; duas opções podem repetir o ícone). No app, cada opção mostra o seu ícone e a missão escolhida passa a usar o ícone da opção; na lista de Missões do painel, a missão continua com o ícone de lista (choice). O seletor tem também quebra-cabeça, halteres e bicicleta, usados pelo app.
- Mudar a ordem: só com 2 ou mais missões por fazer no período (o Eu escolho conta; missão de uma vez só que ficou de antes, "Quando puder", não conta e fica por último). Se o período começou ou o Guardião desligou com a tela aberta, ela mostra "Agora não dá para mudar a ordem. Dá para mudar antes de começar, quando o seu Guardião deixa." e "Voltar para o Meu dia". Setas 44 × 44; número 1 na cor de ação. Seed/protótipo da noite: Lia com Tomar banho, Guardar os brinquedos e Vestir o pijama; Theo com Tomar banho, Ler 10 páginas e Separar a roupa de amanhã. Ícones novos no seletor: banho (bath) e roupa (shirt).
- Agenda no Meu dia: não pertence a um período; os itens dos próximos 7 dias aparecem no fim da lista em Manhã, Tarde e Noite, no dia livre e no dia só com missões sem pressa. Título como o Guardião escreveu, sem "Escola:". Data "hoje", "amanhã" ou "em N dias"; hora só hoje e amanhã ("amanhã às 08:00"). Herói do Meu dia e das comemorações com o visual e os itens em uso (sem nenhum, sem acessório); na comemoração a espada sobe com a mão e, com skate, o herói fica um pouco menor. Nada aparece de graça: sem os óculos em uso, o Brasa comemora com uma piscadinha.
- Tela Herói: trocar estrelas por item (comum ou raro) pede confirmação ("Trocar por Óculos redondos?", "Vão sair 8 das suas 13 estrelas. O item fica com você para sempre.", "Agora não" / "Confirmar troca"), porque não há devolução; desistir não gasta nada; colocar e tirar item que já é do jogador não pede. Sem estrelas suficientes, o botão responde com "Faltam N estrelas para esse item." (não fica desativado). Item bloqueado: só a figura fica apagada, nome e nível com contraste normal. Recado concorda com o item ("Coroa é sua!", "Óculos redondos são seus!"). O tema segue a idade, não o visual. Fundo redondo das figuras sempre claro.
- Loja e Minhas moedas: recompensa no limite fica com "Trocar" desativado e "volta na segunda" (1 por semana) ou "volta no mês que vem" (1 por mês) ao lado do preço, sem barrinha. Filtros só das categorias com recompensa (Tela e jogos, Diversão, Comidinhas/Comida no 11+, Amigos, Passeios/Rolês no 11+). Loja sem recompensas: "Sua loja ainda está vazia" (11+: "A loja ainda está vazia") no lugar da lista e dos filtros. Depois de confirmar: "Pedido enviado ao seu Guardião.". "Você ainda não tem moedas" só com saldo 0 e sem pedidos. Minhas moedas: "aprovar uma missão"; semana vazia no Tudo: "Nada nesta semana."; missão de só marcar mostra só o dia ("dom 13"), sem "contou na hora".
- Conquistas: XP de cada habilidade = 50 × nível (1 = 50, 2 = 100, 3 = 150). Texto da medalha: ganha "Nome: fato em 13 de dez." (hoje/ontem: ", ontem."); não ganha "Nome: ainda não. Tenha … Faltam N." ("Falta 1."), com Faltam só em 7 estrelas, 10 de estudos/intelecto, 50 missões e Caçador de chefes. Abre na última medalha ganha (sem nenhuma, "Primeira missão"). "Já sei fazer sozinho" só com autonomia ou "Quase lá"; recado só quando existe. Datas "hoje", "ontem" ou "13 de dez", ano só se não for o atual. Letra grande: medalhas e chefes em 2 colunas. Chefe vencido com o desenho "derrotado" e fundo claro em todos os temas (Sofá #ece8fb, Nuvem #e3f2fd). Todas as telas do jogador (US-J) são da Dev 2; o Dev 3 faz só a entrada e a Área do Guardião (US-E).
- Meu diário: setas ‹ › em volta do nome do mês, como em Minhas moedas, voltam mês a mês até o mês da primeira missão do jogador (› desativada no mês atual, ‹ no primeiro); mês que passou abre no último dia; os totais do topo são do mês na tela. Abre com hoje escolhido; dia escolhido na cor de ação; dia futuro com número mais fino e apagado (escuro/alto contraste: texto suave). Dia sem missão: "Nenhuma missão neste dia." (hoje: "Nenhuma missão hoje."), sem etiqueta; dia passado com 0 feitas também sem etiqueta. Etiqueta "N feitas" com a cor da borda de fundo. Situação: Feita, Aguardando (inclusive em dia passado sem resposta), Para revisar (só hoje; depois vira Feita), Para fazer (11+: Pra fazer), Não feita. Aguardando e Para revisar contam como feitas (pontinho, totais, "N de 6", etiqueta e leitor de tela), com bolinha de contorno e ✓ na cor primária; o círculo cheio é só de Feita. Leitor de tela: dia passado com 0 feitas diz só a data. Seta desativada (aqui e em Minhas moedas): ícone na cor apagada; no alto contraste, sem o contorno do círculo. "1º de dezembro". Tela estreita: margem encolhe para manter 44 de toque; letra grande: totais empilhados e situação embaixo do nome.
- Sugerir missão e Minhas ideias: ideia que virou missão mostra a situação ("Vai aparecer amanhã à tarde" / "no sábado à tarde" / "em 28 de dez, à tarde"; "Já está no seu Meu dia, de manhã" com "Ver no Meu dia"; "Feita hoje/ontem/em 11 de dez", sem link, valendo desde o envio; prazo passado ou missão removida: só "Aprovada por Mãe Ana", nunca "não feita"); sem moedas, só XP. Envio: hoje, ontem, dia da semana (até 6 dias), "semana passada" (7 a 13), depois "em 16 de nov". Filtro sem ideia some; sem nenhuma ideia, aviso no lugar da lista com "Nova ideia" ativo. Formulário: 3 a 60 letras com contador, "Enviando..." e erro dentro do quadro mantendo o texto ("Tentar de novo"). Botão Mais sem bolinha de contagem. Textos sem supor o gênero do Guardião ("quando o Guardião responder").
- Tema escuro, tokens novos (theme.dark.kid e .teen): orangeText #ffb88a (sobre bossSoft #3d2c20; Vigor e "chefes vencidos"), pinkText #ff9bbd (sobre dangerSoft #452a2c; Cuidado), purpleSoft #2e2a45 (fundo de Estudos/Intelecto). No escuro, o ✓ de "Já sei fazer sozinho" e a inicial do recado usam onAction (#141220); a caixa de "Já sei fazer sozinho" no 11+ usa a borda #3a3648 como fundo, para se separar dos cartões (#2a2736). Depois de mudar o JSON, rode os geradores (dart run tool/gerar_tokens.dart no app; npm run tokens no web).
- Agenda escolar: título de 3 a 40 letras; data de hoje até 3 meses. Prova cria a missão "Estudar: <título>" (20 min, Estudos/Intelecto, 15 XP, 10 moedas, à tarde, conta na hora, vale só no dia, 3 etapas) nos 2 dias antes; prova amanhã cria só a de hoje, prova hoje nenhuma. Mudar a data move só o estudo por fazer; estudo apagado em Missões não volta ao mudar nome ou hora. Item passado não se edita (só "Usar de novo") e é apagado depois de 30 dias. Meu dia mostra os próximos 7 dias. Aviso criado depois das 7h sai na manhã seguinte, se ainda for antes do item. Remover tem Desfazer de 5 segundos antes de ir para o banco.
- Eu escolho: 3 opções diferentes (3 a 60 letras) que dividem habilidade, XP, moedas, confirmação, prova e pedido. O jogador escolhe no dia e troca ("Escolher outra") até fazer; devolvida refaz a mesma; no dia seguinte escolhe de novo. Não vira autonomia nem entra no "Quase lá". Dica do Guardião só na mesma opção do recado.
- Eu escolho a ordem: liberação por jogador e período, ligada ou desligada, todos os dias; não é missão (não conta para estrela, chefe nem "Quase lá"). Formulário só com "Para quem" e "Período"; em Missões, a faixa "Liberado" com Desligar. "Mudar a ordem" aparece com 2 ou mais missões por fazer no período e some quando a primeira é feita; vale só para hoje e missão nova vai para o fim. Histórico: "deixou Lia escolher a ordem das missões da noite" / "voltou a definir a ordem das missões da noite de Lia".
- Herói: itens comuns (nível, estrelas) Fofo: laço 1/4, chapéu de festa 2/6, óculos redondos 3/8, cachecol 4/10, coroa 5/12, capa 6/15; Radical: boné 1/4, tênis neon 2/6, óculos escuros 3/8, fone 4/10, skate 5/12, jaqueta 6/15. Comuns são de um visual e ficam guardados ao trocar; raros valem nos dois, com o nome de cada visual (gravata só no Fofo). Comprado já entra em uso; um item por lugar (cabeça: laço, chapéu, coroa, boné, fone, cogumelo; olhos: óculos; pescoço: cachecol, gravata), o outro fica guardado. Nome segue o visual (Faísca/Brasa), título segue a idade. Nível sem item novo: só "Faltam X XP para o nível N." Meu dia mostra o visual e os itens em uso.
- Missão que se repete e não foi feita encerra no fim do dia como "não feita", só no histórico do Guardião (sem X, nada é tirado) e volta no dia seguinte. Missão de uma vez só não tem prazo: fica no Meu dia, de uma semana para a outra, até ser feita ou até o Guardião remover; concluída, vai para "Concluídas" em Missões (não se remove; tem "Usar de novo"). "Só uma vez" tem o campo Data (já vem com hoje, até 3 meses à frente); antes dela o jogador não vê nada. Com "Vale só neste dia", aparece só na data, com "Só hoje", conta para a estrela daquele dia e, se não for feita, encerra como "não feita".
- Os períodos (manhã, tarde, noite) só organizam o dia: ficam todos abertos e o jogador pode adiantar missões.
- Missão devolvida volta como "Para revisar" com o recado. Se a missão se repete, só pode ser refeita no próprio dia; depois encerra como "devolvida" (nunca "não feita"), sem tirar nada, e o recado vira "Dica do Guardião" na próxima vez. Devolvida no dia seguinte: não volta ao Meu dia, o recado chega em Novidades e a dica já aparece se a mesma missão estiver hoje. Nunca duas missões iguais no mesmo dia. Missão de uma vez só devolvida fica no Meu dia até ser refeita, sem prazo.
- Sem aprovação automática: só o Guardião aprova. Missão esperando continua esperando até o Guardião responder. A foto ou o áudio da prova é apagado ao aprovar, ao devolver ou depois de 7 dias sem resposta; a missão continua valendo ("A prova expirou" só no painel) e a criança não vê nada diferente.

## Fluxo de trabalho local

```bash
npx supabase start          # banco local (Docker)
npx supabase db reset       # aplica migrations + seed
npx supabase test db        # testes pgTAP
npx supabase db push        # só depois de testado localmente
npx supabase gen types typescript --linked > apps/web/src/core/supabase/database.types.ts
```

## Padrões da equipe

- Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`...).
- Uma tarefa por história de usuário (US-xxx) no quadro do GitHub; cite a US no commit ou no PR.
- Decisões de arquitetura como ADR em `docs/adr/`.
- PR revisado por outra pessoa antes de entrar.
- Toda regra nova no banco vem com teste pgTAP; todo caso de uso nos clientes, com teste unitário usando repositório falso.

## Acessibilidade (requisito do briefing)

WCAG 2.2 AA: contraste mínimo 4,5:1, área de toque mínima 44 × 44. Flutter: `Semantics` em todo elemento de toque,
`textScaler` respeitando o sistema, temas de alto contraste e escuro vindos dos tokens, animações que desligam com
movimento reduzido. Next.js: ARIA, variáveis CSS dos tokens, `prefers-reduced-motion`.

# Notas do canvas do protótipo

Texto das notas que ficam ao lado das telas no canvas. As regras oficiais estão no documento da equipe (`docs/*.md`); se as duas fontes divergirem, vale o documento.

## mudancas_v2

HISTÓRICO DE MUDANÇAS (v1 → atual)
Para quem viu a v1: o que mudou e por quê. As regras atuais estão na nota Regras do app e no doc das histórias.

• Baú do chefe: de prêmio sorteado para 5 estrelas fixas (ECA Digital proíbe caixa de recompensa).
• Chefe da semana: de “toda missão tira vida” para só a habilidade do chefe; vida proporcional à semana (3 a 10) e semana de descanso.
• Nomes dos chefes: Cogumelo do Depois e Sofá Gigante no lugar de rótulos de caráter.
• Itens raros: de prêmio do baú para acessórios por nível, comprados com estrelas.
• Meu diário: pontinhos por missão, sem marcar dia ruim.
• Moedas: revisar não tira nada; só as trocas na loja tiram moedas do saldo.
• Autonomia: missão dominada para de dar moedas e vira selo.
• Combinados da guilda: consequências lógicas com os 4 critérios da Disciplina Positiva.
• Vocabulário de jogo (16 e 17 de dez): família → guilda, responsável → Guardião, tarefa → missão; Meus dias → Meu diário; Nossos combinados → Combinados da guilda; Tarefa guiada → Missão passo a passo.
• Área do Guardião (17 de dez): uma guilda por aparelho, três níveis de sair, biometria só no celular pessoal.

## nome_app

NOME DO APP: LUDOMUS (escolhido pela equipe em 16 de dez)
Slogan: Jogue junto, cresça do seu jeito.

Significado
• Ludus: jogo, em latim.
• Domus: casa, em latim.
• Juntos: “o jogo de casa” ou “a casa que joga”.
• Pronúncia: lu-DÔ-mus.

Por que escolhemos
• Diz as duas coisas do projeto: é um jogo (missões, herói, chefe da semana) e acontece em casa, com a família, a guilda.
• Fácil de falar para uma criança de 6 anos, sem encontros de consoantes difíceis. Funciona também para os 11+.
• O tom é leve e acolhedor, combina com a regra de nunca punir.
• O slogan resume a proposta pedagógica: “jogue junto” são a guilda e os Guardiões acompanhando; “cresça do seu jeito” é a autonomia, a missão que vira “Já sei fazer sozinho” e deixa de dar moedas, e o respeito ao ritmo de cada um (faixas de idade, preferências de acessibilidade, ordem das missões).
• O dragão não precisa estar no nome: o Faísca e o Brasa são os mascotes do Ludomus.
• Trocamos “cresça sozinho” por “cresça do seu jeito” para não soar como “fique sozinho” num app de família.

Outra opção considerada: Draknis (drak, de drakōn/draco = dragão, + ignis = fogo). Ficou de fora porque fala só do herói, o “kn” é difícil para os pequenos e o som é mais sério.

Pesquisa
• Busca rápida na web: nenhum app ou empresa chamado Ludomus; só nomes parecidos (EG LUDUS, app escolar dinamarquês, e Ludéum, jogos de tabuleiro).
• Falta: buscar Ludomus no INPI (classe de software e apps), domínio (.com.br e .com) e o nome na Play Store e na App Store.

No protótipo: o nome aparece em todas as telas do painel, no castelo do app e na boas-vindas; o slogan aparece no castelo do app, na boas-vindas e nas telas de entrar, cadastro e convite.

## regras

REGRAS DO APP · resumo atualizado em 17 de dez
A fonte oficial com todas as regras, controles e histórias é o doc “Ludomus: divisão da equipe e histórias de usuário”, seção Regras do jogo e controles. Esta nota só resume.

Vocabulário
Guilda = a família no app. Guardião = quem cuida dos jogadores. Jogador = criança ou adolescente de 6 a 18 anos. Missão = tarefa da rotina. Faixas: até 10 anos (Faísca) e 11+ (Brasa).

Pontos
• Estrela do dia: 75% das missões do dia, arredondando, mínimo 1. Regra fixa. Conta quando a missão é feita ou enviada, sem esperar o Guardião. Missão de uma vez só entra no total só no dia marcado; depois é extra (feita, ajuda; não feita, não pesa). Dia em que só há missões de uma vez só que ficaram de antes (uma ou mais): não é dia livre; o Meu dia mostra com “Quando puder”, meta 1; a primeira feita dá a estrela; nenhuma feita, o dia fica neutro. Estrelas compram acessórios do herói.
• Moedas e XP: entram quando a missão é aprovada; moedas compram recompensas da loja.
• XP: pela dificuldade (10, 15, 20, 25), nunca diminui. Subir do nível n para o n+1 custa 100 × n XP.
• Para o jogador, o Guardião é relação + primeiro nome (“Mãe Ana”, “Avó Rosa”); com Outro, só o nome.
• Autonomia: missão dominada continua dando XP e para de dar moedas.
• Nunca punir: nada é tirado; dia sem estrela fica neutro; sem ranking; sem sequência que zera.

Missões
• Estados: pendente → feita (conta na hora) ou aguardando → aprovada ou devolvida com recado. Não feita: a que se repete encerra no fim do dia como “não feita”, só no histórico do Guardião (sem X, nada é tirado) e volta no dia seguinte; a de uma vez só fica “para depois”, sem prazo, até ser feita ou até o Guardião remover (ex.: plantar uma muda). Com “Vale só neste dia”, ela aparece só na data marcada, com “Só hoje”, e se não for feita encerra como “não feita”.
• Devolvida: volta como “Para revisar” com o recado; nada é tirado. Missão que se repete só pode ser refeita no próprio dia; depois fica “devolvida” no histórico e o recado vira “Dica do Guardião” na próxima vez. Devolvida no dia seguinte não volta ao Meu dia.
• Aprovar é definitivo: o “Desfazer” aparece só por 5 segundos no aviso, antes de chegar ao jogador. Sem estorno nem ajuste.
• Comprovação: só marcar, foto, frase ou áudio. Foto e áudio vão sem localização, só o Guardião vê, e são apagados ao aprovar ou devolver.
• Sem aprovação automática: só o Guardião aprova. O que espera continua esperando; estrela e chefe já contaram no envio, moedas e XP entram na aprovação. Lembretes ao Guardião na sexta e no domingo de manhã. Depois de 7 dias sem resposta, a foto ou o áudio é apagado (“A prova expirou”), mas a missão continua valendo e ainda pode ser aprovada; a criança não vê nada diferente.
• Editar ou apagar vale só daqui para frente; com dois Guardiões, vale a última edição salva e fica no histórico. O “dia” segue sempre o horário de Brasília e a hora do servidor (datas guardadas em UTC).
• Missão passo a passo, modo foco e Preciso de ajuda: o tempo é guia, nada é descontado.

Chefe da semana e loja
• 4 chefes em rodízio; só missões da habilidade do chefe tiram vida, já no envio (devolvida não devolve a vida). Vida = 80% dessas missões na semana, de 3 a 10. Menos de 3 missões: pula para o próximo; nenhuma: semana de descanso.
• Baú do chefe: sempre 5 estrelas, sem sorteio (ECA Digital).
• Loja: troca confirmada vira pedido. O jogador pode cancelar enquanto espera (Loja › Seus pedidos); o Guardião pode recusar com recado obrigatório (web › Validar › Pedidos da loja). Nos dois casos as moedas voltam e aparecem no extrato.

Combinados
• Levar para a reunião: vira rascunho em “Para a reunião de família”, sem valer. O “Quero conversar” do jogador também entra lá; ele vê “Na próxima reunião” e o combinado continua como está até a conversa.
• Ativar um rascunho ou editar um combinado pede os 4 critérios de novo. A mudança vale a partir de amanhã e o jogador recebe o aviso “Mudou hoje” no app.
• Pausar (fica visível como pausado), Retomar e Encerrar (sai do app, fica no histórico). Histórico na própria tela, só para Guardiões, com “Usar de novo” (vira combinado novo, com os 4 critérios).

Aparelhos e acesso
• A conta pode ter várias guildas; o aparelho tem uma só (escolhida na configuração ou trazida pelo QR code).
• Jogador entra com senha de figuras (até 10) ou PIN de 4 números (11+), só num aparelho conectado.
• Área do Guardião: o botão fica no mesmo lugar em todo celular, inclusive no do jogador. Abre com o PIN de 6 números do Guardião, que é da conta (criado uma vez, vale em qualquer celular da guilda). Mostra só a guilda do aparelho; só Guardiões dessa guilda entram.
• Tipos de celular: “Só meu” (com biometria), “Também das crianças” (só PIN), do jogador (a área só troca o jogador ou desconecta — validar e alertas ficam no celular do Guardião ou na web).
• Área do Guardião no app espelha o Validar: aba Confirmar com missões (Ver abre foto, Aprovar ou Devolver com recado) e pedidos da loja (Entregue ou Recusar com recado); resolvidos saem da fila com aviso “Desfazer” por 5 segundos; o histórico do que já foi validado fica só na web. Aba Alertas com “Precisa de você” e “Para saber”. Sugestões de missão, alertas anteriores e histórico ficam na web.
• Sair: Fechar (tranca a área), Sair da minha conta neste celular, Desconectar da guilda. QR vale 10 minutos; QR de outra guilda pede o PIN de um Guardião da guilda atual.
• Sem internet: a missão fica guardada e vai sozinha; falha no envio não perde nada.
• Missão passo a passo: a seta de voltar pergunta antes de sair e avisa que a missão fica guardada na etapa em que parou. Sem lista de etapas embaixo: a barra do topo e o card já mostram onde está.
• Pediu ajuda: no Meu dia a missão mostra “Esperando ajuda · parou na etapa 2” e o botão vira “Continuar quando quiser”; dá para fazer outras missões enquanto isso.
• Dia livre: sem missões no dia, o Meu dia mostra o card “Hoje é dia livre!” com “Sugerir uma missão” e a estrela do dia não aparece.
• Modo foco pausa só os avisos do Ludomus, não os do celular.
• Novidades do jogador: tudo que muda para ele (ideia aprovada, missão confirmada ou para revisar, pedido entregue ou recusado, chefe vencido) vai para um só lugar. O quadro Novidades abre sozinho uma vez ao abrir o app quando tem algo novo; depois fica no sino do Meu dia, por 7 dias. Não há outros avisos soltos.
• Guardião novo: Missões, Loja, Combinados, Agenda e Validar vazios mostram um card que explica o que fazer primeiro (com modelos ou ideias), nunca uma tela em branco. O menu do primeiro acesso leva a essas versões.
• Níveis do herói, sempre no masculino: até 10: Aprendiz (1–3), Aventureiro (4–6), Campeão (7–9), Lenda (10+). 11+: Novato, Veterano, Elite, Lenda. “Guardião” é só o nome do adulto.
• Jogador novo: Herói, Loja, Conquistas e Minhas moedas mostram um card que explica como ganhar a primeira estrela, moeda ou medalha, nunca uma tela vazia.
• Provas: foto e áudio apagados ao aprovar ou devolver; sem resposta, o arquivo é apagado depois de 7 dias e a missão continua esperando o Guardião.
• Minhas ideias: até 3 esperando ao mesmo tempo; respondidas ficam 30 dias. Loja: entregues e recusados aparecem só no dia.

Nomes no app: Meu dia, Herói, Loja, Conquistas, Meu diário, Minhas ideias, Combinados da guilda, Missão passo a passo, Modo foco, Preciso de ajuda, Área do Gua
• Autonomia: só para missão que se repete, vale para todos os jogadores dela e de hoje em diante (o já enviado mantém as moedas). No Meu dia mostra o XP no lugar das moedas. Desfazer volta a dar moedas e tira só o selo, sem aviso.
• Quase lá: das últimas 14 vezes que a missão veio, quantas foram feitas no dia sem ajuda; aparece a partir de 10.
• Medalhas: 8, ganhas uma vez e guardadas para sempre; contam só missões confirmadas.
• Mudar a ordem: com 2 ou mais missões por fazer no período (o Eu escolho conta; missão de uma vez só que ficou de antes, “Quando puder”, não conta e fica por último). Se o período começar ou o Guardião desligar com a tela aberta: “Agora não dá para mudar a ordem…” e “Voltar para o Meu dia”. Setas de 44 × 44; número 1 na cor de ação. Exemplo da noite: Lia (Tomar banho, Guardar os brinquedos, Vestir o pijama) e Theo (Tomar banho, Ler 10 páginas, Separar a roupa de amanhã); ícones banho e roupa no seletor do painel.
• Agenda no Meu dia: no fim da lista em todos os períodos, no dia livre e no dia sem pressa; título sem “Escola:”; data “hoje”, “amanhã” ou “em N dias” (hora só hoje e amanhã). Herói com os itens em uso; sem óculos, o Brasa comemora com uma piscadinha.
• Herói: trocar estrelas por item pede confirmação (“Trocar por X?”, sem devolução; desistir não gasta nada); colocar e tirar item seu não pede. Sem estrelas suficientes, o botão diz “Faltam N estrelas para esse item.”. Item bloqueado: só a figura fica apagada. Recado concorda com o item (“Coroa é sua!”). O tema segue a idade, não o visual. Fundo das figuras sempre claro.
• Loja: recompensa no limite fica com “Trocar” desativado e “volta na segunda” (1 por semana) ou “volta no mês que vem” (1 por mês), sem barrinha. Filtros só das categorias com recompensa. Loja sem recompensas mostra só o aviso. Depois de confirmar: “Pedido enviado ao seu Guardião.”. “Você ainda não tem moedas” só com saldo 0 e sem pedidos. Minhas moedas: “Nada nesta semana.” no Tudo; missão de só marcar mostra só o dia.
• Conquistas: XP da habilidade = 50 × nível. Medalha: “Nome: fato em 13 de dez.” ou “Nome: ainda não. Tenha… Faltam N.”. Abre na última medalha ganha. Chefes vencidos com fundo claro no escuro.
• Meu diário: abre em hoje; dia sem missão “Nenhuma missão neste dia.”, sem etiqueta (nem “0 feitas”); situação Feita, Aguardando, Para revisar (só hoje), Para fazer (11+: Pra fazer) e Não feita; “1º de dezembro”; dia escolhido na cor de ação. Setas ‹ › do mês, como em Minhas moedas, até o mês da primeira missão.
• Minhas ideias: situação da ideia que virou missão (vai aparecer / já está no Meu dia / feita / só “Aprovada por”); sem moedas, só XP; filtro sem ideia some; tela vazia com “Nova ideia”. Sugerir: 3 a 60 letras com contador, “Enviando...” e erro dentro do quadro mantendo o texto (opção “erroEnvio”); sem bolinha no botão Mais.

## web

PAINEL WEB · resumo atualizado em 17 de dez
Fonte oficial: doc “Ludomus: divisão da equipe e histórias de usuário”, histórias Dev 4 e Dev 5 e seção Regras do jogo e controles.

Menu (Painel do Guardião): Dia a dia (Visão geral, Validar, Alertas, Acompanhamento) · Planejar (Missões, Combinados, Agenda escolar, Loja) · Guilda (Jogadores, Acessibilidade, Guardiões). No rodapé, o nome abre Minha conta (dados, senha, sair da guilda, baixar dados, excluir conta). O número do Validar soma missões, pedidos e sugestões. No topo, o seletor de guilda só abre com 2 ou mais guildas.

Entrada: Boas-vindas → Criar conta (aceite LGPD, código no e-mail) → Sua guilda no app (criar com nome e papel, ou aceitar convite) → Visão geral com guia de primeiro acesso. Já logado, “Criar ou entrar em outra guilda” não exige sair da conta.

Principais regras do painel
• Jogador: só nome e faixa de idade; consentimento do responsável legal ao cadastrar; conectar aparelho por QR code ou código.
• Validar: a fila mostra só o que espera; aprovado ou devolvido sai da fila e vai para “Validadas hoje” (fechado), com Elogiar. O “Desfazer” fica só 5 segundos no aviso; depois, a aprovação é definitiva. Em lote; aprovação dupla conta uma vez; missão esperando há mais de 7 dias mostra “A prova expirou” (ainda dá para aprovar ou devolver).
• Alertas: “Precisa de você” (ajuda sem resposta, Quero conversar), “Para saber” (escola, pedido cancelado; somem ao marcar lido ou quando a data passa) e “Anteriores” fechado, últimos 7 dias. No topo, “Esperando você”: o mesmo resumo da Visão geral (ajuda, missões, loja, sugestões), também na Área do Guardião do celular. Missões e pedidos esperando não viram alerta: ficam no Validar. Sem notificação push nesta versão (é opcional no hackathon); tudo fica na central, em tempo real.
• Agenda escolar: próximos dias com Editar e Remover; “Já passaram” (fechado, últimos 30 dias) com “Usar de novo”. Mudar a data de uma prova move as missões de estudo.
• Visão geral: cartão do chefe com vida (3 a 10), derrotado ou semana de descanso.
• Missões: tela focada no cadastro; essencial à vista, resto em Mais opções. Editar vale daqui para frente.
• Loja: só o catálogo (criar, pausar, remover, preço com a conta em dias de missão, limite de trocas). Pedidos são resolvidos no Validar › Pedidos da loja: entregar ou recusar com recado obrigatório (moedas voltam); resolvidos vão para “Resolvidos hoje”.
• Guardiões: mesmas permissões para todos, convite de 7 dias, histórico de quem fez o quê, remoção avisada a todos, nunca sem Guardião. Segurança no app: aparelhos, Redefinir PIN, Desconectar.
• Privacidade: baixar ou excluir dados do jogador, sair da guilda (“Ex-Guardião” no histórico), excluir conta com senha.

Linguagem: guilda, Guardião, jogador, missão e loja, iguais ao app. Só o aceite legal fica em linguagem comum (“responsável legal”).

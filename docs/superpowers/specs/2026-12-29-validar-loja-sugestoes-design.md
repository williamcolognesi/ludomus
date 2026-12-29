# Painel: Validar · Parte 2, pedidos da loja e sugestões (US-D03)

Data: 29/12/2026 · Branch: `feat/us-d03-validar-loja-sugestoes` (sai de `feat/us-d03-validar-missoes`, PR #98) ·
Aprovado por William em 29/12.

## Intenção

Completar o Validar: além das missões (Parte 1), o Guardião resolve os pedidos da loja e responde às sugestões
de missão dos jogadores. O documento diz que este é o único lugar do painel com essas ações (a tela Loja fica só
com o catálogo). O contador "Validar" do menu já soma os três.

## Objetivos

- **Abas** no topo da tela (`role="tablist"`): "Missões", "Pedidos da loja" e "Sugestões", cada uma com o número do
  que espera (sem número quando é zero). A aba escolhida fica no endereço (`?aba=missoes|loja|sugestoes`; sem
  parâmetro ou valor desconhecido = Missões), para Alertas e Visão geral poderem linkar direto.
- **Pedidos da loja** = `pedidos_loja` da guilda com `status = 'aguardando'`, do mais antigo para o mais novo.
  Cada cartão:
  - jogador (cor da faixa), título do item;
  - "Trocou 120 moedas hoje, 11:05. As moedas já foram descontadas. Enquanto espera, Lia pode cancelar pelo app."
    (quando: mesmo formatador da Parte 1; "1 moeda" no singular);
  - **Marcar como entregue** (chama `entregar_pedido`);
  - **Recusar com recado**: abre "Recado para Lia (obrigatório)" com as sugestões rápidas "Neste fim de semana não
    vai dar. Escolhe outro dia?" e "Vamos combinar esse juntos primeiro.", o texto "As 120 moedas voltam para Lia na
    hora, e ela vê o recado na loja e no extrato." e os botões "Voltar" e "Recusar e devolver as moedas"
    (recado de 2 a 280 letras; chama `recusar_pedido`).
  - Vazio: "Nenhum pedido esperando."
- **Resolvidos hoje (n)**, fechado: pedidos da guilda com `resolvido_em` hoje (São Paulo), mais recentes primeiro:
  "Entregue por você · 10:30", "Recusado por Carlos · 120 moedas devolvidas · “recado”",
  "Theo cancelou · 250 moedas devolvidas · 09:15". Nota: "Os dias anteriores ficam em Acompanhamento › Histórico de
  moedas." com link para `/g/[guildaId]/acompanhamento`.
- **Sugestões** = `sugestoes` da guilda com `status = 'esperando'`, da mais antiga para a mais nova. Cada cartão:
  - jogador, título, "Sugerida ontem · Cuidado · para hoje" (quando sugeriu, nome da habilidade conforme a faixa,
    e o que o jogador pediu: "para hoje" / "para amanhã" / "para esta semana");
  - **Dificuldade**: "Fácil · 10 XP", "Média · 15 XP", "Difícil · 20 XP", "Desafio · 25 XP" (botões com
    `aria-pressed`; padrão Média). Os números são só rótulo: o XP é do banco.
  - **Moedas**: campo numérico, padrão 10, de 0 a 1000.
  - **Quando vai aparecer para Lia**: dia "Hoje", "Amanhã" e "Sábado" (o próximo sábado, só quando ele cai depois de
    amanhã) e período "Manhã", "Tarde", "Noite" (padrão Tarde). O dia já vem marcado pelo pedido do jogador:
    hoje → Hoje, amanhã → Amanhã, esta semana → Sábado (ou Amanhã, quando não há o botão Sábado).
  - "Recado para Lia (opcional · ela vê em Minhas ideias)", até 280 letras, placeholder "Ex.: Adorei a ideia!".
  - **Aprovar missão** (chama `aprovar_sugestao` com dificuldade, moedas, data, período e recado; confirmação e
    ícone ficam no padrão do banco) e **Fica para outra vez** (chama `deixar_para_depois` com o recado).
  - Vazio: "Nenhuma sugestão esperando."
- **Respondidas hoje (n)**, fechado: sugestões com `respondido_em` hoje: "Virou missão · por você",
  "Ficou para outra vez · por Carlos". Nota: "Mostra só as de hoje. Aprovadas viram missões e ficam em Missões; o
  jogador vê todas as respostas em Minhas ideias." com link para `/g/[guildaId]/missoes`.
- **Desfazer 5 s** também aqui (o documento: "Pedidos da loja e sugestões seguem a mesma regra"): entregar, recusar,
  aprovar sugestão e fica para outra vez tiram o cartão na hora e mostram o aviso com "Desfazer"; só depois de 5 s
  vão para o banco. Avisos: "Pedido entregue", "Pedido recusado", "Sugestão aprovada", "Sugestão para outra vez".
  Uma só fila de desfazer para a tela inteira: uma ação nova (em qualquer aba) envia a anterior na hora; trocar de
  aba ou sair da tela também envia.
- **Erros**: como na Parte 1 (HINT do banco num `role="alert"`; falha de rede devolve o cartão com "Não foi possível
  salvar agora. Tente de novo."). Pedido que outro Guardião ou o próprio jogador já resolveu
  (`ja_estava_resolvido`): "Este pedido já tinha sido resolvido (entregue, recusado ou cancelado). Veja em
  Resolvidos hoje." Sugestão já respondida: `aprovar_sugestao`/`deixar_para_depois` não avisam; a tela recarrega e
  ela aparece em Respondidas hoje.
- **Acessibilidade**: abas com setas esquerda/direita, foco gerenciado como na Parte 1 (próximo cartão da aba),
  áreas de toque de 44 × 44, só tokens.

## Abordagens

1. **Aba no endereço (`?aba=`), leitura no servidor, uma fila de desfazer** (escolhida): links diretos para a aba,
   recarregar mantém a aba, o servidor lê só o que cada aba precisa e as três contagens.
2. Aba só no estado do cliente: mais simples, mas recarregar volta para Missões e não dá para linkar a aba.
3. Uma página por aba (`/validar/loja`): mais rotas e o Desfazer precisaria sobreviver à troca de página.

## Restrições

- Mesmo módulo `features/validar` (domain, data, presentation), mesmo padrão da Parte 1; nenhum import de outro módulo.
- Nenhum cálculo de moedas, XP ou estado no painel; as moedas devolvidas na recusa são do banco (`_devolver_moedas`).
- O seed não ganha pedido (decisão do William: o Theo tem 40 moedas e o item mais barato custa 60; gravar o pedido
  deixaria o saldo negativo). A aba Pedidos fica coberta por testes unitários com repositório falso; o e2e cobre as
  sugestões (a "Regar as plantas" do seed) e a troca de abas. A loja é testada à mão uma vez com uma troca feita
  pelo app.

## Antiobjetivos

- Recusar nunca sem recado; entregar nunca mexe em moedas.
- Nada vai para o banco antes dos 5 s.
- Nada de "aprovar sugestão em lote" (não está no documento).

## Fica para o construtor

Nomes de componentes e arquivos, CSS (só tokens), como as três contagens são lidas (uma consulta por tabela com
`count`), o texto exato de rótulos ARIA.

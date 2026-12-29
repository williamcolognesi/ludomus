# Painel: Validar · Parte 1, missões (US-D03)

Data: 29/12/2026 · Branch: `feat/us-d03-validar-missoes` · Aprovado por William em 29/12.

## Intenção

Fechar o ciclo da missão no painel: a criança envia e o Guardião aprova ou devolve com recado, uma a uma ou em lote.
É a tela para onde aponta o contador "Validar" do menu. A Parte 2 (pedidos da loja e sugestões) é o PR seguinte.

## Objetivos

- Rota `/g/[guildaId]/validar` (substitui o "Em construção" dessa seção).
- Título "Validar" e o texto do protótipo: "Aprove uma a uma ou várias de uma vez, ou devolva com um recado. Devolver
  nunca tira nada do jogador."
- **Fila** = missões da guilda com `status = 'aguardando'`, da mais antiga para a mais nova (`feita_em`). Cada cartão:
  - jogador (cor da faixa) e tipo de prova + quando enviou: "Foto · hoje, 10:12", "Frase · ontem, 09:40",
    "Foto · seg passada, 08:30" (fuso America/Sao_Paulo); confirmação só do Guardião aparece como "Confirmação";
  - título, habilidade, "+15 XP · +10 moedas" (valores da ocorrência; com autonomia, só o XP);
  - prova: foto (`<img>` com alt "Foto enviada por Lia: Arrumar a cama") ou áudio (`<audio controls>`) por link
    assinado de 10 minutos do bucket privado `provas`; frase entre aspas;
  - "A foto é apagada depois que você aprovar ou devolver." / "Ouça antes de confirmar: o áudio é apagado depois que
    você aprovar ou devolver." quando há prova em uso;
  - prova expirada (`prova_expirou`): "A prova expirou. Para proteger a privacidade do jogador, fotos e áudios são
    apagados depois de 7 dias sem resposta. Ainda dá para aprovar ou devolver.";
  - pedido de ajuda nessa ocorrência: "Pediu ajuda na etapa N (“motivo”) e depois terminou. Não muda nada nos pontos."
    (sem motivo: só "Pediu ajuda na etapa N e depois terminou…"; sem etapa: "Pediu ajuda e depois terminou…").
- **Aprovar**: abre recado opcional de parabéns (até 280 letras) com "Aprovar". **Devolver com recado**: recado
  obrigatório (2 a 280 letras) com "Devolver".
- **Lote**: caixa "Selecionar" em cada cartão (menos os de prova expirada), "Selecionar todas", "n selecionada(s)" e
  "Aprovar selecionadas (Lia 2, Theo 1)". Aprova sem recado.
- **Desfazer 5 s** (regra do CLAUDE.md): aprovar, devolver ou aprovar o lote tira os cartões da fila na hora e mostra
  um aviso (`role="status"`) "Missão aprovada · Desfazer" / "3 missões aprovadas · Desfazer" / "Missão devolvida ·
  Desfazer". Só depois de 5 s a ação vai para o banco. "Desfazer" devolve os cartões e nada é enviado. Uma nova ação
  dentro dos 5 s envia a anterior na hora. Sair da tela (desmontar) envia o que estiver pendente.
- **Validadas hoje (n)**: seção fechada (`<details>`) com as missões da guilda aprovadas ou devolvidas hoje
  (dia de São Paulo), mais recentes primeiro: jogador, título, "Aprovada por você · 10:30" / "Aprovada por Carlos ·
  10:20" / "Devolvida por você · 09:15" (primeiro nome do Guardião; "você" para quem está logado).
  - Com recado de aprovação: "Recado enviado: “…” {Jogador} vê em Conquistas."
  - Aprovada sem recado: "Elogiar" abre sugestões rápidas ("Mandou muito bem!", "Que orgulho de você!", "Valeu pelo
    capricho!") e um campo de 2 a 280 letras com "Agora não" e "Enviar recado" (chama `elogiar_missao`).
  - Nota do protótipo: "Aprovar é definitivo: o “Desfazer” aparece só por 5 segundos no aviso, antes de a aprovação
    chegar ao jogador. Depois disso, as moedas que entraram não saem."; link "Ver histórico completo ›" para
    `/g/[guildaId]/acompanhamento`.
- **Vazio** (fila e validadas hoje vazias): "Nada para validar ainda" + "Quando um jogador terminar uma missão que pede
  confirmação, trocar moedas na loja ou sugerir uma missão, aparece aqui. Missões “conta na hora” não passam por aqui."
  + link "Criar a primeira missão ›" para `/g/[guildaId]/missoes`.
- **Erros** das funções (`P0001`, texto em pt-BR no HINT, ex. outro Guardião já confirmou) aparecem num aviso
  `role="alert"` e a fila é recarregada.

## Fora do escopo

Abas Pedidos da loja e Sugestões (Parte 2), atualização em tempo real entre Guardiões (Realtime), Visão geral.

## Antiobjetivos

- Nenhum cálculo de XP, moedas ou estado no painel: aprovar, devolver e elogiar só chamam `aprovar_missao`,
  `devolver_missao` e `elogiar_missao`; o painel mostra os valores que o banco gravou.
- Nada vai para o banco antes dos 5 s (desfeito, nada chegou ao jogador).
- Nunca link público para a prova; só link assinado curto, gerado no servidor com a sessão do Guardião.

## Abordagens consideradas

1. **Leitura no servidor + Server Actions + `router.refresh()`** (escolhida): RLS protege a leitura, o contador do
   menu atualiza junto, sem nova dependência.
2. **TanStack Query no navegador**: cache e atualização ao vivo, mas o ao vivo é Realtime (outra história) e traria
   leitura duplicada no cliente. Fica para quando houver Realtime.
3. **Cada clique direto no banco, sem fila de 5 s**: contraria a regra do "Desfazer". Descartada.

## Decisões do construtor (chamadas minhas)

- Fechar a aba dentro dos 5 s cancela a ação (nada chega ao jogador, nada é tirado); navegar no painel envia na hora.
- Lote = uma chamada `aprovar_missao` por missão, em sequência; erros individuais aparecem juntos no aviso e a fila
  recarrega. Não há RPC de lote, e cada aprovação continua sendo regra do banco.
- Nome de quem aprovou: `guardioes.nome` (primeiro nome); "você" quando é o usuário logado.
- A fila é lida direto das tabelas com RLS (`missoes_dia`, `jogadores`, `pedidos_ajuda`, `guardioes`), sem RPC nova.

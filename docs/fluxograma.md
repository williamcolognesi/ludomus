# Ludomus: como o app funciona

> Cópia do fluxograma da equipe (quadro “Ludomus: como o app funciona”). Não edite aqui: as mudanças vão no quadro original e esta cópia é gerada de novo. Se algo divergir, o doc de regras manda.

Da conta do Guardião até a recompensa do jogador, em 4 etapas.

- **Verde:** o que o jogador faz no app.
- **Azul:** o que o Guardião faz (no painel web ou no celular).
- **Roxo:** o que o sistema faz sozinho.
- **Amarelo:** o que a missão rende.

Regra de ouro: nada é tirado do jogador, sem castigo, sorteio ou ranking.

```mermaid
flowchart TB
  classDef guardiao fill:#e3efff,stroke:#1f5fa8,color:#1b2a44
  classDef jogador fill:#e8f5e1,stroke:#3f8a2e,color:#1f3a17
  classDef sistema fill:#ece8fb,stroke:#6a52c4,color:#2a2050
  classDef rende fill:#fff4cf,stroke:#c99a00,color:#4a3800
  classDef decisao fill:#f1eff7,stroke:#66627a,color:#2a2838

  subgraph P1["1. Preparar · Guardião no painel web"]
    direction LR
    A1["Cria a conta no painel (3 passos)"] --> A2["Cria a guilda e convida os outros Guardiões"]
    A2 --> A3["Cadastra os jogadores: nome, faixa de idade e figuras ou PIN"]
    A3 --> A4["Gera o QR code para o celular do jogador (vale 10 min)"]
  end

  subgraph P2["2. Entrar · celular do jogador"]
    direction LR
    B1["Lê o QR code: o celular entra na guilda"] --> B2["Quem vai jogar? Toca no próprio perfil"]
    B2 --> B3["Entra com 3 figuras (até 10 anos) ou PIN de 4 números (11+)"]
    B3 --> B4["Meu dia: herói, estrela do dia, chefe e missões de hoje"]
  end

  subgraph P3["3. Fazer a missão"]
    direction LR
    C1["Escolhe a missão da vez (manhã, tarde ou noite)"] --> C2["Missão passo a passo; se travar, pede ajuda ao Guardião"]
    C2 --> C3{"A missão pede prova?"}
    C3 -- não --> C4["Conta: moedas, XP, estrela do dia e vida do chefe"]
    C3 -- sim --> C5["Envia foto, áudio ou frase: a estrela do dia e o chefe já contam"]
    C5 --> C6["Guardião confirma no celular ou no painel"]
    C6 -- "aprova: entram moedas e XP" --> C4
    C6 -- devolve com recado --> C2
    C6 -- sem resposta --> C7["Sem resposta: lembretes na sexta e no domingo. Ninguém aprova sozinho; a prova some em 7 dias e a missão continua esperando"]
  end

  subgraph P4["4. O que a missão rende"]
    direction LR
    D1["Moedas: troca por recompensas na loja; o Guardião entrega"]
    D2["XP: sobe o nível e as habilidades; nunca diminui"]
    D3["Estrela do dia: ao cumprir 75% das missões; personaliza o herói"]
    D4["Chefe da semana: só missões da habilidade dele tiram vida; derrotado, dá um baú com 5 estrelas"]
    D5["Domingo 23h59: fecha a semana; segunda começa um chefe novo"]
    D1 ~~~ D2 ~~~ D3 ~~~ D4 ~~~ D5
  end

  A4 --> B1
  B4 --> C1
  C4 --> P4

  class A1,A2,A3,A4,C6 guardiao
  class B1,B2,B3,B4,C1,C2,C5 jogador
  class C4,C7,D5 sistema
  class D1,D2,D3,D4 rende
  class C3 decisao
```

**Devolvida:** volta ao Meu dia como “Para revisar”, com o recado. Se a missão se repete, só dá para refazer no mesmo dia; devolvida no dia seguinte, não volta: o recado vira “Dica do Guardião” na missão de hoje ou na próxima. Fica no histórico como “devolvida”, nunca “não feita”. Nada é tirado.

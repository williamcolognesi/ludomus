# Protótipo do Ludomus

Cópia do protótipo de telas (canvas de design), para consulta no repositório.

```
prototipo/
  app/     app do jogador (Flutter): telas/ (HTML para ver), fonte/ (.dc.html com estados e links), INDICE.md
  web/     Painel do Guardião (Next.js): mesma organização
  NOTAS.md notas do canvas
  canvas.json organização original do canvas (posição e título de cada tela)
```

Como usar:
- **Visual, textos, cores e medidas:** abra `telas/<Tela>.html` no navegador (F12 para inspecionar).
- **Estados e navegação:** leia `fonte/<Tela>.dc.html`. Os blocos `<sc-if value="{{...}}">` mostram o que aparece em cada estado; os valores padrão ficam em `data-props` no script; `href="Outra.dc.html"` indica para qual tela o botão leva.
- **Cores e fontes oficiais:** `packages/design-tokens/ludomus-design-tokens.json`.
- **Regras:** o documento da equipe em `docs/` manda nas regras; o protótipo manda no visual.

Esta pasta é gerada a partir do protótipo. Não edite à mão: mude o protótipo e gere de novo.

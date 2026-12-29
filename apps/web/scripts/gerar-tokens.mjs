// Gera src/core/ui/tokens.css a partir de packages/design-tokens/ludomus-design-tokens.json.
// Uso (dentro de apps/web): npm run tokens. Rode de novo sempre que o JSON mudar; nunca edite o .css à mão.
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const GRUPOS_DE_COR = ['web', 'neutral', 'status', 'reward'];

const kebab = (s) => s.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();

/** Unidade de cada caminho; `null` = não vai para o CSS. */
function unidade(caminho) {
  const [grupo, sub] = caminho;
  if (grupo === 'color') return GRUPOS_DE_COR.includes(sub) ? '' : null;
  if (grupo === 'space' || grupo === 'radius' || grupo === 'shadow' || grupo === 'size') return 'px';
  if (grupo === 'a11y') return sub === 'minTouch' ? 'px' : null;
  if (grupo === 'font') {
    if (sub === 'size') return 'px';
    return ['weight', 'scale', 'family', 'fallback', 'families'].includes(sub) ? '' : null;
  }
  if (grupo === 'opacity') return '';
  if (grupo === 'motion') return sub.endsWith('Ms') ? 'ms' : '';
  return null;
}

function percorrer(no, caminho, linhas) {
  for (const [chave, valor] of Object.entries(no)) {
    if (chave.startsWith('$')) continue;
    const atual = [...caminho, chave];
    if (valor !== null && typeof valor === 'object') {
      percorrer(valor, atual, linhas);
      continue;
    }
    const u = unidade(atual);
    if (u === null) continue;
    const texto = typeof valor === 'number' ? `${valor}${u}` : String(valor);
    linhas.push(`  --lm-${atual.map(kebab).join('-')}: ${texto};`);
  }
}

export function gerarCss(tokens) {
  const linhas = [];
  percorrer(tokens, [], linhas);
  return [
    '/* GERADO por scripts/gerar-tokens.mjs a partir de packages/design-tokens/ludomus-design-tokens.json. Não edite à mão. */',
    ':root {',
    ...linhas,
    '}',
    '',
  ].join('\n');
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const aqui = dirname(fileURLToPath(import.meta.url));
  const entrada = resolve(aqui, '../../../packages/design-tokens/ludomus-design-tokens.json');
  const saida = resolve(aqui, '../src/core/ui/tokens.css');
  writeFileSync(saida, gerarCss(JSON.parse(readFileSync(entrada, 'utf8'))));
  console.log(`tokens.css gerado em ${saida}`);
}

import { expect, test } from 'vitest';
import { gerarCss } from './gerar-tokens.mjs';

const tokens = {
  $description: 'ignorado',
  color: { web: { primaryDark: '#5a44b8', $note: 'ignorado' }, status: { ok: '#38842a' }, kid: { primary: '#5bb34a' } },
  space: { px16: 16, $note: 'x' },
  radius: { card: 18 },
  font: { size: { base: 14 }, weight: { black: 900 } },
  a11y: { minTouch: 44 },
  shadow: { focusRing: 4 },
  size: { webSidebar: { min: 240, max: 260 } },
  motion: { popMs: 350, bobRepeat: 2 },
};

test('gera variáveis CSS com px nas medidas e kebab-case nos nomes', () => {
  const css = gerarCss(tokens);
  expect(css.startsWith('/* GERADO por scripts/gerar-tokens.mjs')).toBe(true);
  expect(css).toContain('--lm-color-web-primary-dark: #5a44b8;');
  expect(css).toContain('--lm-color-status-ok: #38842a;');
  expect(css).toContain('--lm-space-px16: 16px;');
  expect(css).toContain('--lm-radius-card: 18px;');
  expect(css).toContain('--lm-font-size-base: 14px;');
  expect(css).toContain('--lm-font-weight-black: 900;');
  expect(css).toContain('--lm-a11y-min-touch: 44px;');
  expect(css).toContain('--lm-shadow-focus-ring: 4px;');
  expect(css).toContain('--lm-size-web-sidebar-min: 240px;');
  expect(css).toContain(':root {');
  expect(css).toContain('--lm-motion-pop-ms: 350ms;');
  expect(css).toContain('--lm-motion-bob-repeat: 2;');
});

test('ignora chaves de comentário ($) e grupos de cor que o painel não usa', () => {
  const css = gerarCss(tokens);
  expect(css).not.toContain('note');
  expect(css).not.toContain('description');
  expect(css).not.toContain('--lm-color-kid');
});

import { expect, type Page, test } from '@playwright/test';

// Pré-requisito: `npx supabase db reset` (seed da Guilda Souza com missões esperando).

async function entrarComoAna(page: Page) {
  await page.goto('/entrar');
  await page.getByLabel('E-mail').fill('ana@souza.example');
  await page.getByLabel('Senha').fill('ludomus-dev');
  await page.getByRole('button', { name: 'Entrar' }).click();
  await expect(page).toHaveURL(/\/g\/[0-9a-f-]{36}$/);
}

const contadorValidar = async (page: Page) => {
  const nome = await page.getByRole('link', { name: /^Validar/ }).getAttribute('aria-label');
  return Number(nome?.match(/(\d+) esperando/)?.[1] ?? 0);
};

const cartao = (page: Page, titulo: string) => page.getByRole('list', { name: 'Missões esperando' }).getByRole('article', { name: titulo });

test('Ana valida: foto, devolver com recado, desfazer, aprovar e elogiar', async ({ page }) => {
  test.setTimeout(90_000);
  await entrarComoAna(page);
  await page.getByRole('link', { name: /^Validar/ }).click();
  await expect(page.getByRole('heading', { name: 'Validar', level: 1 })).toBeVisible();

  for (const t of ['Arrumar a cama', 'Ler 10 páginas', 'Estudar matemática 30 min', 'Guardar os brinquedos']) {
    await expect(cartao(page, t)).toBeVisible();
  }
  // O seed cria só o registro da foto (sem arquivo): o link assinado existe e o cartão mostra o aviso no lugar da imagem.
  const arrumar = cartao(page, 'Arrumar a cama');
  await expect(arrumar.getByText(/^Foto · /)).toBeVisible();
  await expect(arrumar.getByText('A foto é apagada depois que você aprovar ou devolver.')).toBeVisible();
  await expect(arrumar.getByText('Não foi possível mostrar a foto agora.')).toBeVisible();

  // Devolver exige recado.
  const ler = cartao(page, 'Ler 10 páginas');
  await ler.getByRole('button', { name: 'Devolver com recado' }).click();
  await ler.getByRole('button', { name: 'Devolver' }).click();
  await expect(ler.getByRole('alert')).toHaveText('Escreva um recado de 2 a 280 letras.');
  await ler.getByLabel('Recado para o jogador').fill('Conta um pouco mais da história');
  await ler.getByRole('button', { name: 'Devolver' }).click();
  await expect(page.getByRole('status')).toContainText('Missão devolvida');
  await expect(page.getByRole('status')).not.toContainText('Missão devolvida', { timeout: 10_000 });
  await page.reload();
  await expect(cartao(page, 'Ler 10 páginas')).toHaveCount(0);
  await page.getByText(/^Validadas hoje/).click();
  await expect(page.getByRole('listitem').filter({ hasText: 'Ler 10 páginas' })).toContainText('Devolvida por você');

  // Desfazer: nada vai para o banco.
  const antes = await contadorValidar(page);
  const guardar = cartao(page, 'Guardar os brinquedos');
  await guardar.getByRole('button', { name: 'Aprovar' }).click();
  await guardar.getByRole('button', { name: 'Aprovar' }).click();
  await page.getByRole('button', { name: 'Desfazer' }).click();
  await expect(cartao(page, 'Guardar os brinquedos')).toBeVisible();
  await page.waitForTimeout(6000);
  await page.reload();
  await expect(cartao(page, 'Guardar os brinquedos')).toBeVisible();
  expect(await contadorValidar(page)).toBe(antes);

  // Aprovar de verdade: depois de 5 s, sai da fila e o contador do menu diminui.
  const guardar2 = cartao(page, 'Guardar os brinquedos');
  await guardar2.getByRole('button', { name: 'Aprovar' }).click();
  await guardar2.getByRole('button', { name: 'Aprovar' }).click();
  await expect(page.getByRole('status')).toContainText('Missão aprovada');
  await expect.poll(() => contadorValidar(page), { timeout: 15_000 }).toBe(antes - 1);

  // Elogiar a aprovada.
  await page.reload();
  await page.getByText(/^Validadas hoje/).click();
  await page.getByRole('button', { name: 'Elogiar Guardar os brinquedos, de Lia' }).click();
  await page.getByRole('button', { name: 'Mandou muito bem!' }).click();
  await page.getByRole('button', { name: 'Enviar recado' }).click();
  await expect(page.getByText('Recado enviado: “Mandou muito bem!” Lia vê em Conquistas.')).toBeVisible();
});

import { expect, test } from '@playwright/test';

async function entrarComo(page: import('@playwright/test').Page, email: string, senha: string) {
  await page.goto('/entrar');
  await page.getByLabel('E-mail').fill(email);
  await page.getByLabel('Senha').fill(senha);
  await page.getByRole('button', { name: 'Entrar' }).click();
}

test('deslogado vai para Entrar', async ({ page }) => {
  await page.goto('/');
  await expect(page).toHaveURL(/\/entrar$/);
  await expect(page.getByRole('heading', { name: 'Entrar no painel' })).toBeVisible();
});

test('senha errada mostra o erro', async ({ page }) => {
  await entrarComo(page, 'ana@souza.example', 'senha-errada1');
  // O Next também põe um anunciador de rota com role=alert; o erro do formulário é o que tem texto.
  await expect(page.getByRole('alert').filter({ hasText: /\S/ })).toHaveText('E-mail ou senha incorretos.');
  await expect(page).toHaveURL(/\/entrar$/);
});

test('Ana entra, vê a Guilda Souza com Lia e Theo e sai', async ({ page, context }) => {
  await entrarComo(page, 'ana@souza.example', 'ludomus-dev');
  await expect(page).toHaveURL(/\/g\/[0-9a-f-]{36}$/);
  await expect(page.getByRole('heading', { name: 'Visão geral' })).toBeVisible();
  await expect(page.getByText('Guilda Souza').first()).toBeVisible();
  const jogadores = page.getByRole('region', { name: 'Jogadores' });
  await expect(jogadores.getByText('Lia')).toBeVisible();
  await expect(jogadores.getByText('Theo')).toBeVisible();
  await expect(page.getByRole('link', { name: /^Validar, \d+ esperando$/ })).toBeVisible();
  expect((await context.cookies()).some((c) => c.name === 'ludomus_aparelho')).toBe(true);

  await page.getByRole('link', { name: 'Missões' }).click();
  await expect(page.getByRole('heading', { name: 'Missões' })).toBeVisible();
  await expect(page.getByRole('link', { name: 'Missões' })).toHaveAttribute('aria-current', 'page');

  const resposta = await page.goto('/g/00000000-0000-4000-8000-000000000000');
  expect(resposta?.status()).toBe(404);

  await page.goBack();
  await page.getByRole('button', { name: 'Sair' }).click();
  await expect(page).toHaveURL(/\/entrar$/);
  await page.goto('/g/00000000-0000-4000-8000-000000000000/missoes');
  await expect(page).toHaveURL(/\/entrar$/);
});

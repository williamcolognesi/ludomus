import { defineConfig, devices } from '@playwright/test';

// Pré-requisito: `npx supabase start` e `npx supabase db reset` na raiz (seed da Guilda Souza).
export default defineConfig({
  testDir: './e2e',
  fullyParallel: false,
  workers: 1,
  // No modo dev a primeira visita a cada página compila; 15 s cobre isso.
  expect: { timeout: 15_000 },
  use: { baseURL: 'http://localhost:3000', trace: 'retain-on-failure' },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
  webServer: { command: 'npm run dev', url: 'http://localhost:3000/entrar', reuseExistingServer: true, timeout: 120_000 },
});

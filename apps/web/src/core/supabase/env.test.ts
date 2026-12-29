import { describe, expect, test } from 'vitest';
import { lerEnvSupabase } from './env';

const jwt = (payload: object) =>
  ['eyJhbGciOiJIUzI1NiJ9', Buffer.from(JSON.stringify(payload)).toString('base64url'), 'assinatura'].join('.');

describe('lerEnvSupabase', () => {
  test('devolve a URL e a chave pública', () => {
    const anon = jwt({ role: 'anon' });
    expect(lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_URL: 'http://127.0.0.1:54321', NEXT_PUBLIC_SUPABASE_ANON_KEY: anon })).toEqual({
      url: 'http://127.0.0.1:54321',
      anonKey: anon,
    });
  });

  test('aceita chave publishable (que não é JWT)', () => {
    expect(lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_URL: 'u', NEXT_PUBLIC_SUPABASE_ANON_KEY: 'sb_publishable_abc' }).anonKey).toBe(
      'sb_publishable_abc',
    );
  });

  test('avisa qual variável falta', () => {
    expect(() => lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_ANON_KEY: 'k' })).toThrow('Falta NEXT_PUBLIC_SUPABASE_URL');
    expect(() => lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_URL: 'u', NEXT_PUBLIC_SUPABASE_ANON_KEY: '' })).toThrow(
      'Falta NEXT_PUBLIC_SUPABASE_ANON_KEY',
    );
  });

  test('recusa a chave de serviço', () => {
    const mensagem = 'Chave de serviço não pode ir para o painel';
    expect(() => lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_URL: 'u', NEXT_PUBLIC_SUPABASE_ANON_KEY: jwt({ role: 'service_role' }) })).toThrow(mensagem);
    expect(() => lerEnvSupabase({ NEXT_PUBLIC_SUPABASE_URL: 'u', NEXT_PUBLIC_SUPABASE_ANON_KEY: 'sb_secret_xyz' })).toThrow(mensagem);
  });
});

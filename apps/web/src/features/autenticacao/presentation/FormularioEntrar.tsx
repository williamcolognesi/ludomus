'use client';

import { useActionState } from 'react';
import estilos from './FormularioEntrar.module.css';

export type EstadoEntrar = { erro: string | null; campo?: 'email' | 'senha' };

type Props = { acao: (estado: EstadoEntrar, dados: FormData) => Promise<EstadoEntrar> };

export function FormularioEntrar({ acao }: Props) {
  const [estado, enviar, enviando] = useActionState(acao, { erro: null });

  return (
    <form action={enviar} className={estilos.formulario} noValidate>
      <label className={estilos.rotulo}>
        E-mail
        <input
          className={estilos.campo}
          name="email"
          type="email"
          autoComplete="email"
          aria-invalid={estado.campo === 'email' ? true : undefined}
          aria-describedby={estado.erro ? 'erro-entrar' : undefined}
        />
      </label>
      <label className={estilos.rotulo}>
        Senha
        <input
          className={estilos.campo}
          name="senha"
          type="password"
          autoComplete="current-password"
          aria-invalid={estado.campo === 'senha' ? true : undefined}
          aria-describedby={estado.erro ? 'erro-entrar' : undefined}
        />
      </label>
      {estado.erro && (
        <p id="erro-entrar" role="alert" className={estilos.erro}>
          {estado.erro}
        </p>
      )}
      <button type="submit" className={estilos.botao} disabled={enviando}>
        Entrar
      </button>
    </form>
  );
}

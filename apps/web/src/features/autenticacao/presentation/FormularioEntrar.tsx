'use client';

import { useActionState } from 'react';
import estilos from './FormularioEntrar.module.css';

/** `email` volta para o campo depois de um erro (o React limpa o formulário ao fim da action). */
export type EstadoEntrar = { erro: string | null; campo?: 'email' | 'senha'; email?: string };

type Props = { acao: (estado: EstadoEntrar, dados: FormData) => Promise<EstadoEntrar> };

export function FormularioEntrar({ acao }: Props) {
  const [estado, enviar, enviando] = useActionState(acao, { erro: null });

  return (
    <form action={enviar} className={estilos.formulario} noValidate>
      <label className={estilos.rotulo}>
        E-mail
        <input
          className={estilos.campo}
          key={estado.email ?? ''}
          name="email"
          type="email"
          autoComplete="email"
          defaultValue={estado.email}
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

'use client';

import { useId, useState } from 'react';
import { validarRecado } from '../domain/validar';
import estilos from './validar.module.css';

type Modo = 'aprovar' | 'devolver' | 'elogiar';

const TEXTOS: Record<Modo, { rotulo: string; enviar: string; cancelar: string; obrigatorio: boolean }> = {
  aprovar: { rotulo: 'Recado de parabéns (opcional)', enviar: 'Aprovar', cancelar: 'Cancelar', obrigatorio: false },
  devolver: { rotulo: 'Recado para o jogador', enviar: 'Devolver', cancelar: 'Cancelar', obrigatorio: true },
  elogiar: { rotulo: 'Recado de parabéns', enviar: 'Enviar recado', cancelar: 'Agora não', obrigatorio: true },
};

export const SUGESTOES_DE_ELOGIO = ['Mandou muito bem!', 'Que orgulho de você!', 'Valeu pelo capricho!'];

type Props = {
  modo: Modo;
  /** Recebe o texto limpo (ou `null` no aprovar sem recado); devolve uma mensagem de erro, se houver. */
  onEnviar: (texto: string | null) => void | Promise<string | null | void>;
  onCancelar: () => void;
};

export function FormularioRecado({ modo, onEnviar, onCancelar }: Props) {
  const t = TEXTOS[modo];
  const id = useId();
  const [texto, setTexto] = useState('');
  const [erro, setErro] = useState<string | null>(null);

  async function enviar(e: React.FormEvent) {
    e.preventDefault();
    const problema = validarRecado(texto, t.obrigatorio);
    if (problema) return setErro(problema);
    const limpo = texto.trim();
    const resposta = await onEnviar(limpo === '' ? null : limpo);
    setErro(resposta || null);
  }

  return (
    <form className={estilos.formRecado} onSubmit={enviar} noValidate>
      {modo === 'elogiar' && (
        <div className={estilos.sugestoes}>
          {SUGESTOES_DE_ELOGIO.map((s) => (
            <button key={s} type="button" className={estilos.chip} onClick={() => setTexto(s)}>
              {s}
            </button>
          ))}
        </div>
      )}
      <label htmlFor={`${id}-texto`} className={estilos.rotulo}>
        {t.rotulo}
      </label>
      <textarea
        id={`${id}-texto`}
        className={estilos.campo}
        value={texto}
        maxLength={280}
        rows={2}
        onChange={(e) => setTexto(e.target.value)}
        aria-invalid={erro ? true : undefined}
        aria-describedby={erro ? `${id}-erro` : undefined}
      />
      {erro && (
        <p id={`${id}-erro`} role="alert" className={estilos.erro}>
          {erro}
        </p>
      )}
      <div className={estilos.acoes}>
        <button type="button" className={estilos.botaoSecundario} onClick={onCancelar}>
          {t.cancelar}
        </button>
        <button type="submit" className={modo === 'devolver' ? estilos.botaoSecundarioForte : estilos.botao}>
          {t.enviar}
        </button>
      </div>
    </form>
  );
}

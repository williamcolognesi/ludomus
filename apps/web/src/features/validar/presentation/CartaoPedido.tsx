'use client';

import { useId, useState } from 'react';
import { rotuloMoedas } from '../domain/formatar';
import type { CartaoPedido as Cartao } from '../domain/tipos';
import { validarRecado } from '../domain/validar';
import estilos from './validar.module.css';

export const SUGESTOES_DE_RECUSA = ['Neste fim de semana não vai dar. Escolhe outro dia?', 'Vamos combinar esse juntos primeiro.'];

type Props = { cartao: Cartao; recadoInicial?: string; onEntregar: () => void; onRecusar: (recado: string) => void };

export function CartaoPedido({ cartao: c, recadoInicial, onEntregar, onRecusar }: Props) {
  const id = useId();
  const [recusando, setRecusando] = useState(recadoInicial !== undefined);
  const [recado, setRecado] = useState(recadoInicial ?? '');
  const [erro, setErro] = useState<string | null>(null);
  const tituloId = `titulo-${c.id}`;

  function recusar(e: React.FormEvent) {
    e.preventDefault();
    const problema = validarRecado(recado, true);
    if (problema) return setErro(problema);
    onRecusar(recado.trim());
  }

  return (
    <article id={`cartao-${c.id}`} tabIndex={-1} className={estilos.cartao} aria-labelledby={tituloId}>
      <div className={estilos.topo}>
        <span className={c.kid ? estilos.jogadorKid : estilos.jogadorTeen}>{c.jogador}</span>
      </div>
      <h3 id={tituloId} className={estilos.tituloMissao}>
        {c.titulo}
      </h3>
      <p className={estilos.dica}>{c.texto}</p>

      {recusando ? (
        <form className={estilos.formRecado} onSubmit={recusar} noValidate>
          <label htmlFor={`${id}-recado`} className={estilos.rotulo}>
            Recado para {c.jogador} (obrigatório)
          </label>
          <div className={estilos.sugestoes}>
            {SUGESTOES_DE_RECUSA.map((s) => (
              <button key={s} type="button" className={estilos.chip} onClick={() => setRecado(s)}>
                {s}
              </button>
            ))}
          </div>
          <textarea
            id={`${id}-recado`}
            className={estilos.campo}
            value={recado}
            maxLength={280}
            rows={2}
            onChange={(e) => setRecado(e.target.value)}
            aria-invalid={erro ? true : undefined}
            aria-describedby={erro ? `${id}-erro` : `${id}-nota`}
          />
          {erro && (
            <p id={`${id}-erro`} role="alert" className={estilos.erro}>
              {erro}
            </p>
          )}
          <p id={`${id}-nota`} className={estilos.dica}>
            As {rotuloMoedas(c.preco)} voltam para {c.jogador} na hora, e o recado aparece na loja e no extrato.
          </p>
          <div className={estilos.acoes}>
            <button
              type="button"
              className={estilos.botaoSecundario}
              onClick={() => {
                setRecusando(false);
                setErro(null);
              }}
            >
              Voltar
            </button>
            <button type="submit" className={estilos.botaoPerigo}>
              Recusar e devolver as moedas
            </button>
          </div>
        </form>
      ) : (
        <div className={estilos.acoes}>
          <button type="button" className={estilos.botao} onClick={onEntregar}>
            Marcar como entregue
          </button>
          <button type="button" className={estilos.botaoSecundario} onClick={() => setRecusando(true)}>
            Recusar com recado
          </button>
        </div>
      )}
    </article>
  );
}

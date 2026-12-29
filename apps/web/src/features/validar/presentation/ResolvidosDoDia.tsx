import type { ReactNode } from 'react';
import type { CartaoResolvido } from '../domain/tipos';
import estilos from './validar.module.css';

type Props = { titulo: string; cartoes: CartaoResolvido[]; nota: ReactNode };

/** "Resolvidos hoje" (pedidos) e "Respondidas hoje" (sugestões): fechado, só o dia. */
export function ResolvidosDoDia({ titulo, cartoes, nota }: Props) {
  if (cartoes.length === 0) return null;
  return (
    <details className={estilos.validadas}>
      <summary className={estilos.resumo}>
        {titulo} ({cartoes.length})
      </summary>
      <ul className={estilos.listaValidadas}>
        {cartoes.map((c) => (
          <li key={c.id} className={estilos.validada}>
            <span className={c.kid ? estilos.jogadorKid : estilos.jogadorTeen}>{c.jogador}</span>
            <span className={estilos.tituloValidada}>{c.titulo}</span>
            <span className={estilos.meta}>{c.linha}</span>
          </li>
        ))}
      </ul>
      <p className={estilos.dica}>{nota}</p>
    </details>
  );
}

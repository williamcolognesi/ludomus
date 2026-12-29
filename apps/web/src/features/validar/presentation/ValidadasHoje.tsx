'use client';

import Link from 'next/link';
import { useState } from 'react';
import type { CartaoValidada } from '../domain/tipos';
import { FormularioRecado } from './FormularioRecado';
import estilos from './validar.module.css';

type Props = {
  cartoes: CartaoValidada[];
  guildaId: string;
  onElogiar: (id: string, recado: string) => Promise<string | null>;
};

export function ValidadasHoje({ cartoes, guildaId, onElogiar }: Props) {
  const [elogiando, setElogiando] = useState<string | null>(null);
  if (cartoes.length === 0) return null;

  return (
    <details className={estilos.validadas}>
      <summary className={estilos.resumo}>Validadas hoje ({cartoes.length})</summary>
      <ul className={estilos.listaValidadas}>
        {cartoes.map((c) => (
          <li key={c.id} className={estilos.validada}>
            <span className={c.kid ? estilos.jogadorKid : estilos.jogadorTeen}>{c.jogador}</span>
            <span className={estilos.tituloValidada}>{c.titulo}</span>
            <span className={estilos.meta}>{c.linha}</span>
            {c.recado && (
              <p className={estilos.dica}>
                Recado enviado: “{c.recado}” {c.jogador} vê em Conquistas.
              </p>
            )}
            {c.podeElogiar &&
              (elogiando === c.id ? (
                <FormularioRecado
                  modo="elogiar"
                  onCancelar={() => setElogiando(null)}
                  onEnviar={async (texto) => {
                    const erro = await onElogiar(c.id, texto!);
                    if (!erro) setElogiando(null);
                    return erro;
                  }}
                />
              ) : (
                <button
                  type="button"
                  className={estilos.botaoSecundario}
                  aria-label={`Elogiar ${c.titulo}, de ${c.jogador}`}
                  onClick={() => setElogiando(c.id)}
                >
                  Elogiar
                </button>
              ))}
          </li>
        ))}
      </ul>
      <p className={estilos.dica}>
        Aprovar é definitivo: o “Desfazer” aparece só por 5 segundos no aviso, antes de a aprovação chegar ao jogador. Depois disso, as moedas que entraram não saem.
      </p>
      <Link href={`/g/${guildaId}/acompanhamento`} className={estilos.link}>
        Ver histórico completo ›
      </Link>
    </details>
  );
}

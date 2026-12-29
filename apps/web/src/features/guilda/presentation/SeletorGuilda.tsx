'use client';

import { useRouter } from 'next/navigation';
import { useState } from 'react';
import type { GuildaResumo } from '../domain/tipos';
import estilos from './MenuLateral.module.css';

type Props = { guildaAtualId: string; guildas: GuildaResumo[] };

/** Troca de guilda só ao confirmar com "Abrir": mudar a opção não muda de página (WCAG 3.2.2). */
export function SeletorGuilda({ guildaAtualId, guildas }: Props) {
  const router = useRouter();
  const [escolhida, setEscolhida] = useState(guildaAtualId);
  if (guildas.length < 2) {
    return <p className={estilos.nomeGuilda}>{guildas.find((g) => g.id === guildaAtualId)?.nome}</p>;
  }
  return (
    <form
      className={estilos.seletor}
      onSubmit={(e) => {
        e.preventDefault();
        if (escolhida !== guildaAtualId) router.push(`/g/${escolhida}`);
      }}
    >
      <label className={estilos.rotuloSeletor} htmlFor="seletor-guilda">
        Guilda
      </label>
      <div className={estilos.linhaSeletor}>
        <select id="seletor-guilda" className={estilos.select} value={escolhida} onChange={(e) => setEscolhida(e.target.value)}>
          {guildas.map((g) => (
            <option key={g.id} value={g.id}>
              {g.nome}
            </option>
          ))}
        </select>
        <button type="submit" className={estilos.abrir}>
          Abrir
        </button>
      </div>
    </form>
  );
}

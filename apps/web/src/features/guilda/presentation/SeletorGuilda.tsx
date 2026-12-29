'use client';

import { useRouter } from 'next/navigation';
import type { GuildaResumo } from '../domain/tipos';
import estilos from './MenuLateral.module.css';

type Props = { guildaAtualId: string; guildas: GuildaResumo[] };

export function SeletorGuilda({ guildaAtualId, guildas }: Props) {
  const router = useRouter();
  if (guildas.length < 2) {
    return <p className={estilos.nomeGuilda}>{guildas.find((g) => g.id === guildaAtualId)?.nome}</p>;
  }
  return (
    <label className={estilos.seletor}>
      <span className={estilos.rotuloSeletor}>Guilda</span>
      <select
        className={estilos.select}
        value={guildaAtualId}
        onChange={(e) => router.push(`/g/${e.target.value}`)}
      >
        {guildas.map((g) => (
          <option key={g.id} value={g.id}>
            {g.nome}
          </option>
        ))}
      </select>
    </label>
  );
}

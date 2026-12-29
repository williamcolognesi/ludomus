'use client';

import { useId, useState } from 'react';
import { validarMoedas } from '../domain/loja-sugestoes';
import type { Dificuldade, ParametrosSugestao, Periodo } from '../domain/repositorio';
import type { CartaoSugestao as Cartao } from '../domain/tipos';
import { validarRecado } from '../domain/validar';
import estilos from './validar.module.css';

const DIFICULDADES: [Dificuldade, string][] = [
  ['facil', 'Fácil · 10 XP'],
  ['media', 'Média · 15 XP'],
  ['dificil', 'Difícil · 20 XP'],
  ['desafio', 'Desafio · 25 XP'],
];
const PERIODOS: [Periodo, string][] = [
  ['manha', 'Manhã'],
  ['tarde', 'Tarde'],
  ['noite', 'Noite'],
];

/** O que o Guardião já tinha escolhido antes de um Desfazer. */
export type RascunhoSugestao = Partial<ParametrosSugestao>;

type Props = { cartao: Cartao; inicial?: RascunhoSugestao; onAprovar: (p: ParametrosSugestao) => void; onParaDepois: (recado: string | null) => void };

function Opcoes<T extends string>({ titulo, opcoes, valor, onEscolher }: { titulo: string; opcoes: [T, string][]; valor: T; onEscolher: (v: T) => void }) {
  return (
    <fieldset className={estilos.grupo}>
      <legend className={estilos.rotulo}>{titulo}</legend>
      <div className={estilos.sugestoes}>
        {opcoes.map(([v, rotulo]) => (
          <button key={v} type="button" className={estilos.chip} aria-pressed={valor === v} onClick={() => onEscolher(v)}>
            {rotulo}
          </button>
        ))}
      </div>
    </fieldset>
  );
}

export function CartaoSugestao({ cartao: c, inicial = {}, onAprovar, onParaDepois }: Props) {
  const id = useId();
  const [dificuldade, setDificuldade] = useState<Dificuldade>(inicial.dificuldade ?? 'media');
  const [moedas, setMoedas] = useState(String(inicial.moedas ?? 10));
  const [data, setData] = useState(inicial.data && c.dias.some((d) => d.data === inicial.data) ? inicial.data : c.diaPadrao);
  const [periodo, setPeriodo] = useState<Periodo>(inicial.periodo ?? 'tarde');
  const [recado, setRecado] = useState(inicial.recado ?? '');
  const [erroMoedas, setErroMoedas] = useState<string | null>(null);
  const [erroRecado, setErroRecado] = useState<string | null>(null);
  const tituloId = `titulo-${c.id}`;

  const recadoLimpo = () => {
    const problema = validarRecado(recado, false);
    setErroRecado(problema);
    return problema ? undefined : recado.trim() || null;
  };

  function aprovar() {
    const problemaMoedas = validarMoedas(moedas);
    setErroMoedas(problemaMoedas);
    const r = recadoLimpo();
    if (problemaMoedas || r === undefined) return;
    onAprovar({ dificuldade, moedas: Number(moedas.trim()), data, periodo, recado: r });
  }

  function paraDepois() {
    const r = recadoLimpo();
    if (r !== undefined) onParaDepois(r);
  }

  return (
    <article id={`cartao-${c.id}`} tabIndex={-1} className={estilos.cartao} aria-labelledby={tituloId}>
      <div className={estilos.topo}>
        <span className={c.kid ? estilos.jogadorKid : estilos.jogadorTeen}>{c.jogador}</span>
      </div>
      <h3 id={tituloId} className={estilos.tituloMissao}>
        {c.titulo}
      </h3>
      <p className={estilos.meta}>{c.linha}</p>

      <Opcoes titulo="Dificuldade" opcoes={DIFICULDADES} valor={dificuldade} onEscolher={setDificuldade} />

      <div className={estilos.grupo}>
        <label htmlFor={`${id}-moedas`} className={estilos.rotulo}>
          Moedas
        </label>
        <input
          id={`${id}-moedas`}
          type="number"
          inputMode="numeric"
          min={0}
          max={1000}
          step={1}
          className={estilos.campoMoedas}
          value={moedas}
          onChange={(e) => setMoedas(e.target.value)}
          aria-invalid={erroMoedas ? true : undefined}
          aria-describedby={erroMoedas ? `${id}-erro-moedas` : undefined}
        />
        {erroMoedas && (
          <p id={`${id}-erro-moedas`} role="alert" className={estilos.erro}>
            {erroMoedas}
          </p>
        )}
      </div>

      <fieldset className={estilos.grupo}>
        <legend className={estilos.rotulo}>Quando vai aparecer para {c.jogador}</legend>
        <div className={estilos.sugestoes} role="group" aria-label="Dia">
          {c.dias.map((d) => (
            <button key={d.data} type="button" className={estilos.chip} aria-pressed={data === d.data} onClick={() => setData(d.data)}>
              {d.rotulo}
            </button>
          ))}
        </div>
        <div className={estilos.sugestoes} role="group" aria-label="Período">
          {PERIODOS.map(([v, rotulo]) => (
            <button key={v} type="button" className={estilos.chip} aria-pressed={periodo === v} onClick={() => setPeriodo(v)}>
              {rotulo}
            </button>
          ))}
        </div>
      </fieldset>

      <div className={estilos.grupo}>
        <label htmlFor={`${id}-recado`} className={estilos.rotulo}>
          Recado para {c.jogador} (opcional · aparece em Minhas ideias)
        </label>
        <input
          id={`${id}-recado`}
          className={estilos.campo}
          value={recado}
          maxLength={280}
          placeholder="Ex.: Adorei a ideia!"
          onChange={(e) => setRecado(e.target.value)}
          aria-invalid={erroRecado ? true : undefined}
          aria-describedby={erroRecado ? `${id}-erro-recado` : undefined}
        />
        {erroRecado && (
          <p id={`${id}-erro-recado`} role="alert" className={estilos.erro}>
            {erroRecado}
          </p>
        )}
      </div>

      <div className={estilos.acoes}>
        <button type="button" className={estilos.botao} onClick={aprovar}>
          Aprovar missão
        </button>
        <button type="button" className={estilos.botaoSecundario} onClick={paraDepois}>
          Fica para outra vez
        </button>
      </div>
    </article>
  );
}

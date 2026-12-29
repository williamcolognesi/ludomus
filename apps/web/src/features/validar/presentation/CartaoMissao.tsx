'use client';

import { useState } from 'react';
import type { CartaoFila } from '../domain/tipos';
import { FormularioRecado } from './FormularioRecado';
import estilos from './validar.module.css';

const EXPIROU =
  'A prova expirou. Para proteger a privacidade do jogador, fotos e áudios são apagados depois de 7 dias sem resposta. Ainda dá para aprovar ou devolver.';

type Props = {
  cartao: CartaoFila;
  selecionado: boolean;
  onSelecionar: (marcado: boolean) => void;
  onAprovar: (recado: string | null) => void;
  onDevolver: (recado: string) => void;
};

const FOTO_INDISPONIVEL = 'Não foi possível mostrar a foto agora.';
const AUDIO_INDISPONIVEL = 'Não foi possível tocar o áudio agora.';

export function CartaoMissao({ cartao: c, selecionado, onSelecionar, onAprovar, onDevolver }: Props) {
  const [aberto, setAberto] = useState<'aprovar' | 'devolver' | null>(null);
  const [provaFalhou, setProvaFalhou] = useState(false);
  const tituloId = `titulo-${c.id}`;
  const descricao = `${c.titulo}, de ${c.jogador}`;

  return (
    <article id={`cartao-${c.id}`} tabIndex={-1} className={estilos.cartao} aria-labelledby={tituloId}>
      <div className={estilos.topo}>
        <span className={c.kid ? estilos.jogadorKid : estilos.jogadorTeen}>{c.jogador}</span>
        <span className={estilos.meta}>
          {c.prova} · {c.quando}
        </span>
        {c.selecionavel && (
          <label className={estilos.selecionar}>
            <input type="checkbox" checked={selecionado} onChange={(e) => onSelecionar(e.target.checked)} aria-label={`Selecionar ${descricao}`} />
            <span aria-hidden="true">Selecionar</span>
          </label>
        )}
      </div>

      <h3 id={tituloId} className={estilos.tituloMissao}>
        {c.titulo}
      </h3>
      <p className={estilos.meta}>{[c.habilidade, c.pontos].filter(Boolean).join(' · ')}</p>

      {c.provaExpirou && <p className={estilos.avisoExpirou}>{EXPIROU}</p>}
      {(c.provaIndisponivel === 'foto' || (c.provaTipo === 'foto' && provaFalhou)) && <p className={estilos.dica}>{FOTO_INDISPONIVEL}</p>}
      {(c.provaIndisponivel === 'audio' || (c.provaTipo === 'audio' && provaFalhou)) && <p className={estilos.dica}>{AUDIO_INDISPONIVEL}</p>}
      {c.provaTipo === 'foto' && c.provaUrl && (
        <>
          {!provaFalhou && (
            // eslint-disable-next-line @next/next/no-img-element -- link assinado e temporário, fora do otimizador
            <img className={estilos.foto} src={c.provaUrl} alt={`Foto enviada por ${c.jogador}: ${c.titulo}`} onError={() => setProvaFalhou(true)} />
          )}
          <p className={estilos.dica}>A foto é apagada depois que você aprovar ou devolver.</p>
        </>
      )}
      {c.provaTipo === 'audio' && c.provaUrl && (
        <>
          {!provaFalhou && (
            <audio
              className={estilos.audio}
              controls
              src={c.provaUrl}
              aria-label={`Áudio enviado por ${c.jogador}: ${c.titulo}`}
              onError={() => setProvaFalhou(true)}
            />
          )}
          <p className={estilos.dica}>Ouça antes de confirmar: o áudio é apagado depois que você aprovar ou devolver.</p>
        </>
      )}
      {c.frase && <blockquote className={estilos.frase}>“{c.frase}”</blockquote>}
      {c.notaAjuda && <p className={estilos.notaAjuda}>{c.notaAjuda}</p>}

      {aberto ? (
        <FormularioRecado
          modo={aberto}
          onCancelar={() => setAberto(null)}
          onEnviar={(texto) => {
            if (aberto === 'aprovar') onAprovar(texto);
            else onDevolver(texto!);
          }}
        />
      ) : (
        <div className={estilos.acoes}>
          <button type="button" className={estilos.botao} onClick={() => setAberto('aprovar')}>
            Aprovar
          </button>
          <button type="button" className={estilos.botaoSecundario} onClick={() => setAberto('devolver')}>
            Devolver com recado
          </button>
        </div>
      )}
    </article>
  );
}

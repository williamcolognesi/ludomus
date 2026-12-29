'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useEffect, useRef, useState } from 'react';
import { FilaDesfazer } from '../domain/fila-desfazer';
import { resumoDoLote } from '../domain/formatar';
import type { CartaoFila, CartaoValidada } from '../domain/tipos';
import { CartaoMissao } from './CartaoMissao';
import estilos from './validar.module.css';
import { ValidadasHoje } from './ValidadasHoje';

/** Cada ação devolve a mensagem de erro do banco (ou `null`/lista vazia se deu certo). */
export type AcoesValidar = {
  aprovar: (id: string, recado: string | null) => Promise<string | null>;
  aprovarLote: (ids: string[]) => Promise<string[]>;
  devolver: (id: string, recado: string) => Promise<string | null>;
  elogiar: (id: string, recado: string) => Promise<string | null>;
};

type Acao =
  | { tipo: 'aprovar'; id: string; recado: string | null }
  | { tipo: 'devolver'; id: string; recado: string }
  | { tipo: 'lote'; ids: string[] };

const idsDa = (a: Acao) => (a.tipo === 'lote' ? a.ids : [a.id]);

const textoDoAviso = (a: Acao) =>
  a.tipo === 'lote'
    ? a.ids.length === 1
      ? 'Missão aprovada'
      : `${a.ids.length} missões aprovadas`
    : a.tipo === 'aprovar'
      ? 'Missão aprovada'
      : 'Missão devolvida';

type Props = { guildaId: string; fila: CartaoFila[]; validadas: CartaoValidada[]; acoes: AcoesValidar };

export function TelaValidar({ guildaId, fila, validadas, acoes }: Props) {
  const router = useRouter();
  const [ocultos, setOcultos] = useState<string[]>([]);
  const [selecao, setSelecao] = useState<string[]>([]);
  const [aviso, setAviso] = useState<string | null>(null);
  const [erro, setErro] = useState<string | null>(null);

  // Referências estáveis para o envio, que roda depois de 5 s (ou ao sair da tela).
  const ultimas = useRef({ acoes, router });
  ultimas.current = { acoes, router };

  const filaDesfazer = useRef<FilaDesfazer<Acao> | null>(null);
  if (!filaDesfazer.current) {
    filaDesfazer.current = new FilaDesfazer<Acao>(async (acao) => {
      setAviso(null);
      const { acoes: a, router: r } = ultimas.current;
      const erros =
        acao.tipo === 'lote'
          ? await a.aprovarLote(acao.ids)
          : [acao.tipo === 'aprovar' ? await a.aprovar(acao.id, acao.recado) : await a.devolver(acao.id, acao.recado)].filter(
              (e): e is string => !!e,
            );
      setErro(erros.length ? erros.join(' ') : null);
      r.refresh();
    });
  }

  // Dados novos do servidor: só continua escondido o que ainda está esperando o "Desfazer".
  useEffect(() => {
    const pendente = filaDesfazer.current?.pendente;
    setOcultos(pendente ? idsDa(pendente) : []);
  }, [fila]);

  // Sair da tela envia na hora o que estava pendente.
  useEffect(() => () => filaDesfazer.current?.enviarAgora(), []);

  function agendar(acao: Acao) {
    setErro(null);
    filaDesfazer.current!.agendar(acao);
    const ids = idsDa(acao);
    setOcultos((o) => [...o, ...ids]);
    setSelecao((s) => s.filter((id) => !ids.includes(id)));
    setAviso(textoDoAviso(acao));
  }

  function desfazer() {
    const acao = filaDesfazer.current!.desfazer();
    if (acao) {
      const ids = idsDa(acao);
      setOcultos((o) => o.filter((id) => !ids.includes(id)));
    }
    setAviso(null);
  }

  const visiveis = fila.filter((c) => !ocultos.includes(c.id));
  const selecionaveis = visiveis.filter((c) => c.selecionavel).map((c) => c.id);
  const todasMarcadas = selecionaveis.length > 0 && selecionaveis.every((id) => selecao.includes(id));
  const nomes = selecao.map((id) => fila.find((c) => c.id === id)?.jogador ?? '');

  return (
    <>
      {erro && (
        <p role="alert" className={estilos.erroGeral}>
          {erro}
        </p>
      )}

      {visiveis.length === 0 && validadas.length === 0 ? (
        <section className={estilos.vazio} aria-labelledby="titulo-vazio">
          <h2 id="titulo-vazio" className={estilos.vazioTitulo}>
            Nada para validar ainda
          </h2>
          <p className={estilos.dica}>
            Quando um jogador terminar uma missão que pede confirmação, trocar moedas na loja ou sugerir uma missão, aparece aqui. Missões “conta na hora”
            não passam por aqui.
          </p>
          <Link href={`/g/${guildaId}/missoes`} className={estilos.link}>
            Criar a primeira missão ›
          </Link>
        </section>
      ) : (
        <>
          {visiveis.length > 0 && (
            <div className={estilos.barraLote}>
              <label className={estilos.selecionar}>
                <input
                  type="checkbox"
                  checked={todasMarcadas}
                  disabled={selecionaveis.length === 0}
                  onChange={(e) => setSelecao(e.target.checked ? selecionaveis : [])}
                />
                Selecionar todas
              </label>
              <span className={estilos.meta}>{selecao.length} selecionada(s)</span>
              <button type="button" className={estilos.botao} disabled={selecao.length === 0} onClick={() => agendar({ tipo: 'lote', ids: selecao })}>
                {selecao.length ? `Aprovar selecionadas (${resumoDoLote(nomes)})` : 'Aprovar selecionadas'}
              </button>
            </div>
          )}

          <ul className={estilos.lista} aria-label="Missões esperando">
            {visiveis.map((c) => (
              <li key={c.id}>
                <CartaoMissao
                  cartao={c}
                  selecionado={selecao.includes(c.id)}
                  onSelecionar={(marcado) => setSelecao((s) => (marcado ? [...s, c.id] : s.filter((id) => id !== c.id)))}
                  onAprovar={(recado) => agendar({ tipo: 'aprovar', id: c.id, recado })}
                  onDevolver={(recado) => agendar({ tipo: 'devolver', id: c.id, recado })}
                />
              </li>
            ))}
          </ul>

          <ValidadasHoje
            cartoes={validadas}
            guildaId={guildaId}
            onElogiar={async (id, recado) => {
              const e = await acoes.elogiar(id, recado);
              router.refresh();
              return e;
            }}
          />
        </>
      )}

      {/* A região de status existe sempre, para o leitor de tela anunciar o aviso quando ele aparece. */}
      <div role="status" className={aviso ? estilos.aviso : undefined}>
        {aviso && (
          <>
            {aviso}
            <button type="button" className={estilos.desfazer} onClick={desfazer}>
              Desfazer
            </button>
          </>
        )}
      </div>
    </>
  );
}

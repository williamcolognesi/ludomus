'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useEffect, useRef, useState } from 'react';
import { FilaDesfazer } from '../domain/fila-desfazer';
import { resumoDoLote } from '../domain/formatar';
import { MENSAGEM_PADRAO } from '../domain/validar';
import type { CartaoFila, CartaoValidada } from '../domain/tipos';
import { CartaoMissao } from './CartaoMissao';
import estilos from './validar.module.css';
import { ValidadasHoje } from './ValidadasHoje';

/** Cada ação devolve a mensagem de erro do banco (ou `null`/lista vazia se deu certo). */
export type AcoesValidar = {
  aprovar: (id: string, recado: string | null) => Promise<string | null>;
  aprovarLote: (ids: string[]) => Promise<{ id: string; erro: string }[]>;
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
  // Para onde o foco vai depois que um cartão some ou volta: id de um cartão ou 'lista'.
  const [foco, setFoco] = useState<string | null>(null);
  const regiaoAviso = useRef<HTMLDivElement>(null);
  const lista = useRef<HTMLUListElement>(null);

  // Referências estáveis para o envio, que roda depois de 5 s (ou ao sair da tela).
  const ultimas = useRef({ acoes, router, fila });
  ultimas.current = { acoes, router, fila };

  const filaDesfazer = useRef<FilaDesfazer<Acao> | null>(null);
  if (!filaDesfazer.current) {
    filaDesfazer.current = new FilaDesfazer<Acao>(async (acao) => {
      // Se o foco estava no "Desfazer", ele não pode sumir junto com o aviso.
      if (regiaoAviso.current?.contains(document.activeElement)) setFoco('primeiro');
      setAviso(null);
      const { acoes: a, router: r, fila: f } = ultimas.current;
      const nomeDa = (id: string) => {
        const c = f.find((x) => x.id === id);
        return c ? `${c.titulo} (${c.jogador})` : 'Uma missão';
      };
      try {
        if (acao.tipo === 'lote') {
          const falhas = await a.aprovarLote(acao.ids);
          setErro(falhas.length ? falhas.map((x) => `${nomeDa(x.id)}: ${x.erro}`).join(' ') : null);
        } else {
          const e = acao.tipo === 'aprovar' ? await a.aprovar(acao.id, acao.recado) : await a.devolver(acao.id, acao.recado);
          setErro(e);
        }
      } catch {
        // Falha de rede: nada foi salvo, então o cartão volta para a fila.
        const ids = idsDa(acao);
        setOcultos((o) => o.filter((id) => !ids.includes(id)));
        setErro(MENSAGEM_PADRAO);
      }
      r.refresh();
    });
  }

  // Dados novos do servidor: só continua escondido o que ainda está esperando o "Desfazer".
  useEffect(() => {
    const pendente = filaDesfazer.current?.pendente;
    setOcultos(pendente ? idsDa(pendente) : []);
    // O que outro Guardião já validou sai da seleção.
    setSelecao((s) => s.filter((id) => fila.some((c) => c.id === id)));
  }, [fila]);

  useEffect(() => {
    if (!foco) return;
    const alvo =
      foco === 'lista' || foco === 'primeiro'
        ? (lista.current?.querySelector<HTMLElement>('article') ?? lista.current ?? document.getElementById('titulo-vazio'))
        : document.getElementById(`cartao-${foco}`);
    alvo?.focus();
    setFoco(null);
  }, [foco]);

  // Sair da tela envia na hora o que estava pendente.
  useEffect(() => () => filaDesfazer.current?.enviarAgora(), []);

  function agendar(acao: Acao) {
    setErro(null);
    filaDesfazer.current!.agendar(acao);
    const ids = idsDa(acao);
    const restantes = fila.filter((c) => !ocultos.includes(c.id) && !ids.includes(c.id));
    const depois = restantes.find((c) => fila.indexOf(c) > fila.findIndex((x) => ids.includes(x.id)));
    setFoco((depois ?? restantes[0])?.id ?? 'lista');
    setOcultos((o) => [...o, ...ids]);
    setSelecao((s) => s.filter((id) => !ids.includes(id)));
    setAviso(textoDoAviso(acao));
  }

  function desfazer() {
    const acao = filaDesfazer.current!.desfazer();
    if (acao) {
      const ids = idsDa(acao);
      setOcultos((o) => o.filter((id) => !ids.includes(id)));
      setFoco(ids[0]);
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
          <h2 id="titulo-vazio" tabIndex={-1} className={estilos.vazioTitulo}>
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

          <ul ref={lista} tabIndex={-1} className={estilos.lista} aria-label="Missões esperando">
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
      <div ref={regiaoAviso} role="status" className={aviso ? estilos.aviso : undefined}>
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

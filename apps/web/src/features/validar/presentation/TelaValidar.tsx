'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useEffect, useRef, useState, type KeyboardEvent } from 'react';
import { FilaDesfazer } from '../domain/fila-desfazer';
import { resumoDoLote } from '../domain/formatar';
import type { Aba } from '../domain/loja-sugestoes';
import type { ParametrosSugestao } from '../domain/repositorio';
import { MENSAGEM_PADRAO } from '../domain/validar';
import type { CartaoFila, CartaoPedido as TipoPedido, CartaoResolvido, CartaoSugestao as TipoSugestao, CartaoValidada } from '../domain/tipos';
import { CartaoPedido } from './CartaoPedido';
import { CartaoSugestao, type RascunhoSugestao } from './CartaoSugestao';
import { ResolvidosDoDia } from './ResolvidosDoDia';
import { CartaoMissao } from './CartaoMissao';
import estilos from './validar.module.css';
import { ValidadasHoje } from './ValidadasHoje';

/** Cada ação devolve a mensagem de erro do banco (ou `null`/lista vazia se deu certo). */
export type AcoesValidar = {
  aprovar: (id: string, recado: string | null) => Promise<string | null>;
  aprovarLote: (ids: string[]) => Promise<{ id: string; erro: string }[]>;
  devolver: (id: string, recado: string) => Promise<string | null>;
  elogiar: (id: string, recado: string) => Promise<string | null>;
  entregar: (id: string) => Promise<string | null>;
  recusar: (id: string, recado: string) => Promise<string | null>;
  aprovarSugestao: (id: string, p: ParametrosSugestao) => Promise<string | null>;
  paraDepois: (id: string, recado: string | null) => Promise<string | null>;
};

type Acao =
  | { tipo: 'aprovar'; id: string; recado: string | null }
  | { tipo: 'devolver'; id: string; recado: string }
  | { tipo: 'lote'; ids: string[] }
  | { tipo: 'entregar'; id: string }
  | { tipo: 'recusar'; id: string; recado: string }
  | { tipo: 'aprovarSugestao'; id: string; p: ParametrosSugestao }
  | { tipo: 'paraDepois'; id: string; recado: string | null };

const idsDa = (a: Acao) => (a.tipo === 'lote' ? a.ids : [a.id]);

const AVISOS: Record<Exclude<Acao['tipo'], 'lote'>, string> = {
  aprovar: 'Missão aprovada',
  devolver: 'Missão devolvida',
  entregar: 'Pedido entregue',
  recusar: 'Pedido recusado',
  aprovarSugestao: 'Sugestão aprovada',
  paraDepois: 'Sugestão para outra vez',
};

const textoDoAviso = (a: Acao) => (a.tipo === 'lote' ? (a.ids.length === 1 ? 'Missão aprovada' : `${a.ids.length} missões aprovadas`) : AVISOS[a.tipo]);

/** Envia uma ação simples e devolve a mensagem de erro do banco (ou `null`). */
function enviarSimples(a: AcoesValidar, acao: Exclude<Acao, { tipo: 'lote' }>): Promise<string | null> {
  switch (acao.tipo) {
    case 'aprovar':
      return a.aprovar(acao.id, acao.recado);
    case 'devolver':
      return a.devolver(acao.id, acao.recado);
    case 'entregar':
      return a.entregar(acao.id);
    case 'recusar':
      return a.recusar(acao.id, acao.recado);
    case 'aprovarSugestao':
      return a.aprovarSugestao(acao.id, acao.p);
    case 'paraDepois':
      return a.paraDepois(acao.id, acao.recado);
  }
}

// Constantes fora do componente: um `[]` novo a cada render dispararia o efeito de dados novos sem parar.
const SEM_PEDIDOS: TipoPedido[] = [];
const SEM_SUGESTOES: TipoSugestao[] = [];
const SEM_RESOLVIDOS: CartaoResolvido[] = [];

const ABAS: [Aba, string][] = [
  ['missoes', 'Missões'],
  ['loja', 'Pedidos da loja'],
  ['sugestoes', 'Sugestões'],
];

type Props = {
  guildaId: string;
  aba?: Aba;
  fila: CartaoFila[];
  validadas: CartaoValidada[];
  pedidos?: TipoPedido[];
  resolvidos?: CartaoResolvido[];
  sugestoes?: TipoSugestao[];
  respondidas?: CartaoResolvido[];
  acoes: AcoesValidar;
};

export function TelaValidar({
  guildaId,
  aba: abaInicial = 'missoes',
  fila,
  validadas,
  pedidos = SEM_PEDIDOS,
  resolvidos = SEM_RESOLVIDOS,
  sugestoes = SEM_SUGESTOES,
  respondidas = SEM_RESOLVIDOS,
  acoes,
}: Props) {
  const router = useRouter();
  const [aba, setAba] = useState<Aba>(abaInicial);
  const abas = useRef<(HTMLButtonElement | null)[]>([]);
  const rascunhos = useRef(new Map<string, RascunhoSugestao | string>());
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
          setErro(await enviarSimples(a, acao));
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
  }, [fila, pedidos, sugestoes]);

  useEffect(() => {
    if (!foco) return;
    const alvo =
      foco === 'lista' || foco === 'primeiro'
        ? (lista.current?.querySelector<HTMLElement>('article') ?? lista.current ?? document.getElementById('titulo-vazio') ?? document.getElementById('vazio-aba'))
        : document.getElementById(`cartao-${foco}`);
    alvo?.focus();
    setFoco(null);
  }, [foco]);

  // Sair da tela envia na hora o que estava pendente.
  useEffect(() => () => filaDesfazer.current?.enviarAgora(), []);

  function agendar(acao: Acao) {
    setErro(null);
    // Se o Guardião desfizer (ou a rede falhar), o cartão volta com o que ele já tinha escolhido.
    if (acao.tipo === 'aprovarSugestao') rascunhos.current.set(acao.id, acao.p);
    else if (acao.tipo === 'paraDepois') rascunhos.current.set(acao.id, { recado: acao.recado ?? undefined });
    else if (acao.tipo === 'recusar') rascunhos.current.set(acao.id, acao.recado);
    filaDesfazer.current!.agendar(acao);
    const ids = idsDa(acao);
    const daAba: { id: string }[] = aba === 'loja' ? pedidos : aba === 'sugestoes' ? sugestoes : fila;
    const restantes = daAba.filter((c) => !ocultos.includes(c.id) && !ids.includes(c.id));
    const depois = restantes.find((c) => daAba.indexOf(c) > daAba.findIndex((x) => ids.includes(x.id)));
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

  function trocarAba(nova: Aba) {
    if (nova === aba) return;
    // A ação pendente vai para o banco antes de sair da aba.
    filaDesfazer.current!.enviarAgora();
    setAviso(null);
    setErro(null);
    setAba(nova);
    window.history.replaceState(null, '', `?aba=${nova}`);
  }

  function teclaNasAbas(e: KeyboardEvent) {
    if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
    const atual = abas.current.findIndex((b) => b === document.activeElement);
    const proxima = (atual + (e.key === 'ArrowRight' ? 1 : ABAS.length - 1)) % ABAS.length;
    abas.current[proxima]?.focus();
    e.preventDefault();
  }

  const visiveis = fila.filter((c) => !ocultos.includes(c.id));
  const pedidosVisiveis = pedidos.filter((c) => !ocultos.includes(c.id));
  const sugestoesVisiveis = sugestoes.filter((c) => !ocultos.includes(c.id));
  const numeros: Record<Aba, number> = {
    missoes: visiveis.length,
    loja: pedidosVisiveis.length,
    sugestoes: sugestoesVisiveis.length,
  };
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

      <div role="tablist" aria-label="O que validar" className={estilos.abas} onKeyDown={teclaNasAbas}>
        {ABAS.map(([id, rotulo], i) => (
          <button
            key={id}
            ref={(b) => {
              abas.current[i] = b;
            }}
            type="button"
            role="tab"
            id={`aba-${id}`}
            aria-selected={aba === id}
            aria-controls="painel-validar"
            tabIndex={aba === id ? 0 : -1}
            className={estilos.aba}
            onClick={() => trocarAba(id)}
          >
            {rotulo}
            {numeros[id] > 0 && <span className={estilos.numeroAba}>{numeros[id]}</span>}
          </button>
        ))}
      </div>

      <div role="tabpanel" id="painel-validar" aria-labelledby={`aba-${aba}`} className={estilos.painel}>
        {aba === 'loja' ? (
          <>
            {pedidosVisiveis.length === 0 ? (
              <p id="vazio-aba" tabIndex={-1} className={estilos.dica}>
                Nenhum pedido esperando.
              </p>
            ) : (
              <ul ref={lista} tabIndex={-1} className={estilos.lista} aria-label="Pedidos esperando">
                {pedidosVisiveis.map((c) => (
                  <li key={c.id}>
                    <CartaoPedido
                      cartao={c}
                      recadoInicial={rascunhos.current.get(c.id) as string | undefined}
                      onEntregar={() => agendar({ tipo: 'entregar', id: c.id })}
                      onRecusar={(recado) => agendar({ tipo: 'recusar', id: c.id, recado })}
                    />
                  </li>
                ))}
              </ul>
            )}
            <ResolvidosDoDia
              titulo="Resolvidos hoje"
              cartoes={resolvidos}
              nota={
                <>
                  Os dias anteriores ficam em{' '}
                  <Link href={`/g/${guildaId}/acompanhamento`} className={estilos.link}>
                    Acompanhamento › Histórico de moedas
                  </Link>
                  .
                </>
              }
            />
          </>
        ) : aba === 'sugestoes' ? (
          <>
            {sugestoesVisiveis.length === 0 ? (
              <p id="vazio-aba" tabIndex={-1} className={estilos.dica}>
                Nenhuma sugestão esperando.
              </p>
            ) : (
              <ul ref={lista} tabIndex={-1} className={estilos.lista} aria-label="Sugestões esperando">
                {sugestoesVisiveis.map((c) => (
                  <li key={c.id}>
                    <CartaoSugestao
                      cartao={c}
                      inicial={rascunhos.current.get(c.id) as RascunhoSugestao | undefined}
                      onAprovar={(p) => agendar({ tipo: 'aprovarSugestao', id: c.id, p })}
                      onParaDepois={(recado) => agendar({ tipo: 'paraDepois', id: c.id, recado })}
                    />
                  </li>
                ))}
              </ul>
            )}
            <ResolvidosDoDia
              titulo="Respondidas hoje"
              cartoes={respondidas}
              nota={
                <>
                  Mostra só as de hoje. Aprovadas viram missões e ficam em{' '}
                  <Link href={`/g/${guildaId}/missoes`} className={estilos.link}>
                    Missões
                  </Link>
                  ; o jogador vê todas as respostas em Minhas ideias.
                </>
              }
            />
          </>
        ) : visiveis.length === 0 && validadas.length === 0 ? (
          <section className={estilos.vazio} aria-labelledby="titulo-vazio">
            <h2 id="titulo-vazio" tabIndex={-1} className={estilos.vazioTitulo}>
              Nada para validar ainda
            </h2>
            <p className={estilos.dica}>
              Quando um jogador terminar uma missão que pede confirmação, trocar moedas na loja ou sugerir uma missão, aparece aqui. Missões “conta na hora” não
              passam por aqui.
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
      </div>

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

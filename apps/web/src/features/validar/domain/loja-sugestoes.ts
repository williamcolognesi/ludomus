import { diaPadrao, diasDaSugestao, horaSP, inicioDoDiaSP, quandoEnviou, rotuloMoedas } from './formatar';
import type { ParametrosSugestao, RepositorioLoja, RepositorioSugestoes } from './repositorio';
import type { CartaoPedido, CartaoResolvido, CartaoSugestao, Faixa, PedidoResolvido, SugestaoEsperando } from './tipos';
import { mensagemDoErro } from './validar';

const ATE_10: Faixa[] = ['6_8', '9_10'];
const ehKid = (f: Faixa) => ATE_10.includes(f);

export const PEDIDO_JA_RESOLVIDO = 'Este pedido já tinha sido resolvido (entregue, recusado ou cancelado). Veja em Resolvidos hoje.';
const MOEDAS_INVALIDAS = 'As moedas vão de 0 a 1000.';

export type Aba = 'missoes' | 'loja' | 'sugestoes';

export function abaDoParametro(v: string | string[] | undefined): Aba {
  const valor = Array.isArray(v) ? v[0] : v;
  return valor === 'loja' || valor === 'sugestoes' ? valor : 'missoes';
}

const quem = (porId: string | null, porNome: string | null, usuarioId: string) =>
  porId === usuarioId ? 'você' : (porNome ?? 'um Guardião');

function linhaDoPedido(r: PedidoResolvido, usuarioId: string): string {
  const hora = horaSP(r.quando);
  if (r.status === 'cancelado') return `${r.jogadorNome} cancelou · ${rotuloMoedas(r.preco)} devolvidas · ${hora}`;
  const por = quem(r.porId, r.porNome, usuarioId);
  if (r.status === 'entregue') return `Entregue por ${por} · ${hora}`;
  return `Recusado por ${por} · ${rotuloMoedas(r.preco)} devolvidas${r.recado ? ` · “${r.recado}”` : ''}`;
}

export async function carregarLoja(
  repo: RepositorioLoja,
  guildaId: string,
  usuarioId: string,
  agora: Date,
): Promise<{ pedidos: CartaoPedido[]; resolvidos: CartaoResolvido[] }> {
  const [esperando, resolvidos] = await Promise.all([repo.pedidosEsperando(guildaId), repo.pedidosResolvidosDesde(guildaId, inicioDoDiaSP(agora))]);
  return {
    pedidos: [...esperando]
      .sort((a, b) => a.pedidoEm.getTime() - b.pedidoEm.getTime())
      .map((p) => ({
        id: p.id,
        titulo: p.titulo,
        jogador: p.jogadorNome,
        kid: ehKid(p.faixa),
        preco: p.preco,
        texto: `Trocou ${rotuloMoedas(p.preco)} ${quandoEnviou(p.pedidoEm, agora)}. As moedas já foram descontadas. Enquanto espera, ${p.jogadorNome} pode cancelar pelo app.`,
      })),
    resolvidos: [...resolvidos]
      .sort((a, b) => b.quando.getTime() - a.quando.getTime())
      .map((r) => ({ id: r.id, titulo: r.titulo, jogador: r.jogadorNome, kid: ehKid(r.faixa), linha: linhaDoPedido(r, usuarioId) })),
  };
}

const PEDIU: Record<SugestaoEsperando['quando'], string> = { hoje: 'para hoje', amanha: 'para amanhã', semana: 'para esta semana' };

export async function carregarSugestoes(
  repo: RepositorioSugestoes,
  guildaId: string,
  usuarioId: string,
  agora: Date,
): Promise<{ sugestoes: CartaoSugestao[]; respondidas: CartaoResolvido[] }> {
  const [esperando, respondidas] = await Promise.all([
    repo.sugestoesEsperando(guildaId),
    repo.sugestoesRespondidasDesde(guildaId, inicioDoDiaSP(agora)),
  ]);
  const dias = diasDaSugestao(agora);
  return {
    sugestoes: [...esperando]
      .sort((a, b) => a.criadaEm.getTime() - b.criadaEm.getTime())
      .map((s) => {
        const kid = ehKid(s.faixa);
        const habilidade = s.habilidade ? (kid ? s.habilidade.kid : s.habilidade.teen) : null;
        const sugerida = `Sugerida ${quandoEnviou(s.criadaEm, agora).split(',')[0]}`;
        return {
          id: s.id,
          titulo: s.titulo,
          jogador: s.jogadorNome,
          kid,
          linha: [sugerida, habilidade, PEDIU[s.quando]].filter(Boolean).join(' · '),
          dias,
          diaPadrao: diaPadrao(s.quando, dias),
        };
      }),
    respondidas: [...respondidas]
      .sort((a, b) => b.quando.getTime() - a.quando.getTime())
      .map((r) => ({
        id: r.id,
        titulo: r.titulo,
        jogador: r.jogadorNome,
        kid: ehKid(r.faixa),
        linha: `${r.status === 'virou_missao' ? 'Virou missão' : 'Ficou para outra vez'} · por ${quem(r.porId, r.porNome, usuarioId)}`,
      })),
  };
}

async function tentar(acao: () => Promise<{ jaEstavaResolvido: boolean } | void>): Promise<string | null> {
  try {
    const r = await acao();
    return r && r.jaEstavaResolvido ? PEDIDO_JA_RESOLVIDO : null;
  } catch (e) {
    return mensagemDoErro(e);
  }
}

export const entregar = (repo: RepositorioLoja, id: string) => tentar(() => repo.entregar(id));
export const recusar = (repo: RepositorioLoja, id: string, recado: string) => tentar(() => repo.recusar(id, recado));
export const aprovarSugestao = (repo: RepositorioSugestoes, id: string, p: ParametrosSugestao) => tentar(() => repo.aprovarSugestao(id, p));
export const paraDepois = (repo: RepositorioSugestoes, id: string, recado: string | null) => tentar(() => repo.paraDepois(id, recado));

export function validarMoedas(texto: string): string | null {
  const t = texto.trim();
  if (!/^\d+$/.test(t)) return MOEDAS_INVALIDAS;
  return Number(t) <= 1000 ? null : MOEDAS_INVALIDAS;
}

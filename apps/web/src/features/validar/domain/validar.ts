import { horaSP, inicioDoDiaSP, notaDeAjuda, quandoEnviou, rotuloPontos, rotuloProva } from './formatar';
import type { RepositorioValidar } from './repositorio';
import { type CartaoFila, type CartaoValidada, ErroDoBanco, type Faixa } from './tipos';

const ATE_10: Faixa[] = ['6_8', '9_10'];
export const MENSAGEM_PADRAO = 'Não foi possível salvar agora. Tente de novo.';

export const mensagemDoErro = (e: unknown) => (e instanceof ErroDoBanco && e.message ? e.message : MENSAGEM_PADRAO);

export async function carregarValidar(
  repo: RepositorioValidar,
  guildaId: string,
  usuarioId: string,
  agora: Date,
): Promise<{ fila: CartaoFila[]; validadas: CartaoValidada[] }> {
  const [esperando, validadas] = await Promise.all([
    repo.esperando(guildaId),
    repo.validadasDesde(guildaId, inicioDoDiaSP(agora)),
  ]);

  const fila = await Promise.all(
    [...esperando]
      .sort((a, b) => a.feitaEm.getTime() - b.feitaEm.getTime())
      .map(async (o): Promise<CartaoFila> => {
        const kid = ATE_10.includes(o.faixa);
        const deveTerProva = (o.confirmacao === 'foto' || o.confirmacao === 'audio') && !o.provaExpirou;
        const provaUrl = deveTerProva && o.provaCaminho ? await repo.linkDaProva(o.provaCaminho) : null;
        return {
          id: o.id,
          titulo: o.titulo,
          jogador: o.jogadorNome,
          kid,
          habilidade: o.habilidade ? (kid ? o.habilidade.kid : o.habilidade.teen) : null,
          quando: quandoEnviou(o.feitaEm, agora),
          prova: rotuloProva(o.confirmacao),
          pontos: rotuloPontos(o.xp, o.moedas, o.autonomia),
          frase: o.frase,
          provaUrl,
          provaTipo: provaUrl ? (o.confirmacao as 'foto' | 'audio') : null,
          provaExpirou: o.provaExpirou,
          provaIndisponivel: deveTerProva && !provaUrl ? (o.confirmacao as 'foto' | 'audio') : null,
          notaAjuda: o.ajuda ? notaDeAjuda(o.ajuda.etapa, o.ajuda.motivo) : null,
          selecionavel: !o.provaExpirou,
        };
      }),
  );

  const cartoesValidados = [...validadas]
    .sort((a, b) => b.quando.getTime() - a.quando.getTime())
    .map((v): CartaoValidada => {
      const quem = v.porId === usuarioId ? 'você' : v.porNome;
      const acao = v.status === 'concluida' ? 'Aprovada' : 'Devolvida';
      return {
        id: v.id,
        titulo: v.titulo,
        jogador: v.jogadorNome,
        kid: ATE_10.includes(v.faixa),
        linha: `${acao} por ${quem} · ${horaSP(v.quando)}`,
        recado: v.status === 'concluida' ? v.recadoAprovacao : null,
        podeElogiar: v.status === 'concluida' && v.recadoAprovacao === null,
      };
    });

  return { fila, validadas: cartoesValidados };
}

export const RECADO_NAO_ENVIADO =
  'Outro Guardião já tinha aprovado esta missão, e o seu recado não foi enviado. Se ela ainda não tiver recado, use Elogiar em Validadas hoje.';

/** Aprova uma missão; devolve a mensagem para o aviso, ou `null` se deu tudo certo. */
export async function aprovar(repo: RepositorioValidar, id: string, recado: string | null): Promise<string | null> {
  try {
    const { jaEstavaAprovada } = await repo.aprovar(id, recado);
    return jaEstavaAprovada && recado ? RECADO_NAO_ENVIADO : null;
  } catch (e) {
    return mensagemDoErro(e);
  }
}

/** Aprova uma a uma (não há função de lote no banco); continua depois de uma falha e diz qual falhou. */
export async function aprovarLote(repo: RepositorioValidar, ids: string[]): Promise<{ id: string; erro: string }[]> {
  const erros: { id: string; erro: string }[] = [];
  for (const id of ids) {
    try {
      await repo.aprovar(id, null);
    } catch (e) {
      erros.push({ id, erro: mensagemDoErro(e) });
    }
  }
  return erros;
}

export function validarRecado(texto: string, obrigatorio: boolean): string | null {
  const t = texto.trim();
  if (obrigatorio) return t.length >= 2 && t.length <= 280 ? null : 'Escreva um recado de 2 a 280 letras.';
  return t.length <= 280 ? null : 'O recado pode ter até 280 letras.';
}

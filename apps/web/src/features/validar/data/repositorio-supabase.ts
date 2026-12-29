import type { PostgrestError, SupabaseClient } from '@supabase/supabase-js';
import type { Database } from '@/core/supabase/database.types';
import type { ParametrosSugestao, RepositorioLoja, RepositorioSugestoes, RepositorioValidar } from '../domain/repositorio';
import {
  ErroDoBanco,
  type Faixa,
  type OcorrenciaEsperando,
  type OcorrenciaValidada,
  type PedidoEsperando,
  type PedidoResolvido,
  type SugestaoEsperando,
  type SugestaoRespondida,
} from '../domain/tipos';
import { MENSAGEM_PADRAO } from '../domain/validar';

const LINK_SEGUNDOS = 600;

const lancar = (error: PostgrestError | null) => {
  if (error) throw new ErroDoBanco(error.hint || MENSAGEM_PADRAO);
};

export class RepositorioValidarSupabase implements RepositorioValidar, RepositorioLoja, RepositorioSugestoes {
  constructor(private readonly supabase: SupabaseClient<Database>) {}

  private async habilidades() {
    const { data, error } = await this.supabase.from('habilidades').select('codigo, nome_kid, nome_teen');
    if (error) throw error;
    return new Map(data.map((h) => [h.codigo, { kid: h.nome_kid, teen: h.nome_teen }]));
  }

  async esperando(guildaId: string): Promise<OcorrenciaEsperando[]> {
    const [habilidades, { data, error }] = await Promise.all([
      this.habilidades(),
      this.supabase
        .from('missoes_dia')
        .select(
          'id, titulo, habilidade, confirmacao, xp, moedas, autonomia, feita_em, frase, prova_caminho, prova_expirou, jogadores(nome, faixa_idade), pedidos_ajuda(etapa, motivo, criado_em)',
        )
        .eq('guilda_id', guildaId)
        .eq('status', 'aguardando')
        .order('feita_em'),
    ]);
    if (error) throw error;
    return data.map((o) => {
      const ajuda = [...(o.pedidos_ajuda ?? [])].sort((a, b) => b.criado_em.localeCompare(a.criado_em))[0];
      return {
        id: o.id,
        titulo: o.titulo,
        jogadorNome: o.jogadores!.nome,
        faixa: o.jogadores!.faixa_idade,
        habilidade: habilidades.get(o.habilidade) ?? null,
        // 'na_hora' nunca fica aguardando; tratado como confirmação simples por segurança.
        confirmacao: o.confirmacao === 'na_hora' ? 'guardiao' : o.confirmacao,
        xp: o.xp,
        moedas: o.moedas,
        autonomia: o.autonomia,
        feitaEm: new Date(o.feita_em ?? Date.now()),
        frase: o.frase,
        provaCaminho: o.prova_caminho,
        provaExpirou: o.prova_expirou ?? false,
        ajuda: ajuda ? { etapa: ajuda.etapa, motivo: ajuda.motivo } : null,
      };
    });
  }

  async validadasDesde(guildaId: string, desde: Date): Promise<OcorrenciaValidada[]> {
    const campos = 'id, titulo, status, aprovado_em, aprovado_por, devolvido_em, devolvido_por, recado_aprovacao, jogadores(nome, faixa_idade)';
    const [aprovadas, devolvidas] = await Promise.all([
      this.supabase.from('missoes_dia').select(campos).eq('guilda_id', guildaId).eq('status', 'concluida').gte('aprovado_em', desde.toISOString()),
      this.supabase.from('missoes_dia').select(campos).eq('guilda_id', guildaId).eq('status', 'devolvida').gte('devolvido_em', desde.toISOString()),
    ]);
    if (aprovadas.error) throw aprovadas.error;
    if (devolvidas.error) throw devolvidas.error;
    const linhas = [...aprovadas.data, ...devolvidas.data];

    const nomes = await this.primeirosNomes(linhas.map((o) => (o.status === 'concluida' ? o.aprovado_por : o.devolvido_por)));

    return linhas.map((o) => {
      const aprovada = o.status === 'concluida';
      const porId = (aprovada ? o.aprovado_por : o.devolvido_por) ?? '';
      return {
        id: o.id,
        titulo: o.titulo,
        jogadorNome: o.jogadores!.nome,
        faixa: o.jogadores!.faixa_idade,
        status: aprovada ? 'concluida' : 'devolvida',
        quando: new Date((aprovada ? o.aprovado_em : o.devolvido_em)!),
        porId,
        porNome: nomes.get(porId) ?? 'um Guardião',
        recadoAprovacao: o.recado_aprovacao,
      };
    });
  }

  /** Primeiro nome de cada Guardião, por id (quem saiu da guilda pode não aparecer). */
  private async primeirosNomes(ids: (string | null)[]): Promise<Map<string, string>> {
    const unicos = [...new Set(ids.filter((x): x is string => !!x))];
    if (!unicos.length) return new Map();
    const { data, error } = await this.supabase.from('guardioes').select('id, nome').in('id', unicos);
    if (error) throw error;
    return new Map(data.map((g) => [g.id, g.nome.trim().split(/\s+/)[0]]));
  }

  /** Nome e faixa de cada jogador (pedidos_loja liga a jogadores só por recompensas). */
  private async jogadores(ids: string[]): Promise<Map<string, { nome: string; faixa: Faixa }>> {
    const unicos = [...new Set(ids)];
    if (!unicos.length) return new Map();
    const { data, error } = await this.supabase.from('jogadores').select('id, nome, faixa_idade').in('id', unicos);
    if (error) throw error;
    return new Map(data.map((j) => [j.id, { nome: j.nome, faixa: j.faixa_idade }]));
  }

  async pedidosEsperando(guildaId: string): Promise<PedidoEsperando[]> {
    const { data, error } = await this.supabase
      .from('pedidos_loja')
      .select('id, titulo, preco, pedido_em, jogador_id')
      .eq('guilda_id', guildaId)
      .eq('status', 'aguardando')
      .order('pedido_em');
    if (error) throw error;
    const jogadores = await this.jogadores(data.map((p) => p.jogador_id));
    return data.map((p) => ({
      id: p.id,
      titulo: p.titulo,
      jogadorNome: jogadores.get(p.jogador_id)!.nome,
      faixa: jogadores.get(p.jogador_id)!.faixa,
      preco: p.preco,
      pedidoEm: new Date(p.pedido_em),
    }));
  }

  async pedidosResolvidosDesde(guildaId: string, desde: Date): Promise<PedidoResolvido[]> {
    const { data, error } = await this.supabase
      .from('pedidos_loja')
      .select('id, titulo, preco, status, resolvido_em, resolvido_por, recado, jogador_id')
      .eq('guilda_id', guildaId)
      .neq('status', 'aguardando')
      .gte('resolvido_em', desde.toISOString());
    if (error) throw error;
    const [nomes, jogadores] = await Promise.all([this.primeirosNomes(data.map((p) => p.resolvido_por)), this.jogadores(data.map((p) => p.jogador_id))]);
    return data.map((p) => ({
      id: p.id,
      titulo: p.titulo,
      jogadorNome: jogadores.get(p.jogador_id)!.nome,
      faixa: jogadores.get(p.jogador_id)!.faixa,
      preco: p.preco,
      status: p.status as PedidoResolvido['status'],
      quando: new Date(p.resolvido_em!),
      porId: p.resolvido_por,
      porNome: p.resolvido_por ? (nomes.get(p.resolvido_por) ?? null) : null,
      recado: p.recado,
    }));
  }

  async sugestoesEsperando(guildaId: string): Promise<SugestaoEsperando[]> {
    const [habilidades, { data, error }] = await Promise.all([
      this.habilidades(),
      this.supabase
        .from('sugestoes')
        .select('id, titulo, habilidade, quando, criado_em, jogadores(nome, faixa_idade)')
        .eq('guilda_id', guildaId)
        .eq('status', 'esperando')
        .order('criado_em'),
    ]);
    if (error) throw error;
    return data.map((s) => ({
      id: s.id,
      titulo: s.titulo,
      jogadorNome: s.jogadores!.nome,
      faixa: s.jogadores!.faixa_idade,
      habilidade: habilidades.get(s.habilidade) ?? null,
      quando: s.quando,
      criadaEm: new Date(s.criado_em),
    }));
  }

  async sugestoesRespondidasDesde(guildaId: string, desde: Date): Promise<SugestaoRespondida[]> {
    const { data, error } = await this.supabase
      .from('sugestoes')
      .select('id, titulo, status, respondido_em, respondido_por, jogadores(nome, faixa_idade)')
      .eq('guilda_id', guildaId)
      .neq('status', 'esperando')
      .gte('respondido_em', desde.toISOString());
    if (error) throw error;
    const nomes = await this.primeirosNomes(data.map((s) => s.respondido_por));
    return data.map((s) => ({
      id: s.id,
      titulo: s.titulo,
      jogadorNome: s.jogadores!.nome,
      faixa: s.jogadores!.faixa_idade,
      status: s.status as SugestaoRespondida['status'],
      quando: new Date(s.respondido_em!),
      porId: s.respondido_por,
      porNome: s.respondido_por ? (nomes.get(s.respondido_por) ?? null) : null,
    }));
  }

  async entregar(id: string) {
    const { data, error } = await this.supabase.rpc('entregar_pedido', { p_pedido_id: id });
    lancar(error);
    return { jaEstavaResolvido: Boolean(data?.[0]?.ja_estava_resolvido) };
  }

  async recusar(id: string, recado: string) {
    const { data, error } = await this.supabase.rpc('recusar_pedido', { p_pedido_id: id, p_recado: recado });
    lancar(error);
    return { jaEstavaResolvido: Boolean(data?.[0]?.ja_estava_resolvido) };
  }

  async aprovarSugestao(id: string, p: ParametrosSugestao) {
    const { error } = await this.supabase.rpc('aprovar_sugestao', {
      p_sugestao_id: id,
      p_dificuldade: p.dificuldade,
      p_moedas: p.moedas,
      p_data: p.data,
      p_periodo: p.periodo,
      p_recado: p.recado ?? undefined,
    });
    lancar(error);
  }

  async paraDepois(id: string, recado: string | null) {
    const { error } = await this.supabase.rpc('deixar_para_depois', { p_sugestao_id: id, p_recado: recado ?? undefined });
    lancar(error);
  }

  async linkDaProva(caminho: string) {
    const { data, error } = await this.supabase.storage.from('provas').createSignedUrl(caminho, LINK_SEGUNDOS);
    return error ? null : data.signedUrl;
  }

  async aprovar(id: string, recado: string | null) {
    const { data, error } = await this.supabase.rpc('aprovar_missao', { p_ocorrencia_id: id, p_recado: recado ?? undefined });
    lancar(error);
    return { jaEstavaAprovada: Boolean((data as { ja_estava_aprovada?: boolean }[] | null)?.[0]?.ja_estava_aprovada) };
  }

  async devolver(id: string, recado: string) {
    const { error } = await this.supabase.rpc('devolver_missao', { p_ocorrencia_id: id, p_recado: recado });
    lancar(error);
  }

  async elogiar(id: string, recado: string) {
    const { error } = await this.supabase.rpc('elogiar_missao', { p_ocorrencia_id: id, p_recado: recado });
    lancar(error);
  }
}

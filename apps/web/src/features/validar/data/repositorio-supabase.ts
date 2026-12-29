import type { PostgrestError, SupabaseClient } from '@supabase/supabase-js';
import type { Database } from '@/core/supabase/database.types';
import type { RepositorioValidar } from '../domain/repositorio';
import { ErroDoBanco, type OcorrenciaEsperando, type OcorrenciaValidada } from '../domain/tipos';
import { MENSAGEM_PADRAO } from '../domain/validar';

const LINK_SEGUNDOS = 600;

const lancar = (error: PostgrestError | null) => {
  if (error) throw new ErroDoBanco(error.hint || MENSAGEM_PADRAO);
};

export class RepositorioValidarSupabase implements RepositorioValidar {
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

    const ids = [...new Set(linhas.map((o) => (o.status === 'concluida' ? o.aprovado_por : o.devolvido_por)).filter((x): x is string => !!x))];
    const { data: guardioes, error } = ids.length
      ? await this.supabase.from('guardioes').select('id, nome').in('id', ids)
      : { data: [], error: null };
    if (error) throw error;
    const nomes = new Map(guardioes.map((g) => [g.id, g.nome.trim().split(/\s+/)[0]]));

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

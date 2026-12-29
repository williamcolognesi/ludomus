import type { SupabaseClient } from '@supabase/supabase-js';
import type { Database } from '@/core/supabase/database.types';
import type { AlertasDaGuilda, RepositorioGuilda } from '../domain/repositorio';

export class RepositorioGuildaSupabase implements RepositorioGuilda {
  constructor(private readonly supabase: SupabaseClient<Database>) {}

  async minhasGuildas() {
    const { data, error } = await this.supabase.from('guildas').select('id, nome');
    if (error) throw error;
    return data;
  }

  async jogadores(guildaId: string) {
    const { data, error } = await this.supabase
      .from('jogadores')
      .select('id, nome, faixa_idade')
      .eq('guilda_id', guildaId)
      .order('nome');
    if (error) throw error;
    return data.map((j) => ({ id: j.id, nome: j.nome, faixa: j.faixa_idade }));
  }

  async contarValidar(guildaId: string) {
    const contagens = await Promise.all([
      this.supabase.from('missoes_dia').select('id', { count: 'exact', head: true }).eq('guilda_id', guildaId).eq('status', 'aguardando'),
      this.supabase.from('pedidos_loja').select('id', { count: 'exact', head: true }).eq('guilda_id', guildaId).eq('status', 'aguardando'),
      this.supabase.from('sugestoes').select('id', { count: 'exact', head: true }).eq('guilda_id', guildaId).eq('status', 'esperando'),
    ]);
    return contagens.reduce((total, { count, error }) => {
      if (error) throw error;
      return total + (count ?? 0);
    }, 0);
  }

  async alertas(guildaId: string) {
    const { data, error } = await this.supabase.rpc('alertas_da_guilda', { p_guilda_id: guildaId });
    if (error) throw error;
    return data as unknown as AlertasDaGuilda;
  }
}

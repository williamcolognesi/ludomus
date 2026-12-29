import type { Metadata } from 'next';
import { redirect } from 'next/navigation';
import { criarClienteServidor } from '@/core/supabase/server';
import { RepositorioValidarSupabase } from '@/features/validar/data/repositorio-supabase';
import { abaDoParametro, carregarLoja, carregarSugestoes } from '@/features/validar/domain/loja-sugestoes';
import { carregarValidar } from '@/features/validar/domain/validar';
import {
  aprovarAction,
  aprovarLoteAction,
  aprovarSugestaoAction,
  devolverAction,
  elogiarAction,
  entregarAction,
  paraDepoisAction,
  recusarAction,
} from '@/features/validar/presentation/acoes';
import { TelaValidar } from '@/features/validar/presentation/TelaValidar';
import estilos from '../titulo.module.css';

export const metadata: Metadata = { title: 'Validar · Ludomus' };

type Props = { params: Promise<{ guildaId: string }>; searchParams: Promise<{ aba?: string | string[] }> };

export default async function Validar({ params, searchParams }: Props) {
  const [{ guildaId }, { aba }] = await Promise.all([params, searchParams]);
  const supabase = await criarClienteServidor();
  const { data } = await supabase.auth.getUser();
  if (!data.user) redirect('/entrar');
  const repo = new RepositorioValidarSupabase(supabase);
  const agora = new Date();
  const [{ fila, validadas }, { pedidos, resolvidos }, { sugestoes, respondidas }] = await Promise.all([
    carregarValidar(repo, guildaId, data.user.id, agora),
    carregarLoja(repo, guildaId, data.user.id, agora),
    carregarSugestoes(repo, guildaId, data.user.id, agora),
  ]);

  return (
    <>
      <h1 className={estilos.titulo}>Validar</h1>
      <p className={estilos.subtitulo}>Aprove uma a uma ou várias de uma vez, ou devolva com um recado. Devolver nunca tira nada do jogador.</p>
      <TelaValidar
        guildaId={guildaId}
        aba={abaDoParametro(aba)}
        fila={fila}
        validadas={validadas}
        pedidos={pedidos}
        resolvidos={resolvidos}
        sugestoes={sugestoes}
        respondidas={respondidas}
        acoes={{
          aprovar: aprovarAction,
          aprovarLote: aprovarLoteAction,
          devolver: devolverAction,
          elogiar: elogiarAction,
          entregar: entregarAction,
          recusar: recusarAction,
          aprovarSugestao: aprovarSugestaoAction,
          paraDepois: paraDepoisAction,
        }}
      />
    </>
  );
}

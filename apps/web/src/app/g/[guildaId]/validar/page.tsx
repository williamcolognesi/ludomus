import type { Metadata } from 'next';
import { redirect } from 'next/navigation';
import { criarClienteServidor } from '@/core/supabase/server';
import { RepositorioValidarSupabase } from '@/features/validar/data/repositorio-supabase';
import { carregarValidar } from '@/features/validar/domain/validar';
import { aprovarAction, aprovarLoteAction, devolverAction, elogiarAction } from '@/features/validar/presentation/acoes';
import { TelaValidar } from '@/features/validar/presentation/TelaValidar';
import estilos from '../titulo.module.css';

export const metadata: Metadata = { title: 'Validar · Ludomus' };

type Props = { params: Promise<{ guildaId: string }> };

export default async function Validar({ params }: Props) {
  const { guildaId } = await params;
  const supabase = await criarClienteServidor();
  const { data } = await supabase.auth.getUser();
  if (!data.user) redirect('/entrar');
  const { fila, validadas } = await carregarValidar(new RepositorioValidarSupabase(supabase), guildaId, data.user.id, new Date());

  return (
    <>
      <h1 className={estilos.titulo}>Validar</h1>
      <p className={estilos.subtitulo}>Aprove uma a uma ou várias de uma vez, ou devolva com um recado. Devolver nunca tira nada do jogador.</p>
      <TelaValidar
        guildaId={guildaId}
        fila={fila}
        validadas={validadas}
        acoes={{ aprovar: aprovarAction, aprovarLote: aprovarLoteAction, devolver: devolverAction, elogiar: elogiarAction }}
      />
    </>
  );
}

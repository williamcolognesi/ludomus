import { redirect } from 'next/navigation';
import { repositorioGuilda } from '@/features/guilda/data/repositorio-servidor';
import { guildaInicial } from '@/features/guilda/domain/guilda-inicial';

export default async function Inicio() {
  const repo = await repositorioGuilda();
  redirect(guildaInicial(await repo.minhasGuildas()));
}

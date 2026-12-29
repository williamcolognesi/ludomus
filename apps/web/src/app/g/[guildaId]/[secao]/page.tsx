import { notFound } from 'next/navigation';
import { EmConstrucao } from '@/core/ui/EmConstrucao';
import { ITENS_DO_MENU, OUTRAS_PAGINAS } from '@/features/guilda/presentation/itens-do-menu';
import estilos from '../titulo.module.css';

type Props = { params: Promise<{ guildaId: string; secao: string }> };

const SECOES = [...ITENS_DO_MENU.flatMap((g) => g.itens), ...OUTRAS_PAGINAS].filter((i) => i.segmento);

export default async function Secao({ params }: Props) {
  const { secao } = await params;
  const item = SECOES.find((i) => i.segmento === secao);
  if (!item) notFound();

  return (
    <>
      <h1 className={estilos.titulo}>{item.rotulo}</h1>
      <EmConstrucao />
    </>
  );
}

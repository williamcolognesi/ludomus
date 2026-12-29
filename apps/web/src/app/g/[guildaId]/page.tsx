import { repositorioGuilda } from '@/features/guilda/data/repositorio-servidor';
import { ListaJogadores } from '@/features/guilda/presentation/ListaJogadores';
import estilos from './titulo.module.css';

type Props = { params: Promise<{ guildaId: string }> };

// O layout já garantiu que a guilda é do Guardião logado.
export default async function VisaoGeral({ params }: Props) {
  const { guildaId } = await params;
  const repo = await repositorioGuilda();
  const [guildas, jogadores] = await Promise.all([repo.minhasGuildas(), repo.jogadores(guildaId)]);
  const nome = guildas.find((g) => g.id === guildaId)?.nome;

  return (
    <>
      <h1 className={estilos.titulo}>Visão geral</h1>
      <p className={estilos.subtitulo}>{nome}</p>
      <ListaJogadores jogadores={jogadores} />
    </>
  );
}

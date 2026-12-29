import { headers } from 'next/headers';
import { notFound } from 'next/navigation';
import { sairAction } from '@/features/autenticacao/presentation/acoes';
import { repositorioGuilda } from '@/features/guilda/data/repositorio-servidor';
import { carregarPainel } from '@/features/guilda/domain/painel';
import { MenuLateral } from '@/features/guilda/presentation/MenuLateral';
import estilos from './layout.module.css';

type Props = { children: React.ReactNode; params: Promise<{ guildaId: string }> };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export default async function LayoutGuilda({ children, params }: Props) {
  const { guildaId } = await params;
  if (!UUID.test(guildaId)) notFound();
  const painel = await carregarPainel(await repositorioGuilda(), guildaId);
  if (!painel) notFound();
  const caminhoAtual = (await headers()).get('x-caminho') ?? `/g/${guildaId}`;

  return (
    <div className={estilos.grade}>
      <a href="#conteudo" className={estilos.pular}>
        Pular para o conteúdo
      </a>
      <MenuLateral
        guildaId={guildaId}
        guildaNome={painel.guilda.nome}
        guildas={painel.guildas}
        contadores={painel.contadores}
        caminhoAtual={caminhoAtual}
        sairAction={sairAction}
      />
      <main id="conteudo" className={estilos.conteudo}>
        {children}
      </main>
    </div>
  );
}

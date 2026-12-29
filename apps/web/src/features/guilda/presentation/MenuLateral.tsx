import Link from 'next/link';
import type { GuildaResumo } from '../domain/tipos';
import { ITENS_DO_MENU, type ItemDoMenu } from './itens-do-menu';
import estilos from './MenuLateral.module.css';
import { SeletorGuilda } from './SeletorGuilda';

type Props = {
  guildaId: string;
  guildaNome: string;
  guildas: GuildaResumo[];
  contadores: { validar: number; alertas: number };
  caminhoAtual: string;
  sairAction: () => Promise<void>;
};

export function MenuLateral({ guildaId, guildas, contadores, caminhoAtual, sairAction }: Props) {
  const base = `/g/${guildaId}`;
  const href = (item: ItemDoMenu) => (item.segmento ? `${base}/${item.segmento}` : base);

  return (
    <aside className={estilos.menu}>
      <p className={estilos.marca}>Ludomus</p>
      <SeletorGuilda guildaAtualId={guildaId} guildas={guildas} />
      <Link className={estilos.linkSecundario} href={`${base}/nova-guilda`}>
        Criar ou entrar em outra guilda
      </Link>

      <nav aria-label="Menu principal" className={estilos.nav}>
        {ITENS_DO_MENU.map(({ grupo, itens }) => (
          <div key={grupo} className={estilos.grupo}>
            <p className={estilos.tituloGrupo} id={`grupo-${grupo}`}>
              {grupo}
            </p>
            <ul className={estilos.lista} aria-labelledby={`grupo-${grupo}`}>
              {itens.map((item) => {
                const destino = href(item);
                const n = item.contador ? contadores[item.contador] : 0;
                return (
                  <li key={item.rotulo}>
                    <Link
                      href={destino}
                      className={estilos.item}
                      aria-current={caminhoAtual === destino ? 'page' : undefined}
                      aria-label={n > 0 ? `${item.rotulo}, ${n} esperando` : undefined}
                    >
                      {item.rotulo}
                      {n > 0 && (
                        <span className={estilos.contador} aria-hidden="true">
                          {n}
                        </span>
                      )}
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
      </nav>

      <div className={estilos.rodape}>
        <Link className={estilos.linkSecundario} href={`${base}/minha-conta`}>
          Minha conta
        </Link>
        <form action={sairAction}>
          <button type="submit" className={estilos.sair}>
            Sair
          </button>
        </form>
      </div>
    </aside>
  );
}

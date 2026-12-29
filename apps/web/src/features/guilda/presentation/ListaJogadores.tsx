import type { Faixa, Jogador } from '../domain/tipos';
import estilos from './ListaJogadores.module.css';

const FAIXAS: Record<Faixa, string> = {
  '6_8': '6 a 8 anos',
  '9_10': '9 a 10 anos',
  '11_13': '11 a 13 anos',
  '14_18': '14 a 18 anos',
};

const ATE_10: Faixa[] = ['6_8', '9_10'];

export function ListaJogadores({ jogadores }: { jogadores: Jogador[] }) {
  return (
    <section className={estilos.cartao} aria-labelledby="titulo-jogadores">
      <h2 id="titulo-jogadores" className={estilos.titulo}>
        Jogadores
      </h2>
      {jogadores.length === 0 ? (
        <p className={estilos.vazio}>Nenhum jogador ainda.</p>
      ) : (
        <ul className={estilos.lista}>
          {jogadores.map((j) => (
            <li key={j.id} className={estilos.jogador}>
              <span className={ATE_10.includes(j.faixa) ? estilos.nomeKid : estilos.nomeTeen}>{j.nome}</span>
              <span className={estilos.faixa}>{FAIXAS[j.faixa]}</span>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

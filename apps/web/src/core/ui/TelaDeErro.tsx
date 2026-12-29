import estilos from './TelaDeErro.module.css';

export function TelaDeErro({ tentarDeNovo }: { tentarDeNovo: () => void }) {
  return (
    <section className={estilos.cartao} aria-labelledby="titulo-erro">
      <h1 id="titulo-erro" className={estilos.titulo}>
        Algo deu errado
      </h1>
      <p className={estilos.texto}>Não foi possível carregar esta parte do painel agora.</p>
      <button type="button" className={estilos.botao} onClick={tentarDeNovo}>
        Tentar de novo
      </button>
    </section>
  );
}

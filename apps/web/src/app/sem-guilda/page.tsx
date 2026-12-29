import { sairAction } from '@/features/autenticacao/presentation/acoes';
import estilos from '../entrar/page.module.css';

export default function SemGuilda() {
  return (
    <main className={estilos.pagina}>
      <section className={estilos.cartao} aria-labelledby="titulo-sem-guilda">
        <p className={estilos.marca}>Ludomus</p>
        <h1 id="titulo-sem-guilda" className={estilos.titulo}>
          Você ainda não está em nenhuma guilda.
        </h1>
        <p className={estilos.apoio}>Quando receber um convite ou criar a sua guilda, ela aparece aqui.</p>
        <form action={sairAction}>
          <button type="submit" className={estilos.botaoSecundario}>
            Sair
          </button>
        </form>
      </section>
    </main>
  );
}

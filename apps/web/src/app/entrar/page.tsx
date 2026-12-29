import type { Metadata } from 'next';
import { entrarAction } from '@/features/autenticacao/presentation/acoes';
import { FormularioEntrar } from '@/features/autenticacao/presentation/FormularioEntrar';
import estilos from './page.module.css';

export const metadata: Metadata = { title: 'Entrar · Ludomus' };

export default function PaginaEntrar() {
  return (
    <main className={estilos.pagina}>
      <section className={estilos.cartao} aria-labelledby="titulo-entrar">
        <p className={estilos.marca}>Ludomus</p>
        <h1 id="titulo-entrar" className={estilos.titulo}>
          Entrar no painel
        </h1>
        <p className={estilos.apoio}>Área do Guardião: acompanhe e planeje a rotina da sua guilda.</p>
        <FormularioEntrar acao={entrarAction} />
      </section>
    </main>
  );
}

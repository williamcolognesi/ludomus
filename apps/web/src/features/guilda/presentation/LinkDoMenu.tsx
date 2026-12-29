'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

type Props = { href: string; className: string; rotuloAcessivel?: string; children: React.ReactNode };

/** Link do menu lateral; marca a página atual no navegador (o layout não é redesenhado ao navegar). */
export function LinkDoMenu({ href, className, rotuloAcessivel, children }: Props) {
  const caminho = usePathname();
  return (
    <Link href={href} className={className} aria-current={caminho === href ? 'page' : undefined} aria-label={rotuloAcessivel}>
      {children}
    </Link>
  );
}

const PUBLICAS = ['/entrar'];

/** Para onde mandar a requisição; `null` = segue para a página pedida. */
export function destinoDaRota({ logado, caminho }: { logado: boolean; caminho: string }): string | null {
  const publica = PUBLICAS.some((p) => caminho === p || caminho.startsWith(`${p}/`));
  if (!logado) return publica ? null : '/entrar';
  return publica ? '/' : null;
}

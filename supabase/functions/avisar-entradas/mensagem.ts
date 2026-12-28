// O e-mail de aparelho novo. Sem dependências, para testar sozinho.
export type Entrada = {
  sessao_id: string;
  email: string;
  nome_do_guardiao: string;
  aparelho: string | null;
  navegador: string | null;
  entrou_em: string;
};

/** "Chrome no Windows", a partir do que o navegador diz de si. Nulo se não der para saber. */
export function descreverNavegador(ua: string | null): string | null {
  if (!ua) return null;
  const achar = (lista: [RegExp, string][]) => lista.find(([padrao]) => padrao.test(ua))?.[1];
  const navegador = achar([
    [/Edg(e|A|iOS)?\//, 'Edge'],
    [/OPR\//, 'Opera'],
    [/SamsungBrowser\//, 'Samsung Internet'],
    [/Firefox\/|FxiOS\//, 'Firefox'],
    [/Chrome\/|CriOS\//, 'Chrome'],
    [/Safari\//, 'Safari'],
    [/Dart\//, 'App Ludomus'],
  ]);
  const sistema = achar([
    [/Android/, 'Android'],
    [/iPhone|iPad/, 'iOS'],
    [/Windows/, 'Windows'],
    [/Mac OS X|Macintosh/, 'Mac'],
    [/Linux/, 'Linux'],
  ]);
  if (navegador && sistema) return `${navegador} no ${sistema}`;
  return navegador ?? sistema ?? null;
}

const escapar = (t: string) =>
  t.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

export function montarMensagem(e: Entrada): { assunto: string; texto: string; html: string } {
  const quando = new Intl.DateTimeFormat('pt-BR', {
    timeZone: 'America/Sao_Paulo',
    day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit',
  }).format(new Date(e.entrou_em)).replace(', ', ' às ');
  const onde = [e.aparelho, descreverNavegador(e.navegador)].filter(Boolean).join(' · ') || 'Aparelho não identificado';
  const linhas = [
    `Olá, ${e.nome_do_guardiao}!`,
    'Sua conta de Guardião entrou em um aparelho que a gente ainda não conhecia.',
    `Aparelho: ${onde}`,
    `Quando: ${quando} (horário de Brasília)`,
    'Foi você? Então está tudo certo, não precisa fazer nada.',
    'Não foi você? Na tela de entrar, toque em “Esqueci minha senha” e crie uma senha nova. Isso encerra as outras sessões na hora.',
    'Equipe Ludomus',
  ];
  return {
    assunto: 'Sua conta entrou em um aparelho novo',
    texto: linhas.join('\n\n'),
    html: `<div lang="pt-BR" style="font-family:Arial,sans-serif;font-size:16px;line-height:1.5;color:#22202e">${
      linhas.map((l) => `<p>${escapar(l)}</p>`).join('')
    }</div>`,
  };
}

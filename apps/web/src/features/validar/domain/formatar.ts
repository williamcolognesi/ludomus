const FUSO = 'America/Sao_Paulo';
const DIAS = ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'];
const MESES = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

const partesSP = new Intl.DateTimeFormat('en-US', {
  timeZone: FUSO,
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  hourCycle: 'h23',
});

/** Data civil e hora no fuso de São Paulo. */
function emSP(d: Date) {
  const p = Object.fromEntries(partesSP.formatToParts(d).map((x) => [x.type, x.value]));
  return { ano: +p.year, mes: +p.month, dia: +p.day, hora: p.hour, minuto: p.minute };
}

/** Número do dia civil (dias desde 1970) para comparar datas sem olhar horas. */
const diaCivil = (x: { ano: number; mes: number; dia: number }) => Date.UTC(x.ano, x.mes - 1, x.dia) / 86_400_000;

export function quandoEnviou(quando: Date, agora: Date): string {
  const q = emSP(quando);
  const hora = `${q.hora}:${q.minuto}`;
  const dias = diaCivil(emSP(agora)) - diaCivil(q);
  if (dias <= 0) return `hoje, ${hora}`;
  if (dias === 1) return `ontem, ${hora}`;
  const semana = DIAS[new Date(diaCivil(q) * 86_400_000).getUTCDay()];
  if (dias < 7) return `${semana}, ${hora}`;
  if (dias < 14) return `${semana} passada, ${hora}`;
  return `${q.dia} ${MESES[q.mes - 1]}, ${hora}`;
}

/** Instante (UTC) da meia-noite de hoje em São Paulo. */
export function inicioDoDiaSP(agora: Date): Date {
  const a = emSP(agora);
  const meiaNoiteComoUTC = Date.UTC(a.ano, a.mes - 1, a.dia);
  const p = emSP(new Date(meiaNoiteComoUTC));
  const desvio = Date.UTC(p.ano, p.mes - 1, p.dia, +p.hora, +p.minuto) - meiaNoiteComoUTC;
  return new Date(meiaNoiteComoUTC - desvio);
}

export function rotuloPontos(xp: number, moedas: number, autonomia: boolean): string {
  return autonomia ? `+${xp} XP` : `+${xp} XP · +${moedas} moedas`;
}

export function notaDeAjuda(etapa: number | null, motivo: string | null): string {
  const onde = etapa === null ? '' : ` na etapa ${etapa}`;
  const porque = etapa !== null && motivo ? ` (“${motivo}”)` : '';
  return `Pediu ajuda${onde}${porque} e depois terminou. Não muda nada nos pontos.`;
}

export function resumoDoLote(jogadores: string[]): string {
  const contagem = new Map<string, number>();
  for (const j of jogadores) contagem.set(j, (contagem.get(j) ?? 0) + 1);
  return [...contagem].map(([j, n]) => `${j} ${n}`).join(', ');
}

export type Confirmacao = 'guardiao' | 'foto' | 'audio' | 'frase';

const PROVAS: Record<Confirmacao, string> = { guardiao: 'Confirmação', foto: 'Foto', audio: 'Áudio', frase: 'Frase' };

export const rotuloProva = (c: Confirmacao) => PROVAS[c];

export function horaSP(d: Date): string {
  const p = emSP(d);
  return `${p.hora}:${p.minuto}`;
}

export const rotuloMoedas = (n: number) => (n === 1 ? '1 moeda' : `${n} moedas`);

export interface DiaSugestao {
  rotulo: 'Hoje' | 'Amanhã' | 'Sábado';
  /** AAAA-MM-DD */
  data: string;
  texto: 'hoje' | 'amanhã' | 'no sábado';
}

const isoDoDia = (dia: number) => new Date(dia * 86_400_000).toISOString().slice(0, 10);

/** Hoje, amanhã e o próximo sábado (só quando ele cai depois de amanhã), no dia de São Paulo. */
export function diasDaSugestao(agora: Date): DiaSugestao[] {
  const hoje = diaCivil(emSP(agora));
  const semana = new Date(hoje * 86_400_000).getUTCDay();
  const ateSabado = (6 - semana + 7) % 7 || 7;
  const dias: DiaSugestao[] = [
    { rotulo: 'Hoje', data: isoDoDia(hoje), texto: 'hoje' },
    { rotulo: 'Amanhã', data: isoDoDia(hoje + 1), texto: 'amanhã' },
  ];
  if (ateSabado > 1) dias.push({ rotulo: 'Sábado', data: isoDoDia(hoje + ateSabado), texto: 'no sábado' });
  return dias;
}

/** O dia que já vem marcado, pelo que o jogador pediu. */
export function diaPadrao(quando: 'hoje' | 'amanha' | 'semana', dias: DiaSugestao[]): string {
  const rotulo = quando === 'hoje' ? 'Hoje' : quando === 'amanha' ? 'Amanhã' : 'Sábado';
  return (dias.find((d) => d.rotulo === rotulo) ?? dias[1]).data;
}

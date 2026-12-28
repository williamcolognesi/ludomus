// US-B11 · Envia o e-mail de "aparelho novo" para o Guardião.
//
// Quem chama é o banco (pedir_aviso_de_entradas), a cada minuto, só quando há aviso na fila.
// Entrada: cabeçalho x-ludomus-rotina, com a chave que só o banco conhece. Saída: { "enviados": n, "falhas": n }
// Segredos: SMTP_HOST, SMTP_PORTA, SMTP_USUARIO e SMTP_SENHA.
import nodemailer from 'npm:nodemailer@6.9.16';
import { clienteAdmin, erro, json, soPost } from '../_shared/comum.ts';
import { type Entrada, montarMensagem } from './mensagem.ts';

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const admin = clienteAdmin();
  const chave = req.headers.get('x-ludomus-rotina') ?? '';
  const { data: confere, error: erroDaChave } = await admin.rpc('conferir_chave_rotina', { p_chave: chave });
  if (erroDaChave) {
    console.error(erroDaChave);
    return erro('erro_interno', 'Não foi possível conferir a chave.', 500);
  }
  if (confere !== true) return erro('nao_autorizado', 'Só a rotina do banco pode chamar.', 401);

  const host = Deno.env.get('SMTP_HOST');
  const usuario = Deno.env.get('SMTP_USUARIO');
  const senha = Deno.env.get('SMTP_SENHA');
  const porta = Number(Deno.env.get('SMTP_PORTA') ?? '465');
  // Antes de pegar a fila: sem configuração, nada é marcado como tentado.
  if (!host || !usuario) return erro('sem_smtp', 'Faltam os segredos do SMTP.', 500);

  const { data, error } = await admin.rpc('pegar_entradas_para_avisar');
  if (error) {
    console.error(error);
    return erro('erro_interno', 'Não foi possível ler a fila.', 500);
  }

  const correio = nodemailer.createTransport({
    host,
    port: porta,
    secure: porta === 465,
    auth: senha ? { user: usuario, pass: senha } : undefined,
    connectionTimeout: 10_000,
    socketTimeout: 10_000,
  });
  let enviados = 0;
  let falhas = 0;
  for (const entrada of data as Entrada[]) {
    try {
      const m = montarMensagem(entrada);
      await correio.sendMail({
        from: { name: 'Ludomus', address: usuario },
        to: entrada.email,
        subject: m.assunto,
        text: m.texto,
        html: m.html,
      });
      enviados++;
    } catch (e) {
      // Sem o e-mail da pessoa no registro. A rotina tenta de novo em 5 minutos.
      const { code, responseCode } = e as { code?: string; responseCode?: number };
      console.error('aviso não enviado', entrada.sessao_id, code, responseCode);
      falhas++;
      continue;
    }
    const { error: erroAoMarcar } = await admin.rpc('marcar_entrada_avisada', { p_sessao_id: entrada.sessao_id });
    if (erroAoMarcar) console.error('aviso enviado, mas não marcado', entrada.sessao_id, erroAoMarcar.message);
  }
  correio.close();
  return json({ enviados, falhas });
});

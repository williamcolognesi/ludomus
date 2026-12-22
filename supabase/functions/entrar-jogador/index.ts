// US-B07 · Jogador entra com figuras (até 10) ou PIN de 4 números (11+), sem e-mail.
//
// Entrada: { "token": "<token do aparelho>", "jogador_id": "<uuid>", "segredo": "gato,sol,bola" | "1234" }
// Saída ok: { "access_token", "refresh_token", "expires_at", "jogador_id" }
//   O app passa a sessão para o supabase_flutter (auth.setSession(refresh_token)) e, dali em
//   diante, o RLS reconhece o jogador por auth.uid().
// Saídas de erro: segredo_errado (401, com tentativas_restantes), bloqueado (429, com
//   bloqueado_ate), sem_segredo (409), aparelho_invalido (401), jogador_nao_encontrado (400).
//
// Conta do jogador: na primeira entrada, criamos uma conta interna no Auth
// (app_metadata.tipo = "jogador", e-mail técnico que ninguém usa) e ligamos ao jogador.
// A sessão sai de um link mágico gerado e trocado aqui mesmo; nenhum e-mail é enviado.
import { clienteAdmin, erro, erroDoBanco, json, lerCorpo, soPost, texto } from '../_shared/comum.ts';

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const emailTecnico = (jogadorId: string) => `jogador-${jogadorId}@jogadores.ludomus.app`;

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const corpo = await lerCorpo(req);
  const token = texto(corpo.token);
  const jogadorId = texto(corpo.jogador_id);
  const segredo = typeof corpo.segredo === 'string' ? corpo.segredo : '';
  if (!token) return erro('aparelho_invalido', 'Este celular não está conectado a uma guilda.', 401);
  if (!jogadorId || !UUID.test(jogadorId)) return erro('jogador_nao_encontrado', 'Escolha quem vai jogar.');

  const admin = clienteAdmin();

  // 1. Confere o segredo no banco (conta tentativas e bloqueio lá).
  const { data, error } = await admin.rpc('conferir_segredo_jogador', {
    p_token: token,
    p_jogador_id: jogadorId,
    p_segredo: segredo,
  });
  if (error) {
    if (error.message === 'aparelho_invalido') return erro(error.message, error.hint ?? '', 401);
    return erroDoBanco(error);
  }
  const r = data[0] as {
    status: string;
    usuario_id: string | null;
    bloqueado_ate: string | null;
    tentativas_restantes: number | null;
  };

  switch (r.status) {
    case 'ok':
      break;
    case 'bloqueado':
      return erro('bloqueado', 'Muitas tentativas. Espere um minuto e tente de novo.', 429, {
        bloqueado_ate: r.bloqueado_ate,
      });
    case 'sem_segredo':
      return erro('sem_segredo', 'Peça ao Guardião para escolher suas figuras ou seu PIN.', 409);
    default:
      return erro('segredo_errado', 'Não é esse. Tente de novo.', 401, {
        tentativas_restantes: r.tentativas_restantes,
      });
  }

  // 2. Garante a conta interna do jogador no Auth. Se já existe uma ligada, o e-mail é o dela
  //    (pode não ser o técnico, como nos logins do seed): com outro e-mail, o generateLink
  //    criaria uma conta nova, sem jogador.
  let email = emailTecnico(jogadorId);
  if (r.usuario_id) {
    const conta = await admin.auth.admin.getUserById(r.usuario_id);
    if (conta.error || !conta.data.user?.email) {
      console.error(conta.error ?? 'conta do jogador sem e-mail');
      return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
    }
    email = conta.data.user.email;
  } else {
    const criada = await admin.auth.admin.createUser({
      email,
      email_confirm: true,
      app_metadata: { tipo: 'jogador', jogador_id: jogadorId },
    });
    // Se a conta já existe (uma tentativa anterior criou e não chegou a ligar), seguimos.
    if (criada.error && criada.error.status !== 422) {
      console.error(criada.error);
      return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
    }
  }

  // 3. Gera um link mágico (sem enviar e-mail) e troca por uma sessão.
  const link = await admin.auth.admin.generateLink({ type: 'magiclink', email });
  if (link.error || !link.data.properties?.hashed_token) {
    console.error(link.error);
    return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
  }

  if (!r.usuario_id) {
    const { error: e } = await admin.rpc('vincular_conta_jogador', {
      p_jogador_id: jogadorId,
      p_usuario_id: link.data.user.id,
    });
    if (e) return erroDoBanco(e);
  }

  const sessao = await clienteAdmin().auth.verifyOtp({
    token_hash: link.data.properties.hashed_token,
    type: 'email',
  });
  if (sessao.error || !sessao.data.session) {
    console.error(sessao.error);
    return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
  }

  const s = sessao.data.session;
  return json({
    access_token: s.access_token,
    refresh_token: s.refresh_token,
    expires_at: s.expires_at,
    jogador_id: jogadorId,
  });
});

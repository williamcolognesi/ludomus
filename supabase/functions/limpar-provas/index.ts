// US-B06 · Apaga do Storage as fotos e os áudios que não valem mais.
//
// Quem chama é o banco (pedir_limpeza_das_provas): ao aprovar, ao devolver, ao excluir e todo dia às 7h.
// Entrada: cabeçalho x-ludomus-rotina, com a chave que só o banco conhece. Saída: { "apagadas": n }
// O banco diz o que apagar; aqui só se usa a API do Storage, para o arquivo sair de verdade.
import { clienteAdmin, erro, json, soPost } from '../_shared/comum.ts';

const POR_VEZ = 100;
const VEZES = 20;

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

  let apagadas = 0;
  for (let i = 0; i < VEZES; i++) {
    const { data, error } = await admin.rpc('provas_para_apagar', { p_limite: POR_VEZ });
    if (error) {
      console.error(error);
      return erro('erro_interno', 'Não foi possível listar as provas.', 500, { apagadas });
    }
    const nomes = data as string[];
    if (nomes.length === 0) break;
    const { data: saiu, error: erroAoApagar } = await admin.storage.from('provas').remove(nomes);
    if (erroAoApagar) {
      console.error(erroAoApagar);
      return erro('erro_interno', 'Não foi possível apagar as provas.', 500, { apagadas });
    }
    apagadas += saiu.length;
    // Sem avanço: a próxima rotina tenta de novo.
    if (saiu.length === 0) break;
  }
  return json({ apagadas });
});

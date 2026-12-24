-- US-B01 · Funções de gatilho não são para chamar pela API.
-- O gatilho continua funcionando: quem dispara não precisa de permissão de execução.
revoke execute on function
  public.criar_perfil_guardiao(),
  public.impedir_guilda_sem_guardiao(),
  public.normalizar_email_convite(),
  public.preparar_jogador()
from public, anon, authenticated;

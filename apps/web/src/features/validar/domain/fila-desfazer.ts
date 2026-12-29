type Timer = { set: (fn: () => void, ms: number) => unknown; clear: (id: unknown) => void };

const timerPadrao: Timer = {
  set: (fn, ms) => setTimeout(fn, ms),
  clear: (id) => clearTimeout(id as ReturnType<typeof setTimeout>),
};

/**
 * Segura uma ação por alguns segundos antes de enviá-la ao banco (o "Desfazer" do aviso).
 * Só há uma pendente por vez: agendar outra envia a anterior na hora.
 */
export class FilaDesfazer<T> {
  private atual: { acao: T; id: unknown } | null = null;

  constructor(
    private readonly enviar: (acao: T) => void | Promise<void>,
    private readonly ms = 5000,
    private readonly timer: Timer = timerPadrao,
  ) {}

  get pendente(): T | null {
    return this.atual?.acao ?? null;
  }

  agendar(acao: T): void {
    this.enviarAgora();
    const id = this.timer.set(() => this.enviarAgora(), this.ms);
    this.atual = { acao, id };
  }

  desfazer(): T | null {
    if (!this.atual) return null;
    const { acao, id } = this.atual;
    this.timer.clear(id);
    this.atual = null;
    return acao;
  }

  enviarAgora(): void {
    const acao = this.desfazer();
    // Quem envia trata os próprios erros; aqui só evitamos uma rejeição solta.
    if (acao === null) return;
    try {
      void Promise.resolve(this.enviar(acao)).catch(() => {});
    } catch {
      // idem para erro síncrono
    }
  }
}

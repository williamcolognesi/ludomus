'use client';

import { TelaDeErro } from '@/core/ui/TelaDeErro';

export default function Erro({ reset }: { error: Error & { digest?: string }; reset: () => void }) {
  return <TelaDeErro tentarDeNovo={reset} />;
}

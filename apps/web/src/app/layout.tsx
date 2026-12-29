import type { Metadata } from 'next';
import '@fontsource-variable/nunito/wght.css';
import './globals.css';

export const metadata: Metadata = {
  title: 'Ludomus · Painel do Guardião',
  description: 'Painel do Guardião do Ludomus: jogue junto, cresça do seu jeito.',
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="pt-BR">
      <body>{children}</body>
    </html>
  );
}

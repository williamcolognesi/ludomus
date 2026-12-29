import path from 'node:path';
import type { NextConfig } from 'next';

const nextConfig: NextConfig = {
  // O monorepo tem package-lock na raiz (CLI do Supabase); o projeto web é apps/web.
  outputFileTracingRoot: path.join(__dirname, '../..'),
};

export default nextConfig;

-- US-A02 · Relação do Guardião com os jogadores, uma palavra para cada: Mãe, Pai, Avó, Avô, Tia, Tio, Professora,
-- Professor e Outro. Assim o jogador lê "Mãe Ana" ou "Avô José".
--
-- 'avo' não dizia se era avó ou avô: passa a ser 'avo_fem' (Avó) e entra 'avo_masc' (Avô).
-- Sozinha nesta migration: um valor novo de enum só pode ser usado depois do commit.
alter type public.papel_guardiao rename value 'avo' to 'avo_fem';
alter type public.papel_guardiao add value 'avo_masc' after 'avo_fem';
alter type public.papel_guardiao add value 'tia' before 'tio';
alter type public.papel_guardiao add value 'professora' before 'professor';

# Ludomus · app do jogador (Flutter, Android)

## Primeira vez

```bash
cd apps/mobile
flutter pub get
flutter run
```

Sem `--dart-define`, o app roda só com os dados de exemplo da Guilda Souza. Em "Sou o Guardião", qualquer
código de 6 letras e números conecta o celular. A Lia entra com **Estrela, Sol, Bola** e o Theo com **1234**
(os mesmos do `supabase/seed.sql`).

Com o Supabase local, no emulador do Android (`10.0.2.2` é o seu computador), deixe `npx supabase start` e
`npx supabase functions serve` rodando:

```bash
flutter run --dart-define=SUPABASE_URL=http://10.0.2.2:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=<PUBLISHABLE_KEY do npx supabase status -o env>
```

O código para conectar vem do painel; enquanto ele não existe, crie um no Studio local
(http://127.0.0.1:54323 › SQL Editor):

```sql
insert into public.codigos_conexao (guilda_id, codigo) values ('b0000000-0000-4000-8000-000000000001', 'TESTE2');
```

Com o projeto na nuvem:

```bash
flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<chave publishable>
```

Nunca coloque a chave secreta (service_role) no app.

## Estrutura (Clean Architecture por funcionalidade)

```
lib/
  main.dart, app.dart
  core/                     compartilhado entre as funcionalidades
    config/                 variáveis do --dart-define
    router/                 rotas (go_router)
    sessao/                 celular ligado à guilda, passe do jogador e faixa (até 10 / 11+)
    supabase/               cliente do Supabase
    tempo/                  fuso de Brasília e datas
    ui/tokens/              tokens gerados do design (não editar à mão)
    ui/theme/               tema kid e teen + LmCores (context.cores)
    ui/components/          biblioteca de componentes (importe componentes.dart)
  features/<funcionalidade>/
    domain/                 entidades, repositório (interface) e casos de uso: Dart puro
    data/                   implementações do repositório (fake agora, Supabase depois)
    presentation/           providers (Riverpod), páginas e widgets
```

Regras:
- `presentation → domain ← data`. O domínio não importa Flutter nem Supabase.
- Uma funcionalidade não importa outra; o que é comum vai para `core`.
- Nas telas, cores sempre por `context.cores` e medidas por `LmTokens`, nunca valores soltos.
- O app nunca calcula pontos: estrela, moedas, XP e chefe vêm do servidor.

## Tokens de design

Os tokens vêm de `packages/design-tokens/ludomus-design-tokens.json`. Quando o JSON mudar:

```bash
dart run tool/gerar_tokens.dart
```

## Fonte Nunito

O tema usa a Nunito. Baixe os arquivos em fonts.google.com (Nunito: Regular, SemiBold, Bold,
ExtraBold e Black), coloque em `assets/fonts/` e acrescente no `pubspec.yaml`:

```yaml
flutter:
  fonts:
    - family: Nunito
      fonts:
        - asset: assets/fonts/Nunito-Regular.ttf
        - asset: assets/fonts/Nunito-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Nunito-Bold.ttf
          weight: 700
        - asset: assets/fonts/Nunito-ExtraBold.ttf
          weight: 800
        - asset: assets/fonts/Nunito-Black.ttf
          weight: 900
```

Sem os arquivos, o app usa a fonte padrão do Android.

## Testes

```bash
flutter analyze
flutter test
```

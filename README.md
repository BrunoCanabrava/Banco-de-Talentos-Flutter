# Banco de Talentos — app Flutter

Versão mobile/web do projeto **Banco de Talentos**, construída com Flutter e conectada ao **mesmo projeto Supabase** do site original (`primeiro/bt`).

## Escopo desta primeira versão (MVP)

- Busca de **profissionais** e **vagas** aprovados
- Filtros por categoria e bairro, com paginação ("Ver mais")
- Login por e-mail + senha e cadastro por link mágico
- **Moderação**: fila de prestadores e vagas pendentes, com aprovar/reprovar (motivo obrigatório) — botão disponível só para quem tem `papel = 'admin'` no `profiles`
- Tema claro/escuro
- Interface Material 3 com a paleta azul do projeto original

O perfil do prestador e a publicação de vagas ainda estão apenas na versão web.

## Como rodar

Requer Flutter 3.50+ (Dart 3.14+).

```bash
flutter pub get
flutter run -d chrome       # versão web
```

Para testar no navegador sem o `flutter run`, gere o build e sirva a pasta:

```bash
flutter build web --release
python -m http.server 8080 --directory build\web
```

Abra `http://localhost:8080`.

## Configuração

As credenciais do Supabase (URL e chave **publishable**) ficam em `lib/config.dart`. A chave é pública por design: as regras de acesso estão no RLS do Supabase.

Para o link mágico, adicione `http://localhost:8080` em **Supabase → Authentication → URL Configuration → Redirect URLs**.

## Estrutura

```
lib/
  config.dart              URL, chave, tamanho da página
  main.dart                inicialização do Supabase e do tema
  theme.dart               temas claro/escuro
  models/listing.dart      modelos Categoria e Listing
  models/moderation.dart   modelo da fila de moderação
  services/repository.dart consultas e ações de moderação
  screens/                 login, sessão, busca e moderação
  widgets/listing_card.dart cartão de resultado com link do WhatsApp
```

## Testes

```bash
flutter analyze
flutter test
```

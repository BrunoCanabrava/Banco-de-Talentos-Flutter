# Banco de Talentos — app Flutter

Versão mobile/web do projeto **Banco de Talentos**, construída com Flutter e conectada ao **mesmo projeto Supabase** do site original (`primeiro/bt`).

## Escopo desta primeira versão (MVP)

- Busca de **profissionais** e **vagas** aprovados
- Filtros por categoria e bairro, com paginação ("Ver mais")
- Login por e-mail + senha e cadastro por link mágico
- **Moderação**: fila de prestadores e vagas pendentes, com aprovar/reprovar (motivo obrigatório) — botão disponível só para quem tem `papel = 'admin'` no `profiles`
- **Meu espaço**: perfil do prestador (com foto) e publicação/gerenciamento de vagas — criar, pausar, encerrar e excluir; administradores veem as duas áreas em abas
- Exclusão de conta e dados via RPC `excluir_minha_conta`
- Tema claro/escuro
- Interface Material 3 com a paleta azul do projeto original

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

### Testar no celular (mesma rede Wi-Fi)

O build é só web, então o celular abre o app no navegador — não precisa de APK.

1. Rode `flutter build web --release` e depois `.\serve-web.ps1`.
2. Descubra o IP do computador com `ipconfig` (no exemplo abaixo: `192.168.15.13`).
3. No celular, na **mesma rede**, abra no Chrome:
   - `http://192.168.15.13:8080` — perfil comum
   - `http://192.168.15.13:8081` — admin (botão **Moderação**)
4. Opcional: no menu do Chrome, **Adicionar à tela inicial**, para abrir como app.

O computador precisa ficar ligado com os servidores rodando. Se o IP mudar, use o novo valor mostrado pelo `ipconfig`. Para login por link mágico, os endereços acima precisam estar em **Supabase → Authentication → URL Configuration → Redirect URLs** (já adicionados neste projeto).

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
  models/meu_espaco.dart   perfil e registros do próprio usuário
  services/repository.dart consultas, moderação e Meu espaço
  screens/                 login, sessão, busca, moderação e Meu espaço
  widgets/listing_card.dart cartão de resultado com link do WhatsApp
```

## Testes

```bash
flutter analyze
flutter test
```

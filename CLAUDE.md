# Batalha Naval Max — instruções para agentes

## Projeto
- Jogo Android em Flutter: `app/`. Regras em `app/lib/jogo/` (Dart puro, sem Flutter: tabuleiro, inteligência do
  inimigo, fases, partida), serviços (progresso, AdMob) em `app/lib/servicos/`, telas em `app/lib/telas/`, peças
  visuais em `app/lib/widgets/`. Leia `docs/JOGO.md` e `docs/MONETIZACAO.md`.
- Pacote `com.agsterr.batalhanaval`. Toda a arte é desenhada em código (sem imagens para manter).
- Textos, commits, issues e PRs em português. Simples antes de genérico: sem gerenciador de estado, sem injeção de
  dependência, sem camadas extras. Serviços vão pelo construtor (`Servicos`).
- Nunca grave chaves, senhas ou IDs reais do AdMob no repositório: ficam nos segredos do GitHub (`docs/PUBLICAR.md`).

## Antes de enviar
- `cd app && dart format -l 120 lib test && flutter analyze && flutter test` (o CI faz o mesmo).
- Mudou regra, fase ou inteligência? Atualize `test/jogo_test.dart` e a tabela em `docs/JOGO.md`.
- **Mudou tela? Regere e OLHE as imagens** antes de dizer que está pronto (regra do dono):
  `flutter test --dart-define=CAPTURAS=true` (veja `docs/TELAS.md`). Confira celular comum, tela pequena com fonte grande
  e tablet. Teste passando não prova que ficou bonito.

## Publicar
- Sessão na nuvem só envia para o próprio branch (`ccr-*` ou `claude/**`): dê push só nele. Antes, `git pull origin main`.
- `.github/workflows/android.yml` testa, gera AAB/APK, abre o APK num emulador e, com os segredos, **envia para a Play**
  sozinho (faixa `PLAY_TRACK`, situação `PLAY_RELEASE_STATUS`). O versionCode cresce sozinho a cada execução.
- `.github/workflows/cloud-to-main.yml` mescla o branch da sessão na `main` (com conflito, falha e nada é mesclado).

## Pendências viram issue
Tudo que ficar para depois, faltar o usuário fazer (Play Console, AdMob, segredos) ou não der para testar aqui (aparelho
real) vira issue no GitHub. Procure uma aberta antes de criar outra. O repositório é público: nada de senha ou chave em issue.

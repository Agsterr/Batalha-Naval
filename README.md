# Batalha Naval Max

Jogo de batalha naval para Android, em Flutter: 40 fases em 4 mares, inimigo com 4 níveis de inteligência, poderes
(Radar e Bomba), tutorial passo a passo com a Capitã Marina e anúncios (banner, intersticial de 3 em 3 fases e premiados).

| Início | Batalha | Vitória | Tutorial |
|---|---|---|---|
| ![](docs/telas/01-inicio.png) | ![](docs/telas/04-batalha.png) | ![](docs/telas/06-vitoria.png) | ![](docs/telas/10-tutorial-2-frota.png) |

- Regras, fases e inteligência do inimigo: [docs/JOGO.md](docs/JOGO.md)
- Anúncios e moedas: [docs/MONETIZACAO.md](docs/MONETIZACAO.md)
- Publicar na Play Store (pipeline automática): [docs/PUBLICAR.md](docs/PUBLICAR.md)
- Telas e artes: [docs/TELAS.md](docs/TELAS.md)

## Rodar
```bash
cd app
flutter pub get
flutter test          # regras, inteligência, telas e fluxo dos anúncios
flutter run           # num celular Android ligado no computador
```

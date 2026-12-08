# Telas e artes

Toda a arte (navios, mascote, ícone, radar) é desenhada em código, com a fonte **Fredoka** (licença OFL,
`app/assets/fontes/OFL.txt`). Não há imagens para manter.

## Regerar as capturas (`docs/telas/`) e as artes (`docs/artes/`, `docs/play-store/`)
```bash
cd app
flutter test --dart-define=CAPTURAS=true
```
Os testes de tela rodam sempre (e falham se algo estourar o layout); só salvam PNG com `CAPTURAS=true`.
Tamanhos testados: celular comum (360×780), **celular pequeno com fonte 1,3×** (320×600) e tablet (800×1280).
O banner aparece como uma faixa cinza "Anúncio (banner)" nas capturas, para mostrar o espaço que ele ocupa.

| Arquivo | O que mostra |
|---|---|
| `01-inicio` | Tela inicial |
| `02-mapa`, `02b-mapa-inicio` | Mapa de fases (meio da campanha e começo) |
| `03-posicionar` | Arrumar a frota |
| `04-batalha`, `05-bomba-mira` | Batalha no meio, mirando a bomba |
| `06-vitoria`, `07-derrota` | Resultado |
| `08-arsenal` | Loja de poderes |
| `09-como-jogar-1..5` | Como jogar |
| `10-tutorial-*`, `11-dica-radar`, `12-sem-radar` | Tutorial passo a passo e dicas |
| `20..26-pequena-*` | Celular pequeno com fonte grande |
| `30-tablet-batalha`, `31-tablet-inicio` | Tablet |

## Ícones do Android
`test/artes_test.dart` gera `docs/artes/icone-512.png` e `icone-adaptativo-frente.png`. Para atualizar os mipmaps:
```bash
cd app/android/app/src/main/res && python3 - <<'PY'
from PIL import Image
base = Image.open('../../../../../../docs/artes/icone-512.png').convert('RGBA')
frente = Image.open('../../../../../../docs/artes/icone-adaptativo-frente.png').convert('RGBA')
for d, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    base.resize((px, px), Image.LANCZOS).save(f'mipmap-{d}/ic_launcher.png')
    frente.resize((px * 9 // 4, px * 9 // 4), Image.LANCZOS).save(f'mipmap-{d}/ic_launcher_foreground.png')
PY
```

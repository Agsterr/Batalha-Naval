# Como o jogo funciona

## Regras (`app/lib/jogo/partida.dart`, `tabuleiro.dart`)
- Cada lado tem uma grade quadrada com a frota escondida. Navios **não encostam** um no outro, nem na diagonal.
- O jogador atira tocando no mar inimigo. **Acertou (ou afundou), atira de novo**; errou, passa a vez.
- Quando um navio afunda, a água em volta dele fica marcada (não precisa gastar tiro ali). Vale para os dois lados.
- Vence quem afundar a frota toda primeiro. Em fase de **munição contada**, acabar os tiros é derrota.
- **Estrelas** pela pontaria (acertos ÷ tiros): 3 com 45% ou mais, 2 com 30%, 1 só por vencer.
  (Atirando ao acaso dá uns 20%; o inimigo Almirante faz uns 50%.)
- **Moedas** da vitória: `(10 + 2 × fase)` (dobro no chefe) + 5 por estrela. O anúncio premiado dobra.
- **Segunda chance** (anúncio premiado, uma vez por partida): conserta o seu maior navio; na munição contada, +10 tiros.

## Poderes
| Poder | Libera na fase | O que faz | Preço no Arsenal |
|---|---|---|---|
| Radar | 3 | Mostra quais casas de um quadrado 3×3 têm navio. Não gasta a vez nem munição | 40 moedas ou 1 anúncio |
| Bomba | 6 | Atira em cruz (5 casas). Conta como uma jogada: se acertar algo, continua a sua vez | 60 moedas ou 1 anúncio |

Para usar: toca no poder, toca no mar (aparece a mira) e toca de novo no mesmo lugar para confirmar.

## O inimigo (`app/lib/jogo/robo.dart`)
Ele só sabe o que um jogador saberia (água, acertos, navios afundados), nunca onde os navios estão.

| Nível | Como joga | Tiros médios para afundar 5 navios numa grade 10×10 |
|---|---|---|
| Recruta | Quase sempre ao acaso; às vezes cerca um acerto | ~57 |
| Marujo | Ao acaso até acertar; então cerca e segue a linha até afundar | ~47 |
| Capitão | Como o marujo, mas caça em "xadrez" (casas onde o menor navio restante cabe) | ~45 |
| Almirante | Mapa de probabilidade: conta, casa por casa, quantas posições dos navios restantes passam ali | ~38 |

O teste `cada nível é mais esperto que o anterior` garante essa ordem.

## Fases (`app/lib/jogo/fases.dart`)
40 fases em 4 mares de 10. A fase 1 é o tutorial. A 10ª de cada mar é o **chefe** (um navio a mais que você).
As fases com mira vermelha no mapa têm munição contada; o teste `munição contada dá para vencer` confere que o
Almirante vence cada uma delas na maioria das vezes.

| Mar | Fases | Grade | Inimigo | Munição contada |
|---|---|---|---|---|
| Baía Azul | 1–10 | 6×6 a 8×8 | Recruta → Marujo (chefe: Capitão) | 5, 9 |
| Recife de Coral | 11–20 | 8×8 e 9×9 | Marujo e Capitão | 14, 17, 19 |
| Mar da Tempestade | 21–30 | 10×10 | Capitão e Almirante | 23, 26, 29 |
| Oceano Ártico | 31–40 | 10×10 | Almirante | 33, 35, 37, 39 |

Frotas, do menor para o maior: Lancha (2), Submarino (3), Fragata (3), Encouraçado (4), Porta-aviões (5).

## Tutorial (passo a passo)
A Capitã Marina explica tudo na primeira vez, escurecendo a tela e iluminando o ponto explicado (`widgets/dica.dart`).
Cada dica aparece uma vez só (guardada no aparelho); "Como jogar → Rever tutorial" mostra de novo.
- Fase 1, antes da batalha: boas-vindas, a sua frota (mover e girar), botões Girar/Embaralhar, Batalhar.
- Na batalha: onde atirar, placar dos navios inimigos, primeira água, primeiro acerto, primeiro navio afundado, a sua frota.
- Fase 3: Radar. Fase 5: munição contada. Fase 6: Bomba. Fase 10: chefe.

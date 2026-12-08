# Monetização (anúncios)

Regra de ouro: **o anúncio nunca interrompe uma batalha**, e o anúncio com prêmio é sempre escolha do jogador.
Código em `app/lib/servicos/anuncios.dart` (mesmo modelo do Encaixa e do Cartas Max).

| Formato | Onde | Regra |
|---|---|---|
| **Pequeno**: banner adaptativo | Rodapé do Início, do Mapa de fases e do Arsenal | Nunca na batalha nem no posicionamento |
| **Grande**: intersticial | Ao sair do resultado de uma fase (Próxima fase / Tentar de novo / Mapa) | Nunca nas 3 primeiras fases; depois, **de 3 em 3 fases** e com pelo menos 90 s entre um e outro (`PoliticaIntersticial`, testada) |
| **Grande com prêmio**: premiado | Dobrar moedas da vitória; Segunda chance na derrota; Radar/Bomba grátis quando acabam; Moedas grátis (+25) e poderes grátis no Arsenal | Só quando o jogador toca no botão com o selo "Anúncio". Se o anúncio não carregar, não dá prêmio e avisa |

O consentimento (GDPR/UMP) é pedido pelo SDK do Google só onde a lei exige.
IDs reais entram por segredo no CI (`ADMOB_APP_ID`, `ADMOB_BANNER`, `ADMOB_INTERSTICIAL`, `ADMOB_PREMIADO`); sem eles o
app usa os **IDs de teste do Google** (nunca clique nos seus anúncios reais).

## Economia
- Começa com 60 moedas, 2 Radares e 1 Bomba.
- Ganha: vitória (prêmio da fase + 5 por estrela), baú do dia no Arsenal (+30 moedas e 1 Radar, grátis uma vez por dia),
  anúncio premiado (+25 moedas, ou 1 poder, ou moedas da vitória em dobro).
- Gasta: Radar 40, Bomba 60.

## Próximos passos (issues)
- Compra "Remover anúncios" pelo Google Play Billing (como no Encaixa).
- Firebase Analytics para medir retenção e quantos assistem ao premiado.

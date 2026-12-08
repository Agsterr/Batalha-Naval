import 'dart:math';

import 'package:batalha_naval/jogo/fases.dart';
import 'package:batalha_naval/jogo/partida.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/servicos/anuncios.dart';
import 'package:batalha_naval/telas/batalha_tela.dart';
import 'package:batalha_naval/telas/loja_tela.dart';
import 'package:batalha_naval/telas/posicionar_tela.dart';
import 'package:flutter_test/flutter_test.dart';

import 'suporte/capturas.dart';
import 'telas_test.dart' show perder, vencer;

Finder grades() => find.byWidgetPredicate((w) => w.runtimeType.toString() == 'GradeWidget');

void main() {
  setUpAll(carregarFontes);

  group('anúncio grande entre fases (intersticial)', () {
    test('nunca nas 3 primeiras fases, depois de 3 em 3', () {
      final politica = PoliticaIntersticial(intervaloMinimo: Duration.zero);
      final agora = DateTime(2026, 12, 8);
      final mostrou = <int>[];
      for (var rodada = 1; rodada <= 12; rodada++) {
        if (politica.deveMostrar(rodadas: rodada, agora: agora)) {
          politica.mostrou(agora);
          mostrou.add(rodada);
        }
      }
      expect(mostrou, [4, 7, 10]);
    });

    test('espera o intervalo mínimo mesmo depois de 3 fases (quem perde rápido não vê anúncio atrás de anúncio)', () {
      final politica = PoliticaIntersticial(intervaloMinimo: const Duration(seconds: 90));
      var agora = DateTime(2026, 12, 8, 10);
      for (var r = 1; r <= 4; r++) {
        politica.deveMostrar(rodadas: r, agora: agora);
      }
      politica.mostrou(agora);
      agora = agora.add(const Duration(seconds: 30));
      expect(politica.deveMostrar(rodadas: 5, agora: agora), isFalse);
      expect(politica.deveMostrar(rodadas: 6, agora: agora), isFalse);
      expect(politica.deveMostrar(rodadas: 7, agora: agora), isFalse);
      agora = agora.add(const Duration(minutes: 2));
      expect(politica.deveMostrar(rodadas: 8, agora: agora), isTrue);
    });
  });

  group('batalha de verdade', () {
    testWidgets('tocar no mar atira; errou, o inimigo joga e devolve a vez', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste();
      final f = faseNumero(2);
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: PosicionarTela(servicos: s, fase: f),
        ),
      );
      await esperar(tester);
      await tester.tap(find.text('BATALHAR!'));
      await esperar(tester);
      final estado = tester.state<BatalhaTelaState>(find.byType(BatalhaTela));
      final p = estado.partida;
      // Atira até errar uma vez.
      final grade = grades().first;
      final canto = tester.getTopLeft(grade);
      final lado = tester.getSize(grade).width;
      final margem = lado / (f.tamanho + 0.6) * 0.6;
      final casa = (lado - margem) / f.tamanho;
      for (var i = 0; i < f.tamanho * f.tamanho && p.estado == Estado.emAndamento; i++) {
        final alvo = Pos(i % f.tamanho, i ~/ f.tamanho);
        if (!p.inimiga.livre(alvo) || !p.vezDoJogador) continue;
        final agua = p.inimiga.navioEm(alvo) == null;
        await tester.tapAt(canto + Offset(margem + (alvo.x + 0.5) * casa, margem + (alvo.y + 0.5) * casa));
        await esperar(tester, 300);
        expect(p.inimiga.tiros, contains(alvo));
        if (agua) break;
      }
      // O inimigo já jogou (ritmo zero) e a vez voltou, ou a partida acabou.
      expect(p.vezDoJogador || p.estado != Estado.emAndamento, isTrue);
      expect(p.minha.tiros, isNotEmpty);
    });

    testWidgets('vencer salva estrelas e moedas, libera a próxima e passa pelo intersticial ao sair', (tester) async {
      telaDeCelular(tester);
      final anuncios = AnunciosFalsos();
      final s = await servicosDeTeste(anuncios: anuncios);
      final f = faseNumero(1);
      final minha = Tabuleiro.aleatorio(f.tamanho, f.frota, Random(1));
      final p = Partida.nova(f, minha, Random(2));
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: BatalhaTela(servicos: s, fase: f, minha: minha, partida: p),
        ),
      );
      await esperar(tester);
      // Afunda tudo menos a última casa, e a última pelo toque (para passar pelo fluxo da tela).
      final ultima = p.inimiga.navios.last.casas.last;
      for (final n in p.inimiga.navios) {
        for (final c in n.casas) {
          if (c != ultima && p.inimiga.livre(c)) p.atirar(c);
        }
      }
      final grade = grades().first;
      final lado = tester.getSize(grade).width;
      final margem = lado / (f.tamanho + 0.6) * 0.6;
      final casa = (lado - margem) / f.tamanho;
      await tester.tapAt(
        tester.getTopLeft(grade) + Offset(margem + (ultima.x + 0.5) * casa, margem + (ultima.y + 0.5) * casa),
      );
      await esperar(tester, 1500);
      expect(find.text('VITÓRIA!'), findsOneWidget);
      expect(s.progresso.faseLiberada, 2);
      expect(s.progresso.estrelas(1), 3);
      final moedas = s.progresso.moedas;
      expect(moedas, 60 + p.moedas);

      // Dobrar moedas: premiado.
      await tester.tap(find.text('Dobrar moedas'));
      await esperar(tester, 500);
      expect(anuncios.premiados, 1);
      expect(s.progresso.moedas, moedas + p.moedas);

      await tester.tap(find.text('Próxima fase'));
      await esperar(tester);
      expect(anuncios.intersticiais, [1]);
      expect(find.text('Fase 2'), findsOneWidget);
    });

    testWidgets('perdeu: segunda chance com anúncio conserta um navio e a batalha continua', (tester) async {
      telaDeCelular(tester);
      final anuncios = AnunciosFalsos();
      final s = await servicosDeTeste(anuncios: anuncios);
      final f = faseNumero(4);
      final minha = Tabuleiro.aleatorio(f.tamanho, f.frota, Random(1));
      final p = Partida.nova(f, minha, Random(2));
      perder(p);
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: BatalhaTela(servicos: s, fase: f, minha: minha, partida: p),
        ),
      );
      await esperar(tester, 1200);
      await tester.tap(find.text('Segunda chance'));
      await esperar(tester, 500);
      expect(anuncios.premiados, 1);
      expect(p.estado, Estado.emAndamento);
      expect(find.text('Segunda chance'), findsNothing);
      expect(find.textContaining('SUA VEZ'), findsOneWidget);
    });

    testWidgets('anúncio premiado que não carrega não dá prêmio', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(anuncios: AnunciosFalsos(premiadoFunciona: false));
      final f = faseNumero(4);
      final minha = Tabuleiro.aleatorio(f.tamanho, f.frota, Random(1));
      final p = Partida.nova(f, minha, Random(2));
      vencer(p);
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: BatalhaTela(servicos: s, fase: f, minha: minha, partida: p),
        ),
      );
      await esperar(tester, 1200);
      final antes = s.progresso.moedas;
      await tester.tap(find.text('Dobrar moedas'));
      await esperar(tester, 500);
      expect(s.progresso.moedas, antes);
      expect(find.text('Dobrar moedas'), findsOneWidget);
    });

    testWidgets('sem radar: oferece um grátis com anúncio', (tester) async {
      telaDeCelular(tester);
      final anuncios = AnunciosFalsos();
      final s = await servicosDeTeste(anuncios: anuncios, valores: {'radar': 0});
      final f = faseNumero(5);
      final minha = Tabuleiro.aleatorio(f.tamanho, f.frota, Random(1));
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: BatalhaTela(servicos: s, fase: f, minha: minha),
        ),
      );
      await esperar(tester);
      await tester.tap(find.text('Radar'));
      await esperar(tester, 500);
      expect(find.text('Acabou o radar!'), findsOneWidget);
      expect(find.text('Ganhar 1 grátis'), findsOneWidget);
      await capturar(tester, '12-sem-radar');
      await tester.tap(find.text('Ganhar 1 grátis'));
      await esperar(tester, 500);
      expect(anuncios.premiados, 1);
      expect(s.progresso.radares, 1);
      expect(find.textContaining('RADAR'), findsOneWidget);
    });
  });

  group('arsenal', () {
    testWidgets('comprar com moedas, baú uma vez por dia', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: {'moedas': 100, 'radar': 0});
      await tester.pumpWidget(appDeTeste(s, tela: LojaTela(servicos: s)));
      await esperar(tester);
      await tester.tap(find.text('Abrir'));
      await esperar(tester, 300);
      expect(s.progresso.moedas, 100 + moedasDoBau);
      expect(s.progresso.radares, 1);
      expect(find.text('Amanhã'), findsOneWidget);
      await tester.tap(find.text('$precoRadar'));
      await esperar(tester, 300);
      expect(s.progresso.radares, 2);
      expect(s.progresso.moedas, 100 + moedasDoBau - precoRadar);
    });
  });
}

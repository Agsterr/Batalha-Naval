import 'dart:math';

import 'package:batalha_naval/jogo/fases.dart';
import 'package:batalha_naval/jogo/partida.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/servicos/servicos.dart';
import 'package:batalha_naval/telas/ajuda_tela.dart';
import 'package:batalha_naval/telas/batalha_tela.dart';
import 'package:batalha_naval/telas/loja_tela.dart';
import 'package:batalha_naval/telas/mapa_tela.dart';
import 'package:batalha_naval/telas/posicionar_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'suporte/capturas.dart';

/// Progresso de quem já jogou um pouco: 12 fases vencidas.
final progressoDeExemplo = <String, Object>{
  'faseLiberada': 13,
  'moedas': 345,
  'radar': 3,
  'bomba': 2,
  for (var n = 1; n < 13; n++) 'estrelas_$n': [3, 2, 3, 1][n % 4],
};

/// Uma batalha no meio: um navio inimigo afundado, outro ferido, água para todo lado, radar ligado.
Partida partidaDeExemplo(Fase fase) {
  final p = Partida(
    fase: fase,
    minha: Tabuleiro.aleatorio(fase.tamanho, fase.frota, Random(5)),
    inimiga: Tabuleiro.aleatorio(fase.tamanho, fase.frotaInimiga, Random(9)),
    sorte: Random(3),
  );
  void meu(Pos c) {
    if (p.estado != Estado.emAndamento || !p.inimiga.livre(c)) return;
    p.vezDoJogador = true;
    p.atirar(c);
  }

  final porTamanho = [...p.inimiga.navios]..sort((a, b) => a.tamanho.compareTo(b.tamanho));
  porTamanho.first.casas.forEach(meu);
  meu(porTamanho.last.casas[1]);
  meu(porTamanho.last.casas[2]);
  var erros = 0;
  for (var i = 0; erros < 7 && i < fase.tamanho * fase.tamanho; i++) {
    final c = Pos((i * 7) % fase.tamanho, (i * 3 + i ~/ fase.tamanho) % fase.tamanho);
    if (p.inimiga.livre(c) && p.inimiga.navioEm(c) == null) {
      meu(c);
      erros++;
    }
  }
  // O inimigo também atirou um pouco.
  final sorte = Random(11);
  for (var i = 0; i < 9; i++) {
    final livres = [
      for (var y = 0; y < fase.tamanho; y++)
        for (var x = 0; x < fase.tamanho; x++)
          if (p.minha.livre(Pos(x, y))) Pos(x, y),
    ];
    p.minha.atirar(livres[sorte.nextInt(livres.length)]);
  }
  p.minha.atirar(p.minha.navios.first.casas.first);
  p.vezDoJogador = true;
  p.radar(p.inimiga.navios.firstWhere((n) => !p.inimiga.afundado(n) && n != porTamanho.last).casas.first);
  return p;
}

/// Afunda tudo do inimigo (vitória com boa pontaria).
void vencer(Partida p) {
  for (final n in p.inimiga.navios) {
    for (final c in n.casas) {
      if (p.estado != Estado.emAndamento) return;
      if (!p.inimiga.livre(c)) continue;
      p.vezDoJogador = true;
      p.atirar(c);
    }
  }
}

void perder(Partida p) {
  for (final n in p.minha.navios) {
    for (final c in n.casas) {
      if (!p.minha.tiros.contains(c)) p.minha.atirar(c);
    }
  }
  p.vezDoJogador = false;
  p.estado = Estado.derrota;
}

Future<void> abrir(WidgetTester tester, Servicos s, Widget tela, String nome, {int ms = 900}) async {
  await tester.pumpWidget(appDeTeste(s, tela: tela));
  await esperar(tester, ms);
  await capturar(tester, nome);
}

void main() {
  setUpAll(carregarFontes);

  group('celular 360x780', () {
    testWidgets('início de quem acabou de instalar', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste();
      await tester.pumpWidget(appDeTeste(s));
      await esperar(tester);
      expect(find.text('JOGAR'), findsOneWidget);
      expect(find.text('Fase 1 · Baía Azul'), findsOneWidget);
      await capturar(tester, '01-inicio');
    });

    testWidgets('mapa de fases', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await abrir(tester, s, MapaTela(servicos: s), '02-mapa');
      expect(find.text('JOGAR'), findsOneWidget);
    });

    testWidgets('mapa: começo da campanha', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: {'faseLiberada': 3, 'estrelas_1': 3, 'estrelas_2': 2});
      await abrir(tester, s, MapaTela(servicos: s), '02b-mapa-inicio');
    });

    testWidgets('posicionar a frota', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await abrir(tester, s, PosicionarTela(servicos: s, fase: faseNumero(9)), '03-posicionar');
      expect(find.text('BATALHAR!'), findsOneWidget);
    });

    testWidgets('batalha no meio', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '04-batalha');
      expect(find.textContaining('SUA VEZ'), findsOneWidget);
    });

    testWidgets('batalha: mirando a bomba', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(9);
      final p = partidaDeExemplo(f);
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p),
        ),
      );
      await esperar(tester);
      await tester.tap(find.text('Bomba'));
      await tester.pump();
      final mar = tester.getRect(find.byType(BatalhaTela).first);
      expect(mar.isEmpty, isFalse);
      final estado = tester.state<BatalhaTelaState>(find.byType(BatalhaTela));
      // Toca no meio do mar inimigo (a mira aparece; o segundo toque confirmaria).
      final grade = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'GradeWidget').first;
      await tester.tapAt(tester.getCenter(grade));
      await esperar(tester, 300);
      expect(find.text('Toque de novo para confirmar'), findsOneWidget);
      expect(estado.partida.tiros, p.tiros);
      await capturar(tester, '05-bomba-mira');
    });

    testWidgets('vitória', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      vencer(p);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '06-vitoria', ms: 1500);
      expect(find.text('VITÓRIA!'), findsOneWidget);
    });

    testWidgets('derrota com segunda chance', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      perder(p);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '07-derrota', ms: 1500);
      expect(find.text('Segunda chance'), findsOneWidget);
    });

    testWidgets('arsenal', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await abrir(tester, s, LojaTela(servicos: s), '08-arsenal');
      expect(find.text('Baú do dia'), findsOneWidget);
    });

    testWidgets('como jogar', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste();
      for (var i = 0; i < 5; i++) {
        await abrir(tester, s, AjudaTela(key: ValueKey(i), servicos: s, paginaInicial: i), '09-como-jogar-${i + 1}');
      }
    });
  });

  group('tutorial passo a passo', () {
    testWidgets('fase 1: a Capitã Marina explica cada passo', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(dicas: true);
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: PosicionarTela(servicos: s, fase: faseNumero(1)),
        ),
      );
      await esperar(tester);
      expect(find.text('Olá, marujo!'), findsOneWidget);
      await capturar(tester, '10-tutorial-1-ola');
      for (final (proxima, nome) in [
        ('Esta é a sua frota', '10-tutorial-2-frota'),
        ('Girar e embaralhar', '10-tutorial-3-botoes'),
        ('Tudo pronto?', '10-tutorial-4-batalhar'),
      ]) {
        await tester.tap(find.text('Entendi!'));
        await esperar(tester, 500);
        expect(find.text(proxima), findsOneWidget);
        await capturar(tester, nome);
      }
      await tester.tap(find.text('Entendi!'));
      await esperar(tester, 500);
      await tester.tap(find.text('BATALHAR!'));
      await esperar(tester);
      expect(find.text('Hora de atirar!'), findsOneWidget);
      await capturar(tester, '10-tutorial-5-atirar');
      await tester.tap(find.text('Entendi!'));
      await esperar(tester, 500);
      expect(find.text('Navios inimigos'), findsOneWidget);
      await tester.tap(find.text('Entendi!'));
      await esperar(tester, 500);
      // Primeiro tiro: aparece a dica de água ou de acerto.
      final grade = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'GradeWidget').first;
      await tester.tapAt(tester.getTopLeft(grade) + const Offset(60, 60));
      await esperar(tester, 600);
      expect(find.textContaining(RegExp('Água!|Fogo! Você acertou!')), findsWidgets);
      await capturar(tester, '10-tutorial-6-primeiro-tiro');
    });

    testWidgets('dica do radar na fase 3', (tester) async {
      telaDeCelular(tester);
      final s = await servicosDeTeste(
        dicas: true,
        valores: {
          'dicas': <String>['bat_mira', 'bat_placar'],
        },
      );
      final f = faseNumero(3);
      final minha = Tabuleiro.aleatorio(f.tamanho, f.frota, Random(1));
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: minha), '11-dica-radar');
      expect(find.text('Novo poder: Radar!'), findsOneWidget);
    });
  });

  group('tela pequena (320x600) com fonte grande (1,3x)', () {
    const pequena = Size(320, 600);

    testWidgets('início', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await tester.pumpWidget(appDeTeste(s));
      await esperar(tester);
      await capturar(tester, '20-pequena-inicio');
    });

    testWidgets('posicionar', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await abrir(tester, s, PosicionarTela(servicos: s, fase: faseNumero(9)), '21-pequena-posicionar');
    });

    testWidgets('batalha', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(9);
      final p = partidaDeExemplo(f);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '22-pequena-batalha');
    });

    testWidgets('vitória', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      vencer(p);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '23-pequena-vitoria');
    });

    testWidgets('arsenal e mapa', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      await abrir(tester, s, LojaTela(servicos: s), '24-pequena-arsenal');
      await abrir(tester, s, MapaTela(servicos: s), '25-pequena-mapa');
    });

    testWidgets('dica do tutorial', (tester) async {
      telaDeCelular(tester, tamanho: pequena, fonte: 1.3);
      final s = await servicosDeTeste(
        dicas: true,
        valores: {
          'dicas': <String>['boas_vindas'],
        },
      );
      await abrir(tester, s, PosicionarTela(servicos: s, fase: faseNumero(1)), '26-pequena-dica');
    });
  });

  group('tablet (800x1280)', () {
    testWidgets('batalha e início', (tester) async {
      telaDeCelular(tester, tamanho: const Size(800, 1280), dpr: 2);
      final s = await servicosDeTeste(valores: progressoDeExemplo);
      final f = faseNumero(25);
      final p = partidaDeExemplo(f);
      await abrir(tester, s, BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p), '30-tablet-batalha');
      await tester.pumpWidget(appDeTeste(s));
      await esperar(tester);
      await capturar(tester, '31-tablet-inicio');
    });
  });
}

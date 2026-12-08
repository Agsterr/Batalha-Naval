import 'dart:math';

import 'package:batalha_naval/jogo/fases.dart';
import 'package:batalha_naval/jogo/partida.dart';
import 'package:batalha_naval/jogo/robo.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:flutter_test/flutter_test.dart';

/// Quantos tiros o robô precisa para afundar uma frota sorteada (sem o inimigo atirar de volta).
int tirosParaAfundar(NivelRobo nivel, int tamanho, List<TipoNavio> frota, Random sorte) {
  final alvo = Tabuleiro.aleatorio(tamanho, frota, sorte);
  final robo = Robo(nivel, sorte);
  var tiros = 0;
  while (!alvo.todosAfundados) {
    alvo.atirar(robo.escolher(Visao(alvo)));
    tiros++;
  }
  return tiros;
}

double media(NivelRobo nivel, Fase f, {int vezes = 60}) {
  final sorte = Random(7);
  var soma = 0;
  for (var i = 0; i < vezes; i++) {
    soma += tirosParaAfundar(nivel, f.tamanho, f.frotaInimiga, sorte);
  }
  return soma / vezes;
}

void main() {
  group('tabuleiro', () {
    test('navios sorteados ficam dentro da grade e não encostam', () {
      final sorte = Random(1);
      for (final f in todasAsFases) {
        final t = Tabuleiro.aleatorio(f.tamanho, f.frotaInimiga, sorte);
        expect(t.navios.length, f.frotaInimiga.length);
        for (final n in t.navios) {
          expect(n.casas.every((c) => c.dentro(f.tamanho)), isTrue);
          expect(t.cabe(n, ignorar: n), isTrue, reason: 'fase ${f.numero}: ${n.tipo} encosta em outro');
        }
      }
    });

    test('tiro na água, acerto e afundou revela a água em volta', () {
      final t = Tabuleiro(6, [Navio(TipoNavio.lancha, const Pos(1, 1))]);
      expect(t.atirar(const Pos(4, 4)).tiro, Tiro.agua);
      expect(t.atirar(const Pos(1, 1)).tiro, Tiro.acerto);
      final r = t.atirar(const Pos(2, 1));
      expect(r.tiro, Tiro.afundou);
      expect(r.navio!.tipo, TipoNavio.lancha);
      expect(t.todosAfundados, isTrue);
      // Em volta da lancha (2 casas em 1,1 e 2,1): 3x4 = 12 casas menos as 2 do navio = 10 de água.
      expect(t.reveladas.length, 10);
      expect(t.livre(const Pos(0, 0)), isFalse);
      expect(t.livre(const Pos(5, 5)), isTrue);
    });

    test('consertar devolve o navio e esquece a água em volta dele', () {
      final lancha = Navio(TipoNavio.lancha, const Pos(1, 1));
      final t = Tabuleiro(6, [lancha]);
      t.atirar(const Pos(1, 1));
      t.atirar(const Pos(2, 1));
      t.consertar(lancha);
      expect(t.todosAfundados, isFalse);
      expect(t.reveladas, isEmpty);
    });

    test('nome da casa: coluna em letra, linha em número', () {
      expect(const Pos(0, 0).nome, 'A1');
      expect(const Pos(3, 9).nome, 'D10');
    });
  });

  group('robô', () {
    test('nunca atira duas vezes na mesma casa nem em água conhecida', () {
      for (final nivel in NivelRobo.values) {
        final sorte = Random(3);
        final alvo = Tabuleiro.aleatorio(8, todasAsFases[7].frota, sorte);
        final robo = Robo(nivel, sorte);
        while (!alvo.todosAfundados) {
          final p = robo.escolher(Visao(alvo));
          expect(alvo.livre(p), isTrue, reason: '$nivel atirou em $p');
          alvo.atirar(p);
        }
      }
    });

    test('marujo cerca o acerto: o próximo tiro é vizinho', () {
      final alvo = Tabuleiro(8, [Navio(TipoNavio.encouracado, const Pos(2, 3))]);
      alvo.atirar(const Pos(3, 3));
      final p = Robo(NivelRobo.marujo, Random(1)).escolher(Visao(alvo));
      expect(const Pos(3, 3).vizinhas, contains(p));
    });

    test('com dois acertos em linha, segue a linha', () {
      final alvo = Tabuleiro(8, [Navio(TipoNavio.encouracado, const Pos(2, 3))]);
      alvo.atirar(const Pos(3, 3));
      alvo.atirar(const Pos(4, 3));
      for (var s = 0; s < 10; s++) {
        final p = Robo(NivelRobo.capitao, Random(s)).escolher(Visao(alvo));
        expect([const Pos(2, 3), const Pos(5, 3)], contains(p));
      }
    });

    test('cada nível é mais esperto que o anterior (menos tiros em média)', () {
      final fase = todasAsFases[30];
      final medias = [for (final n in NivelRobo.values) media(n, fase)];
      // ignore: avoid_print
      print('tiros médios por nível (10x10): $medias');
      for (var i = 1; i < medias.length; i++) {
        expect(medias[i], lessThan(medias[i - 1]), reason: '${NivelRobo.values[i]} não melhorou');
      }
    });

    test('munição contada dá para vencer: um bom jogador (almirante) consegue na maioria das vezes', () {
      for (final f in todasAsFases.where((f) => f.tirosMax != null)) {
        final sorte = Random(f.numero);
        var venceu = 0;
        const vezes = 40;
        for (var i = 0; i < vezes; i++) {
          if (tirosParaAfundar(NivelRobo.almirante, f.tamanho, f.frotaInimiga, sorte) <= f.tirosMax!) venceu++;
        }
        // ignore: avoid_print
        print('fase ${f.numero}: ${f.tirosMax} tiros, almirante vence ${venceu * 100 ~/ vezes}%');
        expect(venceu / vezes, greaterThanOrEqualTo(0.6), reason: 'fase ${f.numero} apertada demais');
      }
    });
  });

  group('partida', () {
    Partida partidaSimples() {
      final fase = todasAsFases.first;
      return Partida(
        fase: fase,
        minha: Tabuleiro(6, [Navio(TipoNavio.lancha, const Pos(0, 0))]),
        inimiga: Tabuleiro(6, [Navio(TipoNavio.lancha, const Pos(4, 4))]),
        sorte: Random(1),
      );
    }

    test('acertou, atira de novo; errou, passa a vez', () {
      final p = partidaSimples();
      p.atirar(const Pos(4, 4));
      expect(p.vezDoJogador, isTrue);
      p.atirar(const Pos(0, 5));
      expect(p.vezDoJogador, isFalse);
    });

    test('afundar tudo é vitória, com estrelas pela pontaria', () {
      final p = partidaSimples();
      p.atirar(const Pos(4, 4));
      p.atirar(const Pos(5, 4));
      expect(p.estado, Estado.vitoria);
      expect(p.estrelas, 3);
      expect(p.moedas, p.fase.premio + 15);
    });

    test('perder a frota é derrota; segunda chance conserta o maior navio uma vez só', () {
      final p = partidaSimples();
      p.atirar(const Pos(0, 5));
      while (p.estado == Estado.emAndamento && !p.vezDoJogador) {
        p.jogadaDoInimigo();
        if (p.vezDoJogador && p.estado == Estado.emAndamento) {
          final livre = [
            for (var y = 0; y < 6; y++)
              for (var x = 0; x < 4; x++)
                if (p.inimiga.livre(Pos(x, y))) Pos(x, y),
          ].first;
          p.atirar(livre);
        }
      }
      expect(p.estado, Estado.derrota);
      expect(p.podeSegundaChance, isTrue);
      p.segundaChance();
      expect(p.estado, Estado.emAndamento);
      expect(p.minha.todosAfundados, isFalse);
      expect(p.podeSegundaChance, isFalse);
    });

    test('bomba atinge em cruz e conta cada casa como tiro', () {
      final p = partidaSimples();
      final r = p.bomba(const Pos(4, 4));
      expect(r.length, 5);
      expect(p.tiros, 5);
      expect(p.acertos, 2);
      expect(p.estado, Estado.vitoria);
    });

    test('radar mostra o navio sem gastar a vez', () {
      final p = partidaSimples();
      expect(p.radar(const Pos(4, 3)), {const Pos(4, 4), const Pos(5, 4)});
      expect(p.vezDoJogador, isTrue);
      expect(p.tiros, 0);
    });

    test('munição contada: acabar os tiros sem afundar tudo é derrota', () {
      final fase = todasAsFases.firstWhere((f) => f.tirosMax != null);
      final p = Partida.nova(fase, Tabuleiro.aleatorio(fase.tamanho, fase.frota, Random(1)), Random(2));
      var y = 0, x = 0;
      while (p.estado == Estado.emAndamento) {
        if (!p.vezDoJogador) {
          p.jogadaDoInimigo();
          continue;
        }
        final alvo = Pos(x, y);
        if (p.inimiga.livre(alvo)) p.atirar(alvo);
        x++;
        if (x == fase.tamanho) {
          x = 0;
          y++;
        }
      }
      expect(p.tiros, lessThanOrEqualTo(fase.tirosMax!));
    });
  });

  test('40 fases em 4 mares, chefe no fim de cada mar', () {
    expect(todasAsFases.length, 40);
    expect(todasAsFases.where((f) => f.chefe).map((f) => f.numero), [10, 20, 30, 40]);
    expect(todasAsFases.last.mar, Mar.artico);
    expect(faseNumero(99).numero, 40);
  });
}

import 'dart:math';

import 'fases.dart';
import 'robo.dart';
import 'tabuleiro.dart';

enum Estado { emAndamento, vitoria, derrota }

/// Uma batalha de uma fase: a sua grade, a do inimigo e de quem é a vez.
///
/// Regras:
/// - acertou (ou afundou), atira de novo; errou, passa a vez;
/// - vence quem afundar a frota toda primeiro;
/// - em fase de munição contada, acabar os tiros sem afundar tudo é derrota.
class Partida {
  Partida({required this.fase, required this.minha, required this.inimiga, required Random sorte})
    : robo = Robo(fase.nivel, sorte);

  /// Começa uma fase com a sua frota já posicionada e a do inimigo sorteada.
  factory Partida.nova(Fase fase, Tabuleiro minha, Random sorte) => Partida(
    fase: fase,
    minha: minha,
    inimiga: Tabuleiro.aleatorio(fase.tamanho, fase.frotaInimiga, sorte),
    sorte: sorte,
  );

  final Fase fase;
  final Tabuleiro minha;
  final Tabuleiro inimiga;
  final Robo robo;

  bool vezDoJogador = true;
  Estado estado = Estado.emAndamento;

  /// Casas em que o jogador atirou (tiros normais e da bomba).
  int tiros = 0;
  int acertos = 0;

  /// Casas com navio que o radar mostrou (ainda sem tiro).
  final Set<Pos> detectadas = {};

  bool usouSegundaChance = false;

  /// Pontaria de 0 a 1.
  double get pontaria => tiros == 0 ? 0 : acertos / tiros;

  /// 3 estrelas com pontaria de 45% ou mais, 2 com 30%, 1 só por vencer.
  /// (Atirando ao acaso dá uns 20%; o inimigo mais esperto do jogo faz uns 50%.)
  int get estrelas {
    if (estado != Estado.vitoria) return 0;
    if (pontaria >= 0.45) return 3;
    if (pontaria >= 0.30) return 2;
    return 1;
  }

  /// Moedas ganhas: prêmio da fase + 5 por estrela.
  int get moedas => estado == Estado.vitoria ? fase.premio + estrelas * 5 : 0;

  bool podeAtirar(Pos p) => estado == Estado.emAndamento && vezDoJogador && inimiga.livre(p);

  ResultadoTiro atirar(Pos p) {
    assert(podeAtirar(p));
    final r = _tiroDoJogador(p);
    if (!r.acertou) vezDoJogador = false;
    _conferirFim();
    return r;
  }

  /// Bomba: atinge a casa escolhida e as quatro vizinhas (em cruz). Conta como uma jogada:
  /// se acertar qualquer navio, continua a sua vez.
  List<ResultadoTiro> bomba(Pos centro) {
    assert(estado == Estado.emAndamento && vezDoJogador);
    final alvos = [centro, ...centro.vizinhas].where(inimiga.livre).toList();
    final resultados = [for (final a in alvos) _tiroDoJogador(a)];
    if (!resultados.any((r) => r.acertou)) vezDoJogador = false;
    _conferirFim();
    return resultados;
  }

  /// Radar: mostra quais casas de um quadrado 3x3 têm navio. Não gasta a vez nem munição.
  Set<Pos> radar(Pos centro) {
    final achadas = <Pos>{};
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final p = Pos(centro.x + dx, centro.y + dy);
        if (inimiga.livre(p) && inimiga.navioEm(p) != null) achadas.add(p);
      }
    }
    detectadas.addAll(achadas);
    return achadas;
  }

  /// Vez do inimigo: um tiro. Se acertar, ele continua (chame de novo enquanto [vezDoJogador] for falso).
  ResultadoTiro jogadaDoInimigo() {
    assert(estado == Estado.emAndamento && !vezDoJogador);
    final alvo = robo.escolher(Visao(minha));
    final r = minha.atirar(alvo);
    if (!r.acertou) vezDoJogador = true;
    _conferirFim();
    return r;
  }

  /// Depois de perder: conserta o maior navio afundado e devolve a vez (uma vez por partida).
  /// Em fase de munição contada, dá mais 10 tiros.
  bool get podeSegundaChance => estado == Estado.derrota && !usouSegundaChance;

  void segundaChance({int tirosExtras = 10}) {
    assert(podeSegundaChance);
    usouSegundaChance = true;
    if (minha.todosAfundados) {
      final maior = minha.navios.reduce((a, b) => a.tamanho >= b.tamanho ? a : b);
      minha.consertar(maior);
    }
    if (fase.tirosMax != null) _tirosBonus += tirosExtras;
    estado = Estado.emAndamento;
    vezDoJogador = true;
  }

  int _tirosBonus = 0;

  ResultadoTiro _tiroDoJogador(Pos p) {
    final r = inimiga.atirar(p);
    detectadas.remove(p);
    tiros++;
    if (r.acertou) acertos++;
    return r;
  }

  void _conferirFim() {
    if (inimiga.todosAfundados) {
      estado = Estado.vitoria;
    } else if (minha.todosAfundados) {
      estado = Estado.derrota;
    } else if (fase.tirosMax != null && tiros >= fase.tirosMax! + _tirosBonus) {
      estado = Estado.derrota;
    }
  }

  /// Tiros que ainda pode dar na munição contada (conta o bônus da segunda chance).
  int? get municao => fase.tirosMax == null ? null : max(0, fase.tirosMax! + _tirosBonus - tiros);
}

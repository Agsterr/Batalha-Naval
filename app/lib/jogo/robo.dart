import 'dart:math';

import 'tabuleiro.dart';

/// Quão esperto é o almirante inimigo.
enum NivelRobo {
  /// Atira quase sempre ao acaso; às vezes lembra de cercar um acerto.
  recruta('Recruta'),

  /// Caça ao acaso e, quando acerta, cerca o navio até afundar.
  marujo('Marujo'),

  /// Como o marujo, mas caça em xadrez (não desperdiça tiro onde nenhum navio cabe).
  capitao('Capitão'),

  /// Calcula, casa por casa, onde é mais provável haver navio.
  almirante('Almirante');

  const NivelRobo(this.nome);
  final String nome;
}

/// O que o atirador sabe da grade do adversário — nunca onde os navios estão.
class Visao {
  Visao(Tabuleiro alvo)
    : tamanho = alvo.tamanho,
      agua = {
        for (final t in alvo.tiros)
          if (alvo.navioEm(t) == null) t,
        ...alvo.reveladas,
      },
      acertosAbertos = {
        for (final t in alvo.tiros)
          if (alvo.navioEm(t) case final n? when !alvo.afundado(n)) t,
      },
      afundadas = {for (final n in alvo.afundados) ...n.casas},
      restantes = [for (final n in alvo.flutuando) n.tamanho]..sort();

  final int tamanho;
  final Set<Pos> agua;
  final Set<Pos> acertosAbertos;
  final Set<Pos> afundadas;

  /// Tamanhos dos navios que ainda flutuam (em ordem crescente).
  final List<int> restantes;

  bool desconhecida(Pos p) =>
      p.dentro(tamanho) && !agua.contains(p) && !acertosAbertos.contains(p) && !afundadas.contains(p);

  List<Pos> get todasDesconhecidas => [
    for (var y = 0; y < tamanho; y++)
      for (var x = 0; x < tamanho; x++)
        if (desconhecida(Pos(x, y))) Pos(x, y),
  ];
}

class Robo {
  Robo(this.nivel, this.sorte);

  final NivelRobo nivel;
  final Random sorte;

  Pos escolher(Visao v) {
    final livres = v.todasDesconhecidas;
    if (livres.isEmpty) throw StateError('Não sobrou casa para atirar');
    switch (nivel) {
      case NivelRobo.recruta:
        if (v.acertosAbertos.isNotEmpty && sorte.nextDouble() < 0.4) {
          final alvo = _cercar(v);
          if (alvo.isNotEmpty) return _umDe(alvo);
        }
        return _umDe(livres);
      case NivelRobo.marujo:
        final alvo = _cercar(v);
        return _umDe(alvo.isNotEmpty ? alvo : livres);
      case NivelRobo.capitao:
        final alvo = _cercar(v);
        if (alvo.isNotEmpty) return _umDe(alvo);
        final menor = v.restantes.isEmpty ? 2 : v.restantes.first;
        // Casas em "xadrez" de passo [menor]: todo navio restante encosta em pelo menos uma delas.
        final xadrez = [
          for (final p in livres)
            if ((p.x + p.y) % menor == 0) p,
        ];
        return _umDe(xadrez.isNotEmpty ? xadrez : livres);
      case NivelRobo.almirante:
        return _maisProvavel(v, livres);
    }
  }

  Pos _umDe(List<Pos> casas) => casas[sorte.nextInt(casas.length)];

  /// Modo "alvo": casas vizinhas dos acertos que ainda não afundaram.
  /// Com dois ou mais acertos em linha, segue só a linha (as pontas).
  List<Pos> _cercar(Visao v) {
    final abertos = v.acertosAbertos;
    if (abertos.isEmpty) return const [];
    for (final a in abertos) {
      for (final horizontal in [true, false]) {
        final passo = horizontal ? const Pos(1, 0) : const Pos(0, 1);
        final b = Pos(a.x + passo.x, a.y + passo.y);
        if (!abertos.contains(b)) continue;
        // Anda até as duas pontas da linha de acertos.
        var ini = a;
        while (abertos.contains(Pos(ini.x - passo.x, ini.y - passo.y))) {
          ini = Pos(ini.x - passo.x, ini.y - passo.y);
        }
        var fim = b;
        while (abertos.contains(Pos(fim.x + passo.x, fim.y + passo.y))) {
          fim = Pos(fim.x + passo.x, fim.y + passo.y);
        }
        final pontas = [
          Pos(ini.x - passo.x, ini.y - passo.y),
          Pos(fim.x + passo.x, fim.y + passo.y),
        ].where(v.desconhecida).toList();
        if (pontas.isNotEmpty) return pontas;
      }
    }
    return {
      for (final a in abertos)
        for (final n in a.vizinhas)
          if (v.desconhecida(n)) n,
    }.toList();
  }

  /// Soma, para cada casa, quantas posições possíveis dos navios restantes passam por ela.
  /// Posições que cobrem acertos em aberto valem muito mais (é onde o navio ferido deve estar).
  Pos _maisProvavel(Visao v, List<Pos> livres) {
    final peso = <Pos, double>{};
    final temAberto = v.acertosAbertos.isNotEmpty;
    for (final tamanho in v.restantes.toSet()) {
      final quantos = v.restantes.where((t) => t == tamanho).length;
      for (final horizontal in [true, false]) {
        for (var y = 0; y < v.tamanho; y++) {
          for (var x = 0; x < v.tamanho; x++) {
            final casas = [for (var i = 0; i < tamanho; i++) horizontal ? Pos(x + i, y) : Pos(x, y + i)];
            if (!casas.every((c) => c.dentro(v.tamanho) && !v.agua.contains(c) && !v.afundadas.contains(c))) {
              continue;
            }
            // Não pode encostar num navio já afundado.
            if (casas.any((c) => c.emVolta.any(v.afundadas.contains))) continue;
            final cobertos = casas.where(v.acertosAbertos.contains).length;
            if (temAberto && cobertos == 0) continue;
            final valor = quantos * (cobertos == 0 ? 1.0 : pow(20, cobertos).toDouble());
            for (final c in casas) {
              if (v.desconhecida(c)) peso[c] = (peso[c] ?? 0) + valor;
            }
          }
        }
      }
    }
    if (peso.isEmpty) return _umDe(_cercar(v).isNotEmpty ? _cercar(v) : livres);
    final maior = peso.values.reduce(max);
    final melhores = [
      for (final e in peso.entries)
        if (e.value >= maior * 0.999) e.key,
    ];
    return _umDe(melhores);
  }
}

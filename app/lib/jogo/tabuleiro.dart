import 'dart:math';

/// Uma casa da grade: [x] é a coluna (0 = esquerda), [y] a linha (0 = topo).
class Pos {
  const Pos(this.x, this.y);

  final int x;
  final int y;

  /// As quatro casas vizinhas (cima, baixo, esquerda, direita), sem checar a borda.
  List<Pos> get vizinhas => [Pos(x, y - 1), Pos(x, y + 1), Pos(x - 1, y), Pos(x + 1, y)];

  /// As oito casas em volta (inclui diagonais).
  Iterable<Pos> get emVolta sync* {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx != 0 || dy != 0) yield Pos(x + dx, y + dy);
      }
    }
  }

  bool dentro(int tamanho) => x >= 0 && y >= 0 && x < tamanho && y < tamanho;

  /// Nome que o jogador vê: coluna em letra e linha em número (ex.: B4).
  String get nome => '${String.fromCharCode(65 + x)}${y + 1}';

  @override
  bool operator ==(Object other) => other is Pos && other.x == x && other.y == y;

  @override
  int get hashCode => x * 31 + y;

  @override
  String toString() => nome;
}

/// Os tipos de navio da frota, do menor ao maior.
enum TipoNavio {
  lancha(2, 'Lancha'),
  submarino(3, 'Submarino'),
  fragata(3, 'Fragata'),
  encouracado(4, 'Encouraçado'),
  portaAvioes(5, 'Porta-aviões');

  const TipoNavio(this.tamanho, this.nome);

  final int tamanho;
  final String nome;
}

class Navio {
  Navio(this.tipo, this.origem, {this.horizontal = true});

  final TipoNavio tipo;
  Pos origem;
  bool horizontal;

  int get tamanho => tipo.tamanho;

  List<Pos> get casas => [
    for (var i = 0; i < tamanho; i++) horizontal ? Pos(origem.x + i, origem.y) : Pos(origem.x, origem.y + i),
  ];

  Navio copia() => Navio(tipo, origem, horizontal: horizontal);
}

enum Tiro { agua, acerto, afundou }

class ResultadoTiro {
  const ResultadoTiro(this.tiro, this.casa, [this.navio]);

  final Tiro tiro;
  final Pos casa;

  /// O navio atingido (só em acerto e afundou).
  final Navio? navio;

  bool get acertou => tiro != Tiro.agua;
}

/// A grade de um jogador: onde estão os navios e onde já caiu tiro.
///
/// Regra: navios não encostam um no outro, nem na diagonal. Por isso, quando um navio afunda,
/// as casas em volta viram "água conhecida" ([reveladas]) — ninguém precisa gastar tiro nelas.
class Tabuleiro {
  Tabuleiro(this.tamanho, [List<Navio>? navios]) : navios = navios ?? [];

  final int tamanho;
  final List<Navio> navios;

  /// Casas que já levaram tiro.
  final Set<Pos> tiros = {};

  /// Água em volta de navio afundado (sem tiro, mas já se sabe que é água).
  final Set<Pos> reveladas = {};

  Navio? navioEm(Pos p) {
    for (final n in navios) {
      if (n.casas.contains(p)) return n;
    }
    return null;
  }

  bool afundado(Navio n) => n.casas.every(tiros.contains);

  bool get todosAfundados => navios.every(afundado);

  Iterable<Navio> get afundados => navios.where(afundado);
  Iterable<Navio> get flutuando => navios.where((n) => !afundado(n));

  /// Casa que ainda não levou tiro nem é água conhecida.
  bool livre(Pos p) => p.dentro(tamanho) && !tiros.contains(p) && !reveladas.contains(p);

  /// O navio cabe ali? (dentro da grade, sem sobrepor nem encostar em outro). [ignorar] é o próprio navio
  /// quando ele está sendo movido.
  bool cabe(Navio navio, {Navio? ignorar, bool encostar = false}) {
    final casas = navio.casas;
    if (!casas.every((c) => c.dentro(tamanho))) return false;
    for (final outro in navios) {
      if (identical(outro, ignorar) || identical(outro, navio)) continue;
      final ocupadas = outro.casas.toSet();
      for (final c in casas) {
        if (ocupadas.contains(c)) return false;
        if (!encostar && c.emVolta.any(ocupadas.contains)) return false;
      }
    }
    return true;
  }

  /// Atira numa casa. A casa não pode ter levado tiro antes.
  ResultadoTiro atirar(Pos p) {
    assert(p.dentro(tamanho) && !tiros.contains(p), 'tiro repetido ou fora da grade: $p');
    tiros.add(p);
    reveladas.remove(p);
    final navio = navioEm(p);
    if (navio == null) return ResultadoTiro(Tiro.agua, p);
    if (!afundado(navio)) return ResultadoTiro(Tiro.acerto, p, navio);
    for (final c in navio.casas) {
      for (final v in c.emVolta) {
        if (v.dentro(tamanho) && !tiros.contains(v) && navioEm(v) == null) reveladas.add(v);
      }
    }
    return ResultadoTiro(Tiro.afundou, p, navio);
  }

  /// Conserta um navio afundado (segunda chance): tira os tiros das casas dele.
  void consertar(Navio navio) {
    tiros.removeAll(navio.casas);
    // A água em volta só continua conhecida se outro navio afundado também encosta nela.
    reveladas.clear();
    for (final n in afundados) {
      for (final c in n.casas) {
        for (final v in c.emVolta) {
          if (v.dentro(tamanho) && !tiros.contains(v) && navioEm(v) == null) reveladas.add(v);
        }
      }
    }
  }

  /// Sorteia a posição de toda a frota. Tenta sem encostar; se a grade for apertada demais, deixa encostar.
  static Tabuleiro aleatorio(int tamanho, List<TipoNavio> frota, Random sorte) {
    for (final encostar in [false, true]) {
      for (var tentativa = 0; tentativa < 200; tentativa++) {
        final t = Tabuleiro(tamanho);
        if (t._posicionarTodos(frota, sorte, encostar: encostar)) return t;
      }
    }
    throw StateError('A frota não cabe numa grade $tamanho x $tamanho');
  }

  /// Embaralha os navios que já existem (mantém os mesmos tipos).
  void embaralhar(Random sorte) {
    final novo = aleatorio(tamanho, [for (final n in navios) n.tipo], sorte);
    navios
      ..clear()
      ..addAll(novo.navios);
  }

  bool _posicionarTodos(List<TipoNavio> frota, Random sorte, {required bool encostar}) {
    // Maiores primeiro: os pequenos encaixam nos buracos que sobram.
    final ordem = [...frota]..sort((a, b) => b.tamanho.compareTo(a.tamanho));
    for (final tipo in ordem) {
      final opcoes = <Navio>[];
      for (final horizontal in [true, false]) {
        for (var y = 0; y < tamanho; y++) {
          for (var x = 0; x < tamanho; x++) {
            final n = Navio(tipo, Pos(x, y), horizontal: horizontal);
            if (cabe(n, encostar: encostar)) opcoes.add(n);
          }
        }
      }
      if (opcoes.isEmpty) return false;
      navios.add(opcoes[sorte.nextInt(opcoes.length)]);
    }
    return true;
  }
}

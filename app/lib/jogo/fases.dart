import 'robo.dart';
import 'tabuleiro.dart';

/// Os mares da campanha, com 10 fases cada. A última de cada mar é o chefe.
enum Mar {
  baia('Baía Azul', 'Aprenda a atirar e a caçar navios'),
  coral('Recife de Coral', 'Inimigos que cercam seus navios'),
  tempestade('Mar da Tempestade', 'Grades grandes e frotas completas'),
  artico('Oceano Ártico', 'O almirante calcula cada tiro');

  const Mar(this.nome, this.resumo);
  final String nome;
  final String resumo;
}

class Fase {
  const Fase({
    required this.numero,
    required this.tamanho,
    required this.frota,
    required this.frotaInimiga,
    required this.nivel,
    this.tirosMax,
    this.chefe = false,
  });

  final int numero;
  final int tamanho;

  /// A sua frota.
  final List<TipoNavio> frota;

  /// A frota do inimigo (no chefe, ele tem um navio a mais).
  final List<TipoNavio> frotaInimiga;
  final NivelRobo nivel;

  /// Munição contada: vence só quem afundar tudo com até este número de tiros.
  final int? tirosMax;
  final bool chefe;

  Mar get mar => Mar.values[(numero - 1) ~/ fasesPorMar];
  bool get tutorial => numero == 1;

  /// Moedas da vitória (sem contar as estrelas).
  int get premio => (10 + numero * 2) * (chefe ? 2 : 1);

  String get titulo => chefe ? 'Chefe do ${mar.nome}' : 'Fase $numero';
}

const fasesPorMar = 10;

const _l = TipoNavio.lancha;
const _s = TipoNavio.submarino;
const _f = TipoNavio.fragata;
const _e = TipoNavio.encouracado;
const _p = TipoNavio.portaAvioes;

/// Frotas da mais leve à mais pesada.
const _frotas = <String, List<TipoNavio>>{
  'A': [_s, _l, _l],
  'B': [_f, _s, _l],
  'C': [_e, _s, _l],
  'D': [_e, _f, _l, _l],
  'E': [_e, _f, _s, _l],
  'F': [_p, _f, _s, _l],
  'G': [_p, _e, _f, _s, _l],
  'H': [_p, _e, _f, _s, _l, _l],
};

const _r = NivelRobo.recruta;
const _m = NivelRobo.marujo;
const _c = NivelRobo.capitao;
const _a = NivelRobo.almirante;

/// (tamanho, frota, nível, munição em % das casas ou 0, chefe)
const _tabela = <(int, String, NivelRobo, int, bool)>[
  // Baía Azul
  (6, 'A', _r, 0, false), // tutorial
  (6, 'B', _r, 0, false),
  (7, 'C', _r, 0, false), // ganha o radar
  (7, 'D', _r, 0, false),
  (7, 'D', _m, 70, false),
  (8, 'E', _m, 0, false), // ganha a bomba
  (8, 'E', _m, 0, false),
  (8, 'F', _m, 0, false),
  (8, 'F', _m, 65, false),
  (8, 'F', _c, 0, true),
  // Recife de Coral
  (8, 'E', _m, 0, false),
  (8, 'F', _m, 0, false),
  (9, 'F', _c, 0, false),
  (9, 'F', _m, 60, false),
  (9, 'G', _c, 0, false),
  (9, 'G', _c, 0, false),
  (9, 'G', _m, 55, false),
  (9, 'G', _c, 0, false),
  (9, 'G', _c, 55, false),
  (9, 'G', _c, 0, true),
  // Mar da Tempestade
  (10, 'G', _c, 0, false),
  (10, 'G', _c, 0, false),
  (10, 'G', _c, 55, false),
  (10, 'G', _a, 0, false),
  (10, 'H', _c, 0, false),
  (10, 'H', _c, 50, false),
  (10, 'H', _a, 0, false),
  (10, 'H', _c, 0, false),
  (10, 'H', _a, 50, false),
  (10, 'H', _a, 0, true),
  // Oceano Ártico
  (10, 'G', _a, 0, false),
  (10, 'H', _a, 0, false),
  (10, 'G', _a, 50, false),
  (10, 'H', _a, 0, false),
  (10, 'H', _a, 48, false),
  (10, 'H', _a, 0, false),
  (10, 'H', _a, 48, false),
  (10, 'H', _a, 0, false),
  (10, 'H', _a, 48, false),
  (10, 'H', _a, 0, true),
];

final List<Fase> todasAsFases = [for (var i = 0; i < _tabela.length; i++) _fase(i + 1, _tabela[i])];

Fase _fase(int numero, (int, String, NivelRobo, int, bool) linha) {
  final (tamanho, codigo, nivel, municao, chefe) = linha;
  final frota = _frotas[codigo]!;
  return Fase(
    numero: numero,
    tamanho: tamanho,
    frota: frota,
    frotaInimiga: chefe ? [...frota, _l] : frota,
    nivel: nivel,
    tirosMax: municao == 0 ? null : (tamanho * tamanho * municao / 100).round(),
    chefe: chefe,
  );
}

Fase faseNumero(int n) => todasAsFases[(n - 1).clamp(0, todasAsFases.length - 1)];

/// Fase em que cada poder aparece pela primeira vez (com dica explicando).
const faseDoRadar = 3;
const faseDaBomba = 6;

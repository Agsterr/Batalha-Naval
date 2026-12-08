import 'dart:math';

import 'anuncios.dart';
import 'progresso.dart';

/// O que as telas precisam do "mundo lá fora". Passado pelo construtor.
class Servicos {
  Servicos({
    required this.progresso,
    required this.anuncios,
    Random? sorte,
    this.hoje = _agora,
    this.mostrarDicas = true,
    this.ritmo = const Duration(milliseconds: 650),
  }) : sorte = sorte ?? Random();

  final Progresso progresso;
  final Anuncios anuncios;

  /// Sorteio das frotas e dos tiros do inimigo (fixo nos testes).
  final Random sorte;

  /// Relógio injetável (baú do dia).
  final DateTime Function() hoje;

  /// Tutorial e dicas de primeira vez (desligados na maioria dos testes de tela).
  final bool mostrarDicas;

  /// Pausa entre os tiros do inimigo, para o jogador acompanhar. Zero nos testes.
  final Duration ritmo;

  int get diaDeHoje {
    final d = hoje();
    return d.year * 10000 + d.month * 100 + d.day;
  }

  static DateTime _agora() => DateTime.now();
}

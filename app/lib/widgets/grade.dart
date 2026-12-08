import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../jogo/tabuleiro.dart';
import '../tema.dart';

/// A grade do mar. Mostra a sua frota ([mostrarNavios]) ou o mar inimigo (só os navios afundados aparecem).
class GradeWidget extends StatefulWidget {
  const GradeWidget({
    super.key,
    required this.tabuleiro,
    this.mostrarNavios = false,
    this.detectadas = const {},
    this.ultimoTiro,
    this.selecionado,
    this.mira = const {},
    this.onToque,
    this.destaque,
    this.rotulos = false,
  });

  final Tabuleiro tabuleiro;
  final bool mostrarNavios;

  /// Casas com navio que o radar achou.
  final Set<Pos> detectadas;

  /// Última casa atingida (ganha uma onda animada).
  final Pos? ultimoTiro;

  /// Navio escolhido na hora de posicionar (contorno dourado).
  final Navio? selecionado;

  /// Casas que um poder vai atingir (prévia).
  final Set<Pos> mira;
  final void Function(Pos)? onToque;

  /// Cor da borda brilhante (ex.: quando é a sua vez de atirar).
  final Color? destaque;

  /// Letras e números nas bordas (A–J, 1–10).
  final bool rotulos;

  @override
  State<GradeWidget> createState() => _GradeWidgetState();
}

class _GradeWidgetState extends State<GradeWidget> with SingleTickerProviderStateMixin {
  late final _onda = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didUpdateWidget(GradeWidget antigo) {
    super.didUpdateWidget(antigo);
    if (widget.ultimoTiro != null && widget.ultimoTiro != antigo.ultimoTiro) _onda.forward(from: 0);
  }

  @override
  void dispose() {
    _onda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final lado = min(c.maxWidth, c.maxHeight);
        final n = widget.tabuleiro.tamanho;
        final margem = widget.rotulos ? lado / (n + 0.6) * 0.6 : 0.0;
        final casa = (lado - margem) / n;
        return SizedBox.square(
          dimension: lado,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: widget.onToque == null
                ? null
                : (d) {
                    final x = ((d.localPosition.dx - margem) / casa).floor();
                    final y = ((d.localPosition.dy - margem) / casa).floor();
                    final p = Pos(x, y);
                    if (p.dentro(n)) widget.onToque!(p);
                  },
            child: RepaintBoundary(
              child: CustomPaint(painter: _PintorGrade(widget, _onda, margem: margem)),
            ),
          ),
        );
      },
    );
  }
}

class _PintorGrade extends CustomPainter {
  _PintorGrade(this.w, this.onda, {required this.margem}) : super(repaint: onda);

  final GradeWidget w;
  final Animation<double> onda;
  final double margem;

  Tabuleiro get t => w.tabuleiro;

  @override
  void paint(Canvas canvas, Size size) {
    final n = t.tamanho;
    final casa = (size.width - margem) / n;
    final area = Rect.fromLTWH(margem, margem, casa * n, casa * n);

    if (w.rotulos) _rotulos(canvas, casa);

    // Moldura e água.
    final moldura = RRect.fromRectAndRadius(area.inflate(3), Radius.circular(casa * 0.35));
    if (w.destaque != null) {
      canvas.drawRRect(
        moldura.inflate(2),
        Paint()
          ..color = w.destaque!.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10),
      );
    }
    canvas.drawRRect(moldura, Paint()..color = const Color(0xFF0A2350));
    canvas.drawRRect(
      moldura,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = (w.destaque ?? Colors.white).withValues(alpha: w.destaque == null ? 0.35 : 0.95),
    );

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        _casa(canvas, Pos(x, y), _ret(Pos(x, y), casa));
      }
    }

    // Navios: todos na sua grade, só os afundados na do inimigo.
    for (final navio in t.navios) {
      final afundado = t.afundado(navio);
      if (!w.mostrarNavios && !afundado) continue;
      pintarNavio(canvas, navio.tipo, _retNavio(navio, casa), navio.horizontal, afundado: afundado);
      if (identical(navio, w.selecionado)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(_retNavio(navio, casa).inflate(casa * 0.08), Radius.circular(casa * 0.3)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(2.5, casa * 0.09)
            ..color = Cores.ouro,
        );
      }
    }

    // Marcas de tiro por cima dos navios.
    for (final p in t.tiros) {
      final r = _ret(p, casa);
      final navio = t.navioEm(p);
      if (navio == null) {
        _respingo(canvas, r);
      } else {
        _fogo(canvas, r, afundado: t.afundado(navio));
      }
    }

    for (final p in w.detectadas) {
      if (!t.livre(p)) continue;
      final r = _ret(p, casa);
      canvas.drawCircle(r.center, casa * 0.3, Paint()..color = Cores.menta.withValues(alpha: 0.35));
      canvas.drawCircle(
        r.center,
        casa * 0.3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Cores.menta,
      );
      canvas.drawCircle(r.center, casa * 0.1, Paint()..color = Cores.menta);
    }

    for (final p in w.mira) {
      if (!p.dentro(n)) continue;
      final alvo = RRect.fromRectAndRadius(_ret(p, casa).deflate(1.5), Radius.circular(casa * 0.2));
      canvas.drawRRect(alvo, Paint()..color = const Color(0xFFFFE08A).withValues(alpha: 0.55));
      canvas.drawRRect(
        alvo,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2, casa * 0.08)
          ..color = Cores.ouro,
      );
    }

    final ultimo = w.ultimoTiro;
    if (ultimo != null && onda.value > 0 && onda.value < 1) {
      final r = _ret(ultimo, casa);
      final v = Curves.easeOut.transform(onda.value);
      canvas.drawCircle(
        r.center,
        casa * (0.3 + v * 1.1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - v) + 0.5
          ..color = Colors.white.withValues(alpha: 1 - v),
      );
    }
  }

  Rect _ret(Pos p, double casa) => Rect.fromLTWH(margem + p.x * casa, margem + p.y * casa, casa, casa);

  Rect _retNavio(Navio navio, double casa) {
    final a = _ret(navio.casas.first, casa);
    final b = _ret(navio.casas.last, casa);
    return a.expandToInclude(b).deflate(casa * 0.1);
  }

  void _rotulos(Canvas canvas, double casa) {
    for (var i = 0; i < t.tamanho; i++) {
      for (final (texto, centro) in [
        (String.fromCharCode(65 + i), Offset(margem + (i + 0.5) * casa, margem / 2)),
        ('${i + 1}', Offset(margem / 2, margem + (i + 0.5) * casa)),
      ]) {
        final tp = TextPainter(
          text: TextSpan(
            text: texto,
            style: estilo(margem * 0.62, cor: Cores.textoSuave),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, centro - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  void _casa(Canvas canvas, Pos p, Rect r) {
    final revelada = t.reveladas.contains(p);
    final atirada = t.tiros.contains(p);
    final apagada = revelada || (atirada && t.navioEm(p) == null);
    final xadrez = (p.x + p.y).isEven;
    final cores = apagada
        ? const [Color(0xFF1A4A8A), Color(0xFF173F78)]
        : xadrez
        ? const [Cores.aguaCasaClara, Cores.aguaCasa]
        : const [Color(0xFF3289E3), Color(0xFF2470C7)];
    final rr = RRect.fromRectAndRadius(r.deflate(max(1, r.width * 0.045)), Radius.circular(r.width * 0.18));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cores).createShader(r),
    );
    if (!apagada) {
      // Reflexo de luz na água.
      canvas.drawLine(
        Offset(r.left + r.width * 0.25, r.top + r.height * 0.3),
        Offset(r.left + r.width * 0.5, r.top + r.height * 0.3),
        Paint()
          ..strokeWidth = max(1, r.width * 0.06)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.22),
      );
    }
    if (revelada) {
      canvas.drawCircle(r.center, r.width * 0.07, Paint()..color = Colors.white.withValues(alpha: 0.35));
    }
  }

  void _respingo(Canvas canvas, Rect r) {
    final c = r.center;
    canvas.drawCircle(
      c,
      r.width * 0.26,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, r.width * 0.07)
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.drawCircle(c, r.width * 0.11, Paint()..color = Colors.white);
  }

  void _fogo(Canvas canvas, Rect r, {required bool afundado}) {
    final c = r.center;
    final raio = r.width * 0.42;
    if (!afundado) {
      canvas.drawCircle(
        c,
        raio,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Cores.fogoClaro.withValues(alpha: 0.95),
              Cores.fogo.withValues(alpha: 0.7),
              Cores.fogo.withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(Rect.fromCircle(center: c, radius: raio)),
      );
    }
    // Estrela de explosão.
    final estrela = Path();
    for (var i = 0; i < 16; i++) {
      final ang = i * pi / 8 - pi / 2;
      final d = i.isEven ? raio * 0.78 : raio * 0.38;
      final pt = c + Offset(cos(ang) * d, sin(ang) * d);
      i == 0 ? estrela.moveTo(pt.dx, pt.dy) : estrela.lineTo(pt.dx, pt.dy);
    }
    estrela.close();
    canvas.drawPath(estrela, Paint()..color = afundado ? const Color(0xFFB4232A) : Cores.fogo);
    canvas.drawCircle(c, raio * 0.3, Paint()..color = afundado ? const Color(0xFFFF8A65) : const Color(0xFFFFF3B0));
  }

  @override
  bool shouldRepaint(_PintorGrade old) => true;
}

/// Desenha um navio dentro de [r] (horizontal: proa à direita; vertical: proa para baixo).
void pintarNavio(Canvas canvas, TipoNavio tipo, Rect r, bool horizontal, {bool afundado = false}) {
  canvas.save();
  final comprimento = horizontal ? r.width : r.height;
  final altura = horizontal ? r.height : r.width;
  if (horizontal) {
    canvas.translate(r.left, r.top);
  } else {
    canvas.translate(r.right, r.top);
    canvas.rotate(pi / 2);
  }
  final l = comprimento;
  final h = altura;
  final casco = Path()
    ..moveTo(h * 0.3, 0)
    ..lineTo(l - h * 0.75, 0)
    ..quadraticBezierTo(l - h * 0.1, h * 0.05, l, h / 2)
    ..quadraticBezierTo(l - h * 0.1, h * 0.95, l - h * 0.75, h)
    ..lineTo(h * 0.3, h)
    ..quadraticBezierTo(0, h, 0, h * 0.7)
    ..lineTo(0, h * 0.3)
    ..quadraticBezierTo(0, 0, h * 0.3, 0)
    ..close();
  final submarino = tipo == TipoNavio.submarino;
  final coresCasco = afundado
      ? const [Color(0xFF6B4F4F), Color(0xFF3A2626)]
      : submarino
      ? const [Color(0xFF64748B), Color(0xFF1E293B)]
      : const [Color(0xFFF1F5F9), Color(0xFF7C8BA3)];
  // Sombra.
  canvas.drawPath(
    casco.shift(Offset(0, h * 0.08)),
    Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawPath(
    casco,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: coresCasco,
      ).createShader(Rect.fromLTWH(0, 0, l, h)),
  );
  canvas.drawPath(
    casco,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, h * 0.05)
      ..color = const Color(0xFF1E293B),
  );

  // Convés colorido (cada tipo tem uma cor).
  final cor = afundado ? const Color(0xFF7A3B3B) : corDoNavio(tipo);
  final conves = RRect.fromRectAndRadius(
    Rect.fromLTWH(h * 0.28, h * 0.3, l - h * 1.05, h * 0.4),
    Radius.circular(h * 0.2),
  );
  canvas.drawRRect(conves, Paint()..color = cor);

  final detalhe = Paint()..color = afundado ? const Color(0xFF3A2626) : const Color(0xFF263449);
  switch (tipo) {
    case TipoNavio.portaAvioes:
      // Pista de pouso tracejada.
      final traco = Paint()
        ..color = Colors.white.withValues(alpha: afundado ? 0.3 : 0.9)
        ..strokeWidth = max(1, h * 0.06);
      for (var x = h * 0.45; x < l - h * 1.0; x += h * 0.35) {
        canvas.drawLine(Offset(x, h / 2), Offset(x + h * 0.18, h / 2), traco);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(l * 0.62, h * 0.08, h * 0.45, h * 0.3), Radius.circular(h * 0.06)),
        detalhe,
      );
    case TipoNavio.submarino:
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(l * 0.4, h * 0.2, h * 0.6, h * 0.6), Radius.circular(h * 0.25)),
        detalhe,
      );
      canvas.drawCircle(Offset(l * 0.4 + h * 0.3, h * 0.5), h * 0.12, Paint()..color = cor);
    default:
      final torres = switch (tipo) {
        TipoNavio.lancha => 1,
        TipoNavio.fragata => 2,
        _ => 3,
      };
      final passo = (l - h * 1.2) / torres;
      for (var i = 0; i < torres; i++) {
        final cx = h * 0.55 + passo * (i + 0.5);
        canvas.drawCircle(Offset(cx, h / 2), h * 0.2, detalhe);
        canvas.drawLine(
          Offset(cx, h / 2),
          Offset(cx + h * 0.38, h / 2),
          Paint()
            ..color = detalhe.color
            ..strokeWidth = max(1.5, h * 0.09)
            ..strokeCap = StrokeCap.round,
        );
      }
  }
  // Janelinhas / brilho na borda.
  canvas.drawLine(
    Offset(h * 0.35, h * 0.14),
    Offset(l - h * 0.9, h * 0.14),
    Paint()
      ..color = Colors.white.withValues(alpha: afundado ? 0.1 : 0.55)
      ..strokeWidth = max(1, h * 0.05)
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}

Color corDoNavio(TipoNavio tipo) => switch (tipo) {
  TipoNavio.lancha => const Color(0xFFFF9F1C),
  TipoNavio.submarino => const Color(0xFF1FD3E6),
  TipoNavio.fragata => const Color(0xFF2EE6A6),
  TipoNavio.encouracado => const Color(0xFFFF4F6D),
  TipoNavio.portaAvioes => const Color(0xFFA78BFA),
};

/// Um navio sozinho, do tamanho dado (placar da frota, ajuda).
class NavioIcone extends StatelessWidget {
  const NavioIcone(this.tipo, {super.key, this.casa = 14, this.afundado = false});

  final TipoNavio tipo;
  final double casa;
  final bool afundado;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: casa * tipo.tamanho,
    height: casa,
    child: CustomPaint(painter: _PintorNavio(tipo, afundado)),
  );
}

class _PintorNavio extends CustomPainter {
  _PintorNavio(this.tipo, this.afundado);
  final TipoNavio tipo;
  final bool afundado;

  @override
  void paint(Canvas canvas, Size size) {
    pintarNavio(canvas, tipo, Offset.zero & size, true, afundado: afundado);
    if (afundado) {
      final x = Paint()
        ..color = Cores.fogo
        ..strokeWidth = max(2, size.height * 0.14)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(size.width * 0.2, size.height * 0.5), Offset(size.width * 0.8, size.height * 0.5), x);
    }
  }

  @override
  bool shouldRepaint(_PintorNavio old) => old.tipo != tipo || old.afundado != afundado;
}

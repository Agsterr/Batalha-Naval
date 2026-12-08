import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

enum Humor { feliz, uau, triste, piscando }

/// Capitã Marina: a mascote que ensina o jogo. Desenhada em código (sem imagem para manter).
class Mascote extends StatelessWidget {
  const Mascote({super.key, this.tamanho = 90, this.humor = Humor.feliz});

  final double tamanho;
  final Humor humor;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: tamanho,
    child: CustomPaint(painter: _PintorMascote(humor)),
  );
}

class _PintorMascote extends CustomPainter {
  _PintorMascote(this.humor);
  final Humor humor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rosto = Offset(s / 2, s * 0.6);
    final r = s * 0.33;

    // Cabelo atrás (rabo de cavalo).
    final cabelo = Paint()..color = const Color(0xFF7A3E1D);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.5, s * 0.62), width: r * 2.35, height: r * 2.1), cabelo);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.88, s * 0.7), width: r * 0.55, height: r * 0.95), cabelo);

    // Rosto.
    canvas.drawCircle(rosto.translate(0, s * 0.02), r, Paint()..color = const Color(0x33000000));
    canvas.drawCircle(rosto, r, Paint()..color = const Color(0xFFFFD2A8));
    // Franja.
    final franja = Path()
      ..moveTo(rosto.dx - r * 0.95, rosto.dy - r * 0.25)
      ..quadraticBezierTo(rosto.dx - r * 0.5, rosto.dy - r * 0.15, rosto.dx - r * 0.1, rosto.dy - r * 0.55)
      ..quadraticBezierTo(rosto.dx + r * 0.4, rosto.dy - r * 0.2, rosto.dx + r * 0.95, rosto.dy - r * 0.3)
      ..lineTo(rosto.dx + r, rosto.dy - r * 0.8)
      ..lineTo(rosto.dx - r, rosto.dy - r * 0.8)
      ..close();
    canvas.drawPath(franja, cabelo);

    // Bochechas.
    final bochecha = Paint()..color = const Color(0x55FF6B8B);
    canvas.drawOval(
      Rect.fromCenter(center: rosto.translate(-r * 0.55, r * 0.3), width: r * 0.4, height: r * 0.24),
      bochecha,
    );
    canvas.drawOval(
      Rect.fromCenter(center: rosto.translate(r * 0.55, r * 0.3), width: r * 0.4, height: r * 0.24),
      bochecha,
    );

    // Olhos.
    final olho = Paint()..color = const Color(0xFF1E1B3A);
    for (final lado in [-1, 1]) {
      final c = rosto.translate(lado * r * 0.36, r * 0.02);
      if (humor == Humor.piscando && lado == 1) {
        canvas.drawArc(
          Rect.fromCenter(center: c, width: r * 0.3, height: r * 0.22),
          pi,
          pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.07
            ..strokeCap = StrokeCap.round
            ..color = olho.color,
        );
        continue;
      }
      final alto = humor == Humor.uau ? r * 0.36 : r * 0.3;
      canvas.drawOval(Rect.fromCenter(center: c, width: r * 0.24, height: alto), olho);
      canvas.drawCircle(c.translate(r * 0.04, -r * 0.07), r * 0.055, Paint()..color = Colors.white);
      if (humor == Humor.triste) {
        canvas.drawLine(
          c.translate(-lado * r * 0.15, -r * 0.3),
          c.translate(lado * r * 0.1, -r * 0.22),
          Paint()
            ..strokeWidth = r * 0.06
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF7A3E1D),
        );
      }
    }

    // Boca.
    final boca = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.07
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF8A2B2B);
    final cb = rosto.translate(0, r * 0.42);
    switch (humor) {
      case Humor.feliz || Humor.piscando:
        canvas.drawArc(
          Rect.fromCenter(center: cb.translate(0, -r * 0.08), width: r * 0.55, height: r * 0.4),
          0.15,
          pi - 0.3,
          false,
          boca,
        );
      case Humor.uau:
        canvas.drawOval(
          Rect.fromCenter(center: cb, width: r * 0.26, height: r * 0.32),
          Paint()..color = const Color(0xFF8A2B2B),
        );
      case Humor.triste:
        canvas.drawArc(
          Rect.fromCenter(center: cb.translate(0, r * 0.1), width: r * 0.45, height: r * 0.3),
          pi + 0.3,
          pi - 0.6,
          false,
          boca,
        );
    }

    // Quepe de capitã.
    final topo = rosto.dy - r * 0.78;
    final copa = Path()
      ..moveTo(rosto.dx - r * 1.05, topo)
      ..quadraticBezierTo(rosto.dx - r * 1.2, topo - r * 0.75, rosto.dx, topo - r * 0.85)
      ..quadraticBezierTo(rosto.dx + r * 1.2, topo - r * 0.75, rosto.dx + r * 1.05, topo)
      ..close();
    canvas.drawPath(copa, Paint()..color = Colors.white);
    canvas.drawPath(
      copa,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = const Color(0xFFCBD5E1),
    );
    final faixa = RRect.fromRectAndRadius(
      Rect.fromLTRB(rosto.dx - r * 1.0, topo - r * 0.05, rosto.dx + r * 1.0, topo + r * 0.28),
      Radius.circular(r * 0.1),
    );
    canvas.drawRRect(faixa, Paint()..color = const Color(0xFF13285C));
    // Aba.
    canvas.drawArc(
      Rect.fromCenter(center: Offset(rosto.dx, topo + r * 0.28), width: r * 1.7, height: r * 0.45),
      0,
      pi,
      true,
      Paint()..color = const Color(0xFF0B1B40),
    );
    // Âncora dourada.
    final ouro = Paint()
      ..color = Cores.ouro
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.07
      ..strokeCap = StrokeCap.round;
    final a = Offset(rosto.dx, topo - r * 0.38);
    canvas.drawCircle(a.translate(0, -r * 0.2), r * 0.08, ouro);
    canvas.drawLine(a.translate(0, -r * 0.12), a.translate(0, r * 0.22), ouro);
    canvas.drawLine(a.translate(-r * 0.14, -r * 0.02), a.translate(r * 0.14, -r * 0.02), ouro);
    canvas.drawArc(
      Rect.fromCenter(center: a.translate(0, r * 0.08), width: r * 0.44, height: r * 0.3),
      0.2,
      pi - 0.4,
      false,
      ouro,
    );
  }

  @override
  bool shouldRepaint(_PintorMascote old) => old.humor != humor;
}

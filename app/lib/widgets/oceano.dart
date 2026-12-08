import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Fundo de oceano: degradê, raios de luz e ondas que balançam devagar no rodapé.
class FundoOceano extends StatefulWidget {
  const FundoOceano({super.key, required this.child, this.cores, this.ondas = true});

  final Widget child;
  final List<Color>? cores;
  final bool ondas;

  @override
  State<FundoOceano> createState() => _FundoOceanoState();
}

class _FundoOceanoState extends State<FundoOceano> with SingleTickerProviderStateMixin {
  late final _tempo = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

  @override
  void dispose() {
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = widget.cores ?? const [Cores.fundoEscuro, Cores.fundoMeio, Cores.fundoClaro];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cores),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _Ondas(_tempo, ondas: widget.ondas)),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Ondas extends CustomPainter {
  _Ondas(this.tempo, {required this.ondas}) : super(repaint: tempo);

  final Animation<double> tempo;
  final bool ondas;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tempo.value * 2 * pi;
    // Raios de luz vindos da superfície.
    final raio = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.10), Colors.white.withValues(alpha: 0)],
      ).createShader(Offset.zero & size);
    for (var i = 0; i < 4; i++) {
      final x = size.width * (0.12 + i * 0.27) + sin(t + i) * 12;
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + 40, 0)
        ..lineTo(x + 110 + i * 10, size.height * 0.75)
        ..lineTo(x + 30 + i * 10, size.height * 0.75)
        ..close();
      canvas.drawPath(path, raio);
    }
    // Bolhas subindo.
    final bolha = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.22);
    for (var i = 0; i < 9; i++) {
      final fase = (tempo.value + i / 9) % 1;
      final x = size.width * ((i * 37 % 100) / 100) + sin(t * 2 + i) * 6;
      final y = size.height * (1 - fase);
      canvas.drawCircle(Offset(x, y), 3 + (i % 3) * 2.0, bolha);
    }
    if (!ondas) return;
    // Ondas no rodapé.
    for (var camada = 0; camada < 3; camada++) {
      final altura = size.height - 30 - camada * 18.0;
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 8) {
        path.lineTo(x, altura + sin(x / 38 + t + camada * 1.7) * (6 + camada * 2));
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = Cores.turquesa.withValues(alpha: 0.10 + camada * 0.04));
    }
  }

  @override
  bool shouldRepaint(_Ondas old) => false;
}

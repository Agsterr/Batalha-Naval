import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../jogo/fases.dart';
import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/mascote.dart';
import '../widgets/oceano.dart';
import 'ajuda_tela.dart';
import 'loja_tela.dart';
import 'mapa_tela.dart';
import 'posicionar_tela.dart';

class InicioTela extends StatefulWidget {
  const InicioTela({super.key, required this.servicos});

  final Servicos servicos;

  @override
  State<InicioTela> createState() => _InicioTelaState();
}

class _InicioTelaState extends State<InicioTela> {
  Servicos get s => widget.servicos;

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(rota<void>(tela));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = s.progresso;
    final proxima = faseNumero(min(p.faseLiberada, todasAsFases.length));
    return Scaffold(
      body: FundoOceano(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  children: [
                    Selo(icone: Icons.star_rounded, valor: '${p.totalEstrelas}', cor: Cores.ouro),
                    const SizedBox(width: 8),
                    Selo(
                      icone: Icons.monetization_on_rounded,
                      valor: '${p.moedas}',
                      cor: const Color(0xFFF59E0B),
                      onTap: () => _abrir(LojaTela(servicos: s)),
                    ),
                    const Spacer(),
                    BotaoRedondo(
                      icone: p.vibrar ? Icons.vibration_rounded : Icons.mobile_off_rounded,
                      dica: p.vibrar ? 'Vibração ligada' : 'Vibração desligada',
                      onTap: () async {
                        await p.setVibrar(!p.vibrar);
                        if (!context.mounted) return;
                        setState(() {});
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(SnackBar(content: Text(p.vibrar ? 'Vibração ligada' : 'Vibração desligada')));
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    // No tablet tudo cresce junto (até 1,5x); no celular fica no tamanho normal.
                    final k = (c.maxWidth / 440).clamp(1.0, 1.5);
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: 440 * k),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  const _Logo(),
                                  SizedBox(height: min(220 * k, c.maxHeight * 0.3), child: const _RadarComMascote()),
                                  BotaoGrande(
                                    texto: 'JOGAR',
                                    subtitulo: p.faseLiberada > todasAsFases.length
                                        ? 'Todas as fases vencidas!'
                                        : 'Fase ${proxima.numero} · ${proxima.mar.nome}',
                                    icone: Icons.play_arrow_rounded,
                                    altura: 76 * k,
                                    tamanhoTexto: 34 * k,
                                    cores: BotaoGrande.verde,
                                    corTexto: const Color(0xFF053B22),
                                    onTap: () => _abrir(PosicionarTela(servicos: s, fase: proxima)),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: BotaoGrande(
                                          texto: 'Fases',
                                          icone: Icons.map_rounded,
                                          altura: 56 * k,
                                          tamanhoTexto: 21 * k,
                                          cores: BotaoGrande.azul,
                                          corTexto: Colors.white,
                                          onTap: () => _abrir(MapaTela(servicos: s)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: BotaoGrande(
                                          texto: 'Arsenal',
                                          icone: Icons.rocket_launch_rounded,
                                          altura: 56 * k,
                                          tamanhoTexto: 21 * k,
                                          cores: BotaoGrande.roxo,
                                          corTexto: Colors.white,
                                          onTap: () => _abrir(LojaTela(servicos: s)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  BotaoGrande(
                                    texto: 'Como jogar',
                                    icone: Icons.school_rounded,
                                    altura: 50 * k,
                                    tamanhoTexto: 20 * k,
                                    cores: BotaoGrande.rosa,
                                    corTexto: Colors.white,
                                    onTap: () => _abrir(AjudaTela(servicos: s)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              s.anuncios.banner(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "BATALHA NAVAL" em letras grossas com degradê e contorno, e o selo MAX.
class _Logo extends StatelessWidget {
  const _Logo();

  Widget _palavra(String texto, double tamanho, List<Color> cores) => Stack(
    children: [
      Text(
        texto,
        style: estilo(tamanho, altura: 1).copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = tamanho * 0.16
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF061736),
          shadows: const [Shadow(color: Color(0xAA000000), offset: Offset(0, 5), blurRadius: 6)],
        ),
      ),
      ShaderMask(
        shaderCallback: (r) =>
            LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cores).createShader(r),
        child: Text(texto, style: estilo(tamanho, altura: 1)),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => FittedBox(
    child: Column(
      children: [
        _palavra('BATALHA', 54, const [Colors.white, Color(0xFFBDE7FF)]),
        Stack(
          clipBehavior: Clip.none,
          children: [
            _palavra('NAVAL', 64, const [Cores.ouro, Color(0xFFFF8A1C)]),
            Positioned(
              right: -34,
              top: -10,
              child: Transform.rotate(
                angle: 0.25,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Cores.rosa, Cores.fogo]),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 6, offset: Offset(0, 3))],
                  ),
                  child: Text('MAX', style: estilo(22)),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Tela de radar girando com a Capitã Marina no meio e "bips" de navios.
class _RadarComMascote extends StatefulWidget {
  const _RadarComMascote();

  @override
  State<_RadarComMascote> createState() => _RadarComMascoteState();
}

class _RadarComMascoteState extends State<_RadarComMascote> with SingleTickerProviderStateMixin {
  late final _giro = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final lado = min(c.maxWidth, c.maxHeight);
      return Center(
        child: SizedBox.square(
          dimension: lado,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: CustomPaint(painter: _Radar(_giro))),
              Mascote(tamanho: lado * 0.58, humor: Humor.piscando),
            ],
          ),
        ),
      );
    },
  );
}

class _Radar extends CustomPainter {
  _Radar(this.giro) : super(repaint: giro);
  final Animation<double> giro;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [Cores.turquesa.withValues(alpha: 0.25), const Color(0xFF06315E).withValues(alpha: 0.6)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final linha = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Cores.turquesa.withValues(alpha: 0.45);
    for (final f in [0.35, 0.68, 1.0]) {
      canvas.drawCircle(c, r * f - 1, linha);
    }
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), linha);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), linha);
    final ang = giro.value * 2 * pi;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 2),
      ang - 0.9,
      0.9,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: ang - 0.9,
          endAngle: ang,
          colors: [Cores.turquesa.withValues(alpha: 0), Cores.turquesa.withValues(alpha: 0.55)],
          transform: GradientRotation(0),
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Bips: brilham quando o feixe passa.
    for (final (a, d) in [(0.7, 0.8), (2.4, 0.55), (4.1, 0.86), (5.3, 0.45)]) {
      final atraso = ((ang - a) % (2 * pi)) / (2 * pi);
      final brilho = (1 - atraso * 3).clamp(0.15, 1.0);
      canvas.drawCircle(
        c + Offset(cos(a) * r * d, sin(a) * r * d),
        5,
        Paint()..color = Cores.fogo.withValues(alpha: brilho),
      );
    }
  }

  @override
  bool shouldRepaint(_Radar old) => false;
}

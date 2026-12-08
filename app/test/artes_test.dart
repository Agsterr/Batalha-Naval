import 'dart:math';

import 'package:batalha_naval/jogo/fases.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/servicos/servicos.dart';
import 'package:batalha_naval/tema.dart';
import 'package:batalha_naval/telas/batalha_tela.dart';
import 'package:batalha_naval/telas/inicio_tela.dart';
import 'package:batalha_naval/telas/loja_tela.dart';
import 'package:batalha_naval/telas/mapa_tela.dart';
import 'package:batalha_naval/telas/posicionar_tela.dart';
import 'package:batalha_naval/widgets/grade.dart';
import 'package:batalha_naval/widgets/mascote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'suporte/capturas.dart';
import 'telas_test.dart' show partidaDeExemplo, progressoDeExemplo, vencer;

/// Ícone, imagem de destaque e as imagens de telefone da ficha da Play Store.
/// Gere com: flutter test test/artes_test.dart --dart-define=CAPTURAS=true
void main() {
  setUpAll(carregarFontes);

  Future<void> arte(WidgetTester tester, Size tamanho, Widget w, String nome, String pasta) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = tamanho;
    addTearDown(tester.view.reset);
    final s = await servicosDeTeste(valores: progressoDeExemplo, anuncios: AnunciosFalsos(mostrarBanner: false));
    await tester.pumpWidget(appDeTeste(s, tela: w));
    await esperar(tester, 1200);
    await capturar(tester, nome, pasta: pasta);
  }

  testWidgets('ícone 512', (tester) async {
    await arte(tester, const Size(512, 512), const Icone(), 'icone-512', '../docs/artes');
  });

  testWidgets('ícone adaptativo (só a frente, fundo transparente)', (tester) async {
    await arte(tester, const Size(432, 432), const Icone(fundo: false), 'icone-adaptativo-frente', '../docs/artes');
  });

  testWidgets('destaque 1024x500', (tester) async {
    await arte(tester, const Size(1024, 500), const _Destaque(), 'destaque-1024x500', '../docs/artes');
  });

  group('imagens de telefone (1080x1920)', () {
    Future<void> vitrine(WidgetTester tester, String nome, String titulo, Widget Function(Servicos) tela) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1080, 1920);
      addTearDown(tester.view.reset);
      final s = await servicosDeTeste(valores: progressoDeExemplo, anuncios: AnunciosFalsos(mostrarBanner: false));
      await tester.pumpWidget(
        appDeTeste(
          s,
          tela: _Vitrine(titulo: titulo, tela: tela(s)),
        ),
      );
      await esperar(tester, 1500);
      await capturar(tester, nome, pasta: '../docs/play-store');
    }

    testWidgets('1 batalha', (tester) async {
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      await vitrine(
        tester,
        '1-batalha',
        'Afunde a frota inimiga!',
        (s) => BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p),
      );
    });

    testWidgets('2 fases', (tester) async {
      await vitrine(tester, '2-fases', '40 fases em 4 mares', (s) => MapaTela(servicos: s));
    });

    testWidgets('3 frota', (tester) async {
      await vitrine(tester, '3-frota', 'Arrume a sua frota', (s) => PosicionarTela(servicos: s, fase: faseNumero(9)));
    });

    testWidgets('4 vitória', (tester) async {
      final f = faseNumero(12);
      final p = partidaDeExemplo(f);
      vencer(p);
      await vitrine(
        tester,
        '4-vitoria',
        'Ganhe estrelas e moedas',
        (s) => BatalhaTela(servicos: s, fase: f, minha: p.minha, partida: p),
      );
    });

    testWidgets('5 arsenal', (tester) async {
      await vitrine(tester, '5-arsenal', 'Radar e Bomba', (s) => LojaTela(servicos: s));
    });

    testWidgets('6 início', (tester) async {
      await vitrine(tester, '6-inicio', 'Aprenda jogando', (s) => InicioTela(servicos: s));
    });
  });
}

/// Ícone do app: mira dourada sobre o mar, navio e explosão.
class Icone extends StatelessWidget {
  const Icone({super.key, this.fundo = true});
  final bool fundo;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PintorIcone(fundo), size: Size.infinite);
}

class _PintorIcone extends CustomPainter {
  _PintorIcone(this.fundo);
  final bool fundo;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    if (fundo) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -0.2),
            radius: 0.9,
            colors: [Color(0xFF2A9BF0), Color(0xFF0B3170), Color(0xFF061736)],
            stops: [0, 0.6, 1],
          ).createShader(Offset.zero & size),
      );
    }
    // No adaptativo, o conteúdo fica no círculo central (o Android corta as bordas).
    final k = fundo ? 1.0 : 0.62;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    canvas.translate(-c.dx, -c.dy);
    final ouro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.035
      ..color = Cores.ouro;
    canvas.drawCircle(c, s * 0.38, ouro);
    canvas.drawCircle(c, s * 0.24, ouro..strokeWidth = s * 0.025);
    for (final d in [const Offset(1, 0), const Offset(-1, 0), const Offset(0, 1), const Offset(0, -1)]) {
      canvas.drawLine(c + d * s * 0.3, c + d * s * 0.47, ouro..strokeWidth = s * 0.035);
    }
    pintarNavio(
      canvas,
      TipoNavio.encouracado,
      Rect.fromCenter(center: c.translate(0, s * 0.02), width: s * 0.62, height: s * 0.16),
      true,
    );
    // Explosão no navio.
    final e = c.translate(s * 0.1, -s * 0.03);
    final estrela = Path();
    for (var i = 0; i < 20; i++) {
      final ang = i * pi / 10;
      final d = i.isEven ? s * 0.15 : s * 0.075;
      final p = e + Offset(cos(ang) * d, sin(ang) * d);
      i == 0 ? estrela.moveTo(p.dx, p.dy) : estrela.lineTo(p.dx, p.dy);
    }
    estrela.close();
    canvas.drawPath(estrela, Paint()..color = Cores.fogo);
    canvas.drawCircle(e, s * 0.06, Paint()..color = Cores.fogoClaro);
    canvas.drawCircle(e, s * 0.03, Paint()..color = const Color(0xFFFFF3B0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorIcone old) => false;
}

class _Destaque extends StatelessWidget {
  const _Destaque();

  @override
  Widget build(BuildContext context) {
    final t = Tabuleiro(6, [
      Navio(TipoNavio.portaAvioes, const Pos(0, 1)),
      Navio(TipoNavio.submarino, const Pos(4, 3), horizontal: false),
    ]);
    for (final p in [const Pos(1, 1), const Pos(2, 1), const Pos(4, 4), const Pos(1, 4), const Pos(3, 5)]) {
      t.atirar(p);
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Cores.fundoEscuro, Cores.fundoMeio, Color(0xFF1371C9)]),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            const SizedBox(width: 40),
            const Mascote(tamanho: 220, humor: Humor.piscando),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('BATALHA', style: estilo(70, altura: 1).copyWith(shadows: sombraTexto)),
                  Text(
                    'NAVAL MAX',
                    style: estilo(70, cor: Cores.ouro, altura: 1).copyWith(shadows: sombraTexto),
                  ),
                  const SizedBox(height: 10),
                  Text('40 fases · Radar · Bomba', style: estilo(28, cor: Cores.turquesa)),
                ],
              ),
            ),
            SizedBox.square(dimension: 330, child: GradeWidget(tabuleiro: t, mostrarNavios: true)),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

/// Título grande em cima e a tela real do jogo num "celular".
class _Vitrine extends StatelessWidget {
  const _Vitrine({required this.titulo, required this.tela});
  final String titulo;
  final Widget tela;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF9F43), Color(0xFFFF4F8B), Color(0xFF7A3CF0)],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 70),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 50),
            child: Text(
              titulo,
              textAlign: TextAlign.center,
              style: estilo(84, altura: 1.05).copyWith(shadows: sombraTexto),
            ),
          ),
          const SizedBox(height: 50),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 110),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(70)),
                boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 40)],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(56)),
                // A tela é desenhada como num celular de 390 dp e ampliada.
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: 390,
                    height: 390 * 1.95,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(size: const Size(390, 390 * 1.95)),
                      child: tela,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

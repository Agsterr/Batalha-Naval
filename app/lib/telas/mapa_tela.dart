import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../jogo/fases.dart';
import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/cabecalho.dart';
import '../widgets/oceano.dart';
import 'posicionar_tela.dart';

class MapaTela extends StatefulWidget {
  const MapaTela({super.key, required this.servicos});

  final Servicos servicos;

  @override
  State<MapaTela> createState() => _MapaTelaState();
}

class _MapaTelaState extends State<MapaTela> {
  final _atual = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _atual.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: 0.5);
    });
  }

  Future<void> _jogar(Fase fase) async {
    await Navigator.of(context).push(rota<void>(PosicionarTela(servicos: widget.servicos, fase: fase)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.servicos.progresso;
    return Scaffold(
      body: FundoOceano(
        ondas: false,
        child: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                titulo: 'Fases',
                subtitulo: '${p.totalEstrelas} de ${todasAsFases.length * 3} estrelas',
                direita: Selo(icone: Icons.monetization_on_rounded, valor: '${p.moedas}', cor: const Color(0xFFF59E0B)),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(children: [for (final mar in Mar.values) _secao(mar)]),
                    ),
                  ),
                ),
              ),
              widget.servicos.anuncios.banner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secao(Mar mar) {
    final p = widget.servicos.progresso;
    final fases = todasAsFases.where((f) => f.mar == mar).toList();
    final estrelas = fases.fold(0, (s, f) => s + p.estrelas(f.numero));
    final liberado = fases.first.numero <= p.faseLiberada;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 18, 14, 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: liberado ? mar.degrade : BotaoGrande.cinza),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 5))],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
                child: Icon(liberado ? mar.icone : Icons.lock_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mar.nome, style: estilo(22).copyWith(shadows: sombraTexto)),
                    Text(
                      mar.resumo,
                      style: estilo(14, peso: FontWeight.w500).copyWith(shadows: sombraTexto),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.star_rounded, color: Cores.ouro, size: 22),
              Text('$estrelas/${fases.length * 3}', style: estilo(16).copyWith(shadows: sombraTexto)),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final largura = c.maxWidth;
            const passo = 92.0;
            final posicoes = [
              for (var i = 0; i < fases.length; i++)
                Offset(largura / 2 + sin(i * 1.05) * largura * 0.27, 50 + i * passo),
            ];
            return SizedBox(
              height: 50 + fases.length * passo,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _Caminho(posicoes))),
                  for (var i = 0; i < fases.length; i++)
                    Positioned(
                      left: posicoes[i].dx - 60,
                      top: posicoes[i].dy - 40,
                      width: 120,
                      child: _No(
                        key: fases[i].numero == p.faseLiberada ? _atual : null,
                        fase: fases[i],
                        estrelas: p.estrelas(fases[i].numero),
                        liberada: fases[i].numero <= p.faseLiberada,
                        atual: fases[i].numero == p.faseLiberada,
                        onTap: () => _jogar(fases[i]),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Caminho extends CustomPainter {
  _Caminho(this.pontos);
  final List<Offset> pontos;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(pontos.first.dx, pontos.first.dy);
    for (var i = 1; i < pontos.length; i++) {
      final a = pontos[i - 1];
      final b = pontos[i];
      path.cubicTo(a.dx, (a.dy + b.dy) / 2, b.dx, (a.dy + b.dy) / 2, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x33000000),
    );
    // Tracejado branco por cima.
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 22) {
        canvas.drawPath(
          m.extractPath(d, d + 11),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: 0.55),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Caminho old) => old.pontos != pontos;
}

class _No extends StatelessWidget {
  const _No({
    super.key,
    required this.fase,
    required this.estrelas,
    required this.liberada,
    required this.atual,
    required this.onTap,
  });

  final Fase fase;
  final int estrelas;
  final bool liberada;
  final bool atual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tamanho = fase.chefe ? 74.0 : (atual ? 68.0 : 60.0);
    final cores = liberada ? fase.mar.degrade : BotaoGrande.cinza;
    return Semantics(
      button: liberada,
      label: liberada ? 'Fase ${fase.numero}, $estrelas estrelas' : 'Fase ${fase.numero} bloqueada',
      child: GestureDetector(
        onTap: liberada ? onTap : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (atual)
                  Container(
                    width: tamanho + 16,
                    height: tamanho + 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Cores.ouro.withValues(alpha: 0.3),
                      border: Border.all(color: Cores.ouro, width: 3),
                    ),
                  ),
                Container(
                  width: tamanho,
                  height: tamanho,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cores),
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 8, offset: Offset(0, 4))],
                  ),
                  alignment: Alignment.center,
                  child: liberada
                      ? Text('${fase.numero}', style: estilo(fase.chefe ? 28 : 25).copyWith(shadows: sombraTexto))
                      : const Icon(Icons.lock_rounded, color: Colors.white70, size: 26),
                ),
                if (fase.chefe)
                  const Positioned(
                    top: -20,
                    child: Icon(Icons.workspace_premium_rounded, color: Cores.ouro, size: 32, shadows: sombraTexto),
                  ),
                if (fase.tirosMax != null)
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Cores.fogo, shape: BoxShape.circle),
                      child: const Icon(Icons.gps_fixed_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                if (atual)
                  Positioned(
                    bottom: -14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: BoxDecoration(color: Cores.ouro, borderRadius: BorderRadius.circular(8)),
                      child: Text('JOGAR', style: estilo(13, cor: const Color(0xFF4A2300))),
                    ),
                  ),
              ],
            ),
            SizedBox(height: atual ? 16 : 4),
            if (liberada && !atual)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: i < estrelas ? Cores.ouro : Colors.white.withValues(alpha: 0.25),
                      shadows: sombraTexto,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

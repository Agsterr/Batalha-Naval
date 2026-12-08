import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Botão "de bala": degradê, borda clara e um degrau embaixo que afunda ao tocar.
class BotaoGrande extends StatefulWidget {
  const BotaoGrande({
    super.key,
    required this.texto,
    required this.onTap,
    this.icone,
    this.cores = const [Color(0xFFFFD84D), Color(0xFFFF9F1C)],
    this.corTexto = const Color(0xFF4A2300),
    this.subtitulo,
    this.altura = 64,
    this.tamanhoTexto = 26,
    this.selo,
  });

  final String texto;
  final String? subtitulo;
  final IconData? icone;
  final VoidCallback? onTap;
  final List<Color> cores;
  final Color corTexto;
  final double altura;
  final double tamanhoTexto;

  /// Etiqueta pequena no canto (ex.: ícone de anúncio).
  final Widget? selo;

  static const verde = [Color(0xFF5BF08F), Color(0xFF14B86A)];
  static const azul = [Color(0xFF4FD8FF), Color(0xFF1C7CF0)];
  static const roxo = [Color(0xFFC08BFF), Color(0xFF7A3CF0)];
  static const rosa = [Color(0xFFFF8FB1), Color(0xFFF0386B)];
  static const cinza = [Color(0xFF6B7FA8), Color(0xFF3D4F78)];

  @override
  State<BotaoGrande> createState() => _BotaoGrandeState();
}

class _BotaoGrandeState extends State<BotaoGrande> {
  bool _apertado = false;

  @override
  Widget build(BuildContext context) {
    final ativo = widget.onTap != null;
    final cores = ativo ? widget.cores : BotaoGrande.cinza;
    final escura = Color.lerp(cores.last, Colors.black, 0.35)!;
    const degrau = 6.0;
    final desce = _apertado ? degrau - 2 : 0.0;
    return Semantics(
      button: true,
      label: widget.texto,
      child: GestureDetector(
        onTapDown: ativo ? (_) => setState(() => _apertado = true) : null,
        onTapCancel: () => setState(() => _apertado = false),
        onTapUp: ativo
            ? (_) {
                setState(() => _apertado = false);
                HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.altura + degrau),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: degrau,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: escura,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 6))],
                  ),
                ),
              ),
              AnimatedPadding(
                duration: const Duration(milliseconds: 60),
                padding: EdgeInsets.only(top: desce, bottom: degrau - desce),
                child: Container(
                  // Ocupa a largura toda que o pai der: assim o degrau escuro fica exatamente embaixo.
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: widget.altura),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cores),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Brilho na metade de cima.
                      Positioned(
                        top: 0,
                        left: 6,
                        right: 6,
                        child: Container(
                          height: widget.altura * 0.28,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                      ),
                      // Texto longo diminui em vez de quebrar no meio da palavra.
                      FittedBox(fit: BoxFit.scaleDown, child: _conteudo(ativo)),
                    ],
                  ),
                ),
              ),
              if (widget.selo != null) Positioned(top: -8, right: -6, child: widget.selo!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conteudo(bool ativo) {
    final cor = ativo ? widget.corTexto : Colors.white70;
    final titulo = Text(
      widget.texto,
      textAlign: TextAlign.center,
      style: estilo(widget.tamanhoTexto, cor: cor, altura: 1.05),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.icone != null) ...[
          Icon(widget.icone, color: cor, size: widget.tamanhoTexto * 1.15),
          const SizedBox(width: 10),
        ],
        // Dentro de um FittedBox: sem Flexible (a largura é livre e o FittedBox encolhe tudo junto).
        if (widget.subtitulo == null)
          titulo
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              titulo,
              Text(
                widget.subtitulo!,
                textAlign: TextAlign.center,
                style: estilo(widget.tamanhoTexto * 0.55, cor: cor.withValues(alpha: 0.85), peso: FontWeight.w500),
              ),
            ],
          ),
      ],
    );
  }
}

/// Selo "ver anúncio" para os botões que dão prêmio.
class SeloAnuncio extends StatelessWidget {
  const SeloAnuncio({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: Cores.rosa,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white, width: 1.5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_circle_fill_rounded, size: 14, color: Colors.white),
        const SizedBox(width: 3),
        Text('Anúncio', style: estilo(11)),
      ],
    ),
  );
}

/// Contador redondo (moedas, estrelas, poderes).
class Selo extends StatelessWidget {
  const Selo({super.key, required this.icone, required this.valor, this.cor = Cores.ouro, this.onTap});

  final IconData icone;
  final String valor;
  final Color cor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
      decoration: BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: cor.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
            child: Icon(icone, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 6),
          Text(valor, style: estilo(17)),
        ],
      ),
    ),
  );
}

/// Botão redondo pequeno (voltar, ajuda, som).
class BotaoRedondo extends StatelessWidget {
  const BotaoRedondo({super.key, required this.icone, required this.onTap, this.dica});

  final IconData icone;
  final VoidCallback onTap;
  final String? dica;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: dica,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x55000000),
          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
        ),
        child: Icon(icone, color: Colors.white, size: 26),
      ),
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../servicos/progresso.dart';
import '../tema.dart';
import 'botoes.dart';
import 'mascote.dart';

/// Dica do tutorial: escurece a tela, ilumina o [alvo] e a Capitã Marina explica.
///
/// Mostra só uma vez por [id] (guardado no [Progresso]). Devolve quando o jogador toca em "Entendi".
Future<void> mostrarDica(
  BuildContext context, {
  required Progresso progresso,
  required String id,
  required String titulo,
  required String texto,
  GlobalKey? alvo,
  Humor humor = Humor.feliz,
  String botao = 'Entendi!',
}) async {
  if (progresso.viuDica(id)) return;
  await progresso.marcarDica(id);
  if (!context.mounted) return;
  Rect? buraco;
  final caixa = alvo?.currentContext?.findRenderObject() as RenderBox?;
  if (caixa != null && caixa.hasSize) {
    buraco = caixa.localToGlobal(Offset.zero) & caixa.size;
  }
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, _, _) => _Dica(buraco: buraco, titulo: titulo, texto: texto, humor: humor, botao: botao),
    transitionBuilder: (context, anim, _, filho) => FadeTransition(opacity: anim, child: filho),
  );
}

class _Dica extends StatelessWidget {
  const _Dica({
    required this.buraco,
    required this.titulo,
    required this.texto,
    required this.humor,
    required this.botao,
  });

  final Rect? buraco;
  final String titulo;
  final String texto;
  final Humor humor;
  final String botao;

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final margens = MediaQuery.paddingOf(context);
    final b = buraco;
    final balao = _Balao(titulo: titulo, texto: texto, humor: humor, botao: botao);
    // Altura que um balão de dica precisa para caber inteiro (com o botão).
    final minimo = 250.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6);
    Widget posicionado;
    if (b == null) {
      posicionado = Positioned.fill(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: balao),
          ),
        ),
      );
    } else {
      // O balão vai para o lado (em cima ou embaixo do alvo) que tem mais espaço livre.
      final acima = b.top - margens.top - 14;
      final abaixo = tela.height - b.bottom - margens.bottom - 14;
      final embaixo = abaixo >= acima;
      final espaco = embaixo ? abaixo : acima;
      final cabe = espaco >= minimo;
      posicionado = Positioned(
        left: 14,
        right: 14,
        // Sem espaço suficiente, encosta na borda da tela (cobre só um pedaço do alvo).
        top: embaixo ? (cabe ? b.bottom + 10 : null) : (cabe ? null : margens.top + 10),
        bottom: embaixo ? (cabe ? null : margens.bottom + 10) : (cabe ? tela.height - b.top + 10 : null),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: cabe ? espaco : tela.height * 0.6),
          child: SingleChildScrollView(child: Center(child: balao)),
        ),
      );
    }
    // Material transparente: sem ele o Flutter sublinha os textos de amarelo.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _Sombra(b))),
          posicionado,
        ],
      ),
    );
  }
}

class _Balao extends StatelessWidget {
  const _Balao({required this.titulo, required this.texto, required this.humor, required this.botao});

  final String titulo;
  final String texto;
  final Humor humor;
  final String botao;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 460),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1B4C9C), Color(0xFF0F2E6B)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Cores.turquesa, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Mascote(tamanho: 70, humor: humor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: estilo(22, cor: Cores.ouro)),
                    const SizedBox(height: 4),
                    Text(texto, style: estilo(17, peso: FontWeight.w500, altura: 1.25)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: BotaoGrande(
              texto: botao,
              altura: 46,
              tamanhoTexto: 20,
              cores: BotaoGrande.verde,
              corTexto: const Color(0xFF053B22),
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Sombra extends CustomPainter {
  _Sombra(this.buraco);
  final Rect? buraco;

  @override
  void paint(Canvas canvas, Size size) {
    final tudo = Path()..addRect(Offset.zero & size);
    final b = buraco;
    if (b == null) {
      canvas.drawPath(tudo, Paint()..color = const Color(0xB3000814));
      return;
    }
    final furo = Path()..addRRect(RRect.fromRectAndRadius(b.inflate(8), const Radius.circular(18)));
    canvas.drawPath(Path.combine(PathOperation.difference, tudo, furo), Paint()..color = const Color(0xB3000814));
    canvas.drawRRect(
      RRect.fromRectAndRadius(b.inflate(8), const Radius.circular(18)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Cores.ouro,
    );
  }

  @override
  bool shouldRepaint(_Sombra old) => old.buraco != buraco;
}

import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'botoes.dart';

/// Barra de cima das telas: voltar, título e um selo à direita.
class Cabecalho extends StatelessWidget {
  const Cabecalho({super.key, required this.titulo, this.subtitulo, this.direita, this.onVoltar});

  final String titulo;
  final String? subtitulo;
  final Widget? direita;
  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: Row(
      children: [
        BotaoRedondo(
          icone: Icons.arrow_back_rounded,
          dica: 'Voltar',
          onTap: onVoltar ?? () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: estilo(24).copyWith(shadows: sombraTexto),
              ),
              if (subtitulo != null)
                Text(
                  subtitulo!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo(14, cor: Cores.textoSuave, peso: FontWeight.w500),
                ),
            ],
          ),
        ),
        ?direita,
      ],
    ),
  );
}

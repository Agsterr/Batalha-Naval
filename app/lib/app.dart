import 'package:material_ui/material_ui.dart';

import 'servicos/servicos.dart';
import 'tema.dart';
import 'telas/inicio_tela.dart';

class BatalhaApp extends StatelessWidget {
  const BatalhaApp({super.key, required this.servicos});

  final Servicos servicos;

  static final tema = criarTema();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Batalha Naval Max',
    debugShowCheckedModeBanner: false,
    theme: tema,
    home: InicioTela(servicos: servicos),
  );
}

/// Transição entre telas: desliza e aparece.
Route<T> rota<T>(Widget tela) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 320),
  pageBuilder: (_, _, _) => tela,
  transitionsBuilder: (_, anim, _, filho) {
    final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curva,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curva),
        child: filho,
      ),
    );
  },
);

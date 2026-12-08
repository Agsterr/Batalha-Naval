import 'package:material_ui/material_ui.dart';

import 'jogo/fases.dart';

/// Cores do jogo: oceano profundo, turquesa, fogo e ouro.
abstract final class Cores {
  static const fundoEscuro = Color(0xFF061736);
  static const fundoMeio = Color(0xFF0B3170);
  static const fundoClaro = Color(0xFF1263B8);
  static const turquesa = Color(0xFF1FD3E6);
  static const aguaCasa = Color(0xFF2A7BD6);
  static const aguaCasaClara = Color(0xFF3B95EC);
  static const fogo = Color(0xFFFF5A36);
  static const fogoClaro = Color(0xFFFFB23F);
  static const ouro = Color(0xFFFFCC33);
  static const menta = Color(0xFF2EE6A6);
  static const rosa = Color(0xFFFF4F8B);
  static const roxo = Color(0xFF8B5CF6);
  static const painel = Color(0xFF0E2A5C);
  static const painelClaro = Color(0xFF173D7E);
  static const texto = Colors.white;
  static const textoSuave = Color(0xFFB7CCF2);
}

/// Cada mar tem a sua cara no mapa e no fundo da batalha.
extension CoresDoMar on Mar {
  List<Color> get degrade => switch (this) {
    Mar.baia => const [Color(0xFF0EA5E9), Color(0xFF14C9C9)],
    Mar.coral => const [Color(0xFFFF6B8B), Color(0xFFFF9F43)],
    Mar.tempestade => const [Color(0xFF7C3AED), Color(0xFF3B2A9E)],
    Mar.artico => const [Color(0xFF7DD3FC), Color(0xFF3B82F6)],
  };

  /// Fundo da batalha: escuro, puxado para a cor do mar.
  List<Color> get fundo => switch (this) {
    Mar.baia => const [Color(0xFF062A52), Color(0xFF0B4F8A), Color(0xFF0C7BA8)],
    Mar.coral => const [Color(0xFF2A0F45), Color(0xFF6B1E5C), Color(0xFFB3405A)],
    Mar.tempestade => const [Color(0xFF0D0A2B), Color(0xFF2A1F6B), Color(0xFF4B2FA0)],
    Mar.artico => const [Color(0xFF06223F), Color(0xFF145C8F), Color(0xFF4FA8D8)],
  };

  IconData get icone => switch (this) {
    Mar.baia => Icons.wb_sunny_rounded,
    Mar.coral => Icons.spa_rounded,
    Mar.tempestade => Icons.thunderstorm_rounded,
    Mar.artico => Icons.ac_unit_rounded,
  };
}

const fonte = 'Fredoka';

TextStyle estilo(double tamanho, {Color cor = Cores.texto, FontWeight peso = FontWeight.w700, double? altura}) =>
    TextStyle(fontFamily: fonte, fontSize: tamanho, color: cor, fontWeight: peso, height: altura);

/// Sombra de texto que deixa o branco legível em cima de qualquer cor.
const sombraTexto = [Shadow(color: Color(0x99000000), offset: Offset(0, 2), blurRadius: 4)];

ThemeData criarTema() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  fontFamily: fonte,
  scaffoldBackgroundColor: Cores.fundoEscuro,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Cores.turquesa,
    brightness: Brightness.dark,
    primary: Cores.turquesa,
    secondary: Cores.ouro,
  ),
  dialogTheme: const DialogThemeData(backgroundColor: Cores.painel),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: Cores.painelClaro,
    contentTextStyle: estilo(16, peso: FontWeight.w500),
    behavior: SnackBarBehavior.floating,
  ),
);

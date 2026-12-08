import 'package:material_ui/material_ui.dart';

import '../jogo/tabuleiro.dart';
import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/cabecalho.dart';
import '../widgets/grade.dart';
import '../widgets/mascote.dart';
import '../widgets/oceano.dart';

/// Como jogar: uma página por regra, com exemplo desenhado.
class AjudaTela extends StatefulWidget {
  const AjudaTela({super.key, required this.servicos, this.paginaInicial = 0});

  final Servicos servicos;
  final int paginaInicial;

  @override
  State<AjudaTela> createState() => _AjudaTelaState();
}

class _Pagina {
  const _Pagina(this.titulo, this.texto, this.exemplo);
  final String titulo;
  final String texto;
  final Widget Function() exemplo;
}

class _AjudaTelaState extends State<AjudaTela> {
  late final _paginas = PageController(initialPage: widget.paginaInicial);
  late int _atual = widget.paginaInicial;

  static Tabuleiro _exemploFrota() => Tabuleiro(6, [
    Navio(TipoNavio.fragata, const Pos(0, 0)),
    Navio(TipoNavio.lancha, const Pos(4, 1), horizontal: false),
    Navio(TipoNavio.submarino, const Pos(1, 4)),
  ]);

  static Tabuleiro _exemploTiros() {
    final t = Tabuleiro(6, [
      Navio(TipoNavio.fragata, const Pos(1, 1)),
      Navio(TipoNavio.lancha, const Pos(4, 3), horizontal: false),
    ]);
    t.atirar(const Pos(1, 1));
    t.atirar(const Pos(2, 1));
    t.atirar(const Pos(3, 1));
    t.atirar(const Pos(4, 3));
    t.atirar(const Pos(0, 5));
    t.atirar(const Pos(5, 5));
    return t;
  }

  static Tabuleiro _exemploCaca() {
    final t = Tabuleiro(6, [Navio(TipoNavio.encouracado, const Pos(1, 2))]);
    t.atirar(const Pos(2, 2));
    t.atirar(const Pos(2, 1));
    t.atirar(const Pos(3, 2));
    return t;
  }

  late final _lista = <_Pagina>[
    _Pagina(
      'Posicione sua frota',
      'Antes de cada batalha, arrume os seus navios na grade. Toque num navio e depois onde quer colocá-lo. '
          'Os navios nunca encostam um no outro, nem na diagonal.',
      () => GradeWidget(tabuleiro: _exemploFrota(), mostrarNavios: true, rotulos: true),
    ),
    _Pagina(
      'Atire no mar inimigo',
      'Os navios do inimigo estão escondidos. Toque num quadrado para atirar. '
          'O círculo branco é água; a explosão é um acerto. Ao afundar, o navio aparece e a água em volta '
          'ganha um pontinho: ali não tem nada.',
      () => GradeWidget(tabuleiro: _exemploTiros(), rotulos: true, ultimoTiro: const Pos(4, 3)),
    ),
    _Pagina(
      'Acertou? Atire de novo!',
      'Quem acerta joga outra vez. Achou um navio? Atire nos vizinhos até descobrir se ele está deitado ou em pé, '
          'e siga a linha até afundar.',
      () => GradeWidget(tabuleiro: _exemploCaca(), rotulos: true, mira: {const Pos(1, 2), const Pos(4, 2)}),
    ),
    _Pagina(
      'Poderes: Radar e Bomba',
      'O Radar mostra os navios num quadrado de 3×3 sem gastar a sua vez. A Bomba atinge 5 quadrados em cruz. '
          'Ganhe poderes no Arsenal, com moedas ou assistindo a um anúncio.',
      () => const _ExemploPoderes(),
    ),
    _Pagina(
      'Estrelas, munição e chefes',
      'Quanto melhor a pontaria, mais estrelas (até 3) e moedas. Fases com a mira vermelha têm munição contada. '
          'No fim de cada mar, um chefe com um navio a mais espera por você!',
      () => const _ExemploEstrelas(),
    ),
  ];

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ultima = _atual == _lista.length - 1;
    return Scaffold(
      body: FundoOceano(
        child: SafeArea(
          child: Column(
            children: [
              Cabecalho(titulo: 'Como jogar', subtitulo: 'Passo ${_atual + 1} de ${_lista.length}'),
              Expanded(
                child: PageView.builder(
                  controller: _paginas,
                  itemCount: _lista.length,
                  onPageChanged: (i) => setState(() => _atual = i),
                  itemBuilder: (context, i) => _pagina(_lista[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _lista.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(4),
                      width: i == _atual ? 26 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: i == _atual ? Cores.ouro : Colors.white38,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                ],
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  child: ultima
                      ? Row(
                          children: [
                            Expanded(
                              child: BotaoGrande(
                                texto: 'Rever tutorial',
                                icone: Icons.replay_rounded,
                                altura: 52,
                                tamanhoTexto: 18,
                                cores: BotaoGrande.azul,
                                corTexto: Colors.white,
                                onTap: () async {
                                  await widget.servicos.progresso.esquecerDicas();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('As dicas da Capitã Marina vão aparecer de novo.')),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: BotaoGrande(
                                texto: 'Jogar!',
                                icone: Icons.play_arrow_rounded,
                                altura: 52,
                                tamanhoTexto: 22,
                                cores: BotaoGrande.verde,
                                corTexto: const Color(0xFF053B22),
                                onTap: () => Navigator.of(context).pop(),
                              ),
                            ),
                          ],
                        )
                      : BotaoGrande(
                          texto: 'Próximo',
                          icone: Icons.arrow_forward_rounded,
                          altura: 52,
                          tamanhoTexto: 22,
                          cores: BotaoGrande.verde,
                          corTexto: const Color(0xFF053B22),
                          onTap: () => _paginas.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagina(_Pagina p) => LayoutBuilder(
    builder: (context, c) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              SizedBox.square(dimension: (c.maxHeight * 0.5).clamp(160, 340), child: p.exemplo()),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Mascote(tamanho: 62),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.titulo, style: estilo(24, cor: Cores.ouro)),
                        const SizedBox(height: 4),
                        Text(p.texto, style: estilo(17, peso: FontWeight.w500, altura: 1.3)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ExemploPoderes extends StatelessWidget {
  const _ExemploPoderes();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (icone, nome, cores) in [
        (Icons.radar_rounded, 'Radar\n3×3', BotaoGrande.verde),
        (Icons.brightness_7_rounded, 'Bomba\nem cruz', const [Color(0xFFFF8A4C), Color(0xFFE8361C)]),
      ])
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cores),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, size: 72, color: Colors.white, shadows: sombraTexto),
                Text(
                  nome,
                  textAlign: TextAlign.center,
                  style: estilo(22).copyWith(shadows: sombraTexto),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _ExemploEstrelas extends StatelessWidget {
  const _ExemploEstrelas();

  @override
  Widget build(BuildContext context) => FittedBox(
    child: Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Icon(Icons.star_rounded, size: i == 1 ? 90 : 72, color: Cores.ouro, shadows: sombraTexto),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.gps_fixed_rounded, color: Cores.fogo, size: 46),
            const SizedBox(width: 16),
            const Icon(Icons.workspace_premium_rounded, color: Cores.ouro, size: 54),
            const SizedBox(width: 16),
            const Mascote(tamanho: 64, humor: Humor.uau),
          ],
        ),
      ],
    ),
  );
}

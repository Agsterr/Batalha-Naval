import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../jogo/fases.dart';
import '../jogo/tabuleiro.dart';
import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/cabecalho.dart';
import '../widgets/dica.dart';
import '../widgets/grade.dart';
import '../widgets/mascote.dart';
import '../widgets/oceano.dart';
import 'batalha_tela.dart';

/// Antes da batalha: o jogador arruma a própria frota.
class PosicionarTela extends StatefulWidget {
  const PosicionarTela({super.key, required this.servicos, required this.fase});

  final Servicos servicos;
  final Fase fase;

  @override
  State<PosicionarTela> createState() => _PosicionarTelaState();
}

class _PosicionarTelaState extends State<PosicionarTela> {
  late final Tabuleiro _minha = Tabuleiro.aleatorio(fase.tamanho, fase.frota, widget.servicos.sorte);
  Navio? _escolhido;
  final _chaveGrade = GlobalKey();
  final _chaveBotoes = GlobalKey();
  final _chaveBatalhar = GlobalKey();

  Fase get fase => widget.fase;

  @override
  void initState() {
    super.initState();
    if (widget.servicos.mostrarDicas) WidgetsBinding.instance.addPostFrameCallback((_) => _dicas());
  }

  Future<void> _dicas() async {
    final p = widget.servicos.progresso;
    Future<void> dica(String id, String titulo, String texto, GlobalKey? alvo, [Humor humor = Humor.feliz]) async {
      if (!mounted) return;
      await mostrarDica(context, progresso: p, id: id, titulo: titulo, texto: texto, alvo: alvo, humor: humor);
    }

    if (fase.tutorial) {
      await dica(
        'boas_vindas',
        'Olá, marujo!',
        'Eu sou a Capitã Marina. Vou te ensinar a batalha naval, passo a passo. '
            'O objetivo é afundar todos os navios do inimigo antes que ele afunde os seus!',
        null,
        Humor.piscando,
      );
      await dica(
        'pos_frota',
        'Esta é a sua frota',
        'Toque num navio e depois num quadrado para levá-lo até lá. Navios não podem encostar.',
        _chaveGrade,
      );
      await dica(
        'pos_botoes',
        'Girar e embaralhar',
        'Girar vira o navio escolhido de pé ou deitado. Embaralhar sorteia uma arrumação nova.',
        _chaveBotoes,
      );
      await dica('pos_batalhar', 'Tudo pronto?', 'Quando gostar da arrumação, toque em BATALHAR!', _chaveBatalhar);
    }
    if (fase.chefe) {
      await dica(
        'chefe',
        'Cuidado: chefe!',
        'O chefe do mar tem um navio a mais que você e atira melhor. Guarde radar e bomba para esta luta!',
        null,
        Humor.uau,
      );
    }
  }

  void _aviso(String texto) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texto), duration: const Duration(milliseconds: 1600)));
  }

  void _tocar(Pos p) {
    final navio = _minha.navioEm(p);
    if (navio != null) {
      setState(() => _escolhido = identical(navio, _escolhido) ? null : navio);
      return;
    }
    final escolhido = _escolhido;
    if (escolhido == null) {
      _aviso('Primeiro toque num navio para escolher.');
      return;
    }
    // Tenta deixar a casa tocada como a ponta do navio; se não couber, encaixa para trás.
    for (var recuo = 0; recuo < escolhido.tamanho; recuo++) {
      final origem = escolhido.horizontal ? Pos(p.x - recuo, p.y) : Pos(p.x, p.y - recuo);
      final teste = Navio(escolhido.tipo, origem, horizontal: escolhido.horizontal);
      if (_minha.cabe(teste, ignorar: escolhido)) {
        setState(() => escolhido.origem = origem);
        return;
      }
    }
    _aviso('Não cabe aí: navios não podem encostar um no outro.');
  }

  void _girar() {
    final n = _escolhido;
    if (n == null) {
      _aviso('Toque num navio para escolher qual girar.');
      return;
    }
    final horizontal = !n.horizontal;
    for (var recuo = 0; recuo < n.tamanho; recuo++) {
      final origem = horizontal ? Pos(n.origem.x - recuo, n.origem.y) : Pos(n.origem.x, n.origem.y - recuo);
      final teste = Navio(n.tipo, origem, horizontal: horizontal);
      if (_minha.cabe(teste, ignorar: n)) {
        setState(() {
          n.horizontal = horizontal;
          n.origem = origem;
        });
        return;
      }
    }
    _aviso('Sem espaço para girar aqui. Mova o navio antes.');
  }

  void _embaralhar() => setState(() {
    _minha.embaralhar(widget.servicos.sorte);
    _escolhido = null;
  });

  void _batalhar() {
    Navigator.of(context)
        .pushReplacement(rota<void>(BatalhaTela(servicos: widget.servicos, fase: fase, minha: _minha)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.servicos;
    return Scaffold(
      body: FundoOceano(
        cores: fase.mar.fundo,
        ondas: false,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              // Tela baixa (celular pequeno ou fonte grande): some o que é repetido e a grade cresce.
              final compacto = c.maxHeight < 700;
              return Column(
                children: [
                  Cabecalho(
                    titulo: fase.titulo,
                    subtitulo: fase.mar.nome,
                    direita: Selo(
                      icone: Icons.monetization_on_rounded,
                      valor: '${s.progresso.moedas}',
                      cor: const Color(0xFFF59E0B),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Etiqueta(Icons.grid_on_rounded, 'Grade ${fase.tamanho}×${fase.tamanho}'),
                        _Etiqueta(Icons.psychology_rounded, 'Inimigo: ${fase.nivel.nome}'),
                        if (fase.tirosMax != null)
                          _Etiqueta(Icons.gps_fixed_rounded, '${fase.tirosMax} tiros', cor: Cores.fogo),
                        if (fase.chefe)
                          const _Etiqueta(Icons.workspace_premium_rounded, 'Chefe', cor: Color(0xFFD97706)),
                      ],
                    ),
                  ),
                  if (!compacto) ...[
                    const SizedBox(height: 6),
                    Text('Posicione sua frota', style: estilo(24).copyWith(shadows: sombraTexto)),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      _escolhido == null
                          ? 'Toque num navio para escolher'
                          : '${_escolhido!.tipo.nome}: toque onde quer colocar',
                      textAlign: TextAlign.center,
                      style: estilo(16, cor: _escolhido == null ? Cores.textoSuave : Cores.ouro, peso: FontWeight.w500),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(compacto ? 8 : 14),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: GradeWidget(
                              key: _chaveGrade,
                              tabuleiro: _minha,
                              mostrarNavios: true,
                              selecionado: _escolhido,
                              rotulos: true,
                              onToque: _tocar,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!compacto) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [for (final t in fase.frota) NavioIcone(t, casa: 16)],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        children: [
                          Row(
                            key: _chaveBotoes,
                            children: [
                              Expanded(
                                child: BotaoGrande(
                                  texto: 'Girar',
                                  icone: Icons.rotate_90_degrees_cw_rounded,
                                  altura: compacto ? 42 : 50,
                                  tamanhoTexto: 20,
                                  cores: BotaoGrande.azul,
                                  corTexto: Colors.white,
                                  onTap: _girar,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: BotaoGrande(
                                  texto: 'Embaralhar',
                                  icone: Icons.shuffle_rounded,
                                  altura: compacto ? 42 : 50,
                                  tamanhoTexto: 20,
                                  cores: BotaoGrande.roxo,
                                  corTexto: Colors.white,
                                  onTap: _embaralhar,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          BotaoGrande(
                            key: _chaveBatalhar,
                            texto: 'BATALHAR!',
                            icone: Icons.local_fire_department_rounded,
                            altura: compacto ? 50 : 62,
                            tamanhoTexto: 28,
                            cores: const [Color(0xFFFF8A4C), Color(0xFFE8361C)],
                            corTexto: Colors.white,
                            onTap: _batalhar,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.icone, this.texto, {this.cor = Cores.painelClaro});

  final IconData icone;
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16, color: Colors.white),
        const SizedBox(width: 5),
        Text(texto, style: estilo(14)),
      ],
    ),
  );
}

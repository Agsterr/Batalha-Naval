import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../jogo/fases.dart';
import '../jogo/partida.dart';
import '../jogo/tabuleiro.dart';
import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/dica.dart';
import '../widgets/grade.dart';
import '../widgets/mascote.dart';
import '../widgets/oceano.dart';
import 'loja_tela.dart';
import 'mapa_tela.dart';
import 'posicionar_tela.dart';

enum _Modo { tiro, radar, bomba }

class BatalhaTela extends StatefulWidget {
  const BatalhaTela({super.key, required this.servicos, required this.fase, required this.minha, this.partida});

  final Servicos servicos;
  final Fase fase;
  final Tabuleiro minha;

  /// Partida pronta (testes de tela); sem ela, sorteia a frota inimiga.
  final Partida? partida;

  @override
  State<BatalhaTela> createState() => BatalhaTelaState();
}

class BatalhaTelaState extends State<BatalhaTela> {
  late final Partida partida = widget.partida ?? Partida.nova(widget.fase, widget.minha, widget.servicos.sorte);

  _Modo _modo = _Modo.tiro;
  Pos? _mira;
  Pos? _ultimoMeu;
  Pos? _ultimoDele;
  _Aviso? _aviso;
  int _avisos = 0;
  bool _ocupado = false;
  bool _registrado = false;
  bool _dobrou = false;

  final _chaveMar = GlobalKey();
  final _chaveMinha = GlobalKey();
  final _chavePlacar = GlobalKey();
  final _chaveRadar = GlobalKey();
  final _chaveBomba = GlobalKey();
  final _chaveMunicao = GlobalKey();

  Servicos get s => widget.servicos;
  Fase get fase => widget.fase;
  bool get _temRadar => fase.numero >= faseDoRadar;
  bool get _temBomba => fase.numero >= faseDaBomba;

  @override
  void initState() {
    super.initState();
    if (s.mostrarDicas) WidgetsBinding.instance.addPostFrameCallback((_) => _dicasDeAbertura());
  }

  Future<void> _dica(String id, String titulo, String texto, {GlobalKey? alvo, Humor humor = Humor.feliz}) async {
    if (!s.mostrarDicas || !mounted) return;
    await mostrarDica(context, progresso: s.progresso, id: id, titulo: titulo, texto: texto, alvo: alvo, humor: humor);
  }

  Future<void> _dicasDeAbertura() async {
    await _dica(
      'bat_mira',
      'Hora de atirar!',
      'Este é o mar do inimigo. Os navios dele estão escondidos. Toque num quadrado para atirar!',
      alvo: _chaveMar,
    );
    await _dica(
      'bat_placar',
      'Navios inimigos',
      'Aqui você vê quantos navios o inimigo tem e quais já afundou.',
      alvo: _chavePlacar,
    );
    if (_temRadar) {
      await _dica(
        'radar',
        'Novo poder: Radar!',
        'O radar mostra onde há navio num quadrado de 3×3, sem gastar a sua vez. '
            'Toque em Radar e depois no mar inimigo (duas vezes para confirmar).',
        alvo: _chaveRadar,
        humor: Humor.uau,
      );
    }
    if (_temBomba) {
      await _dica(
        'bomba',
        'Novo poder: Bomba!',
        'A bomba atinge 5 quadrados em forma de cruz de uma vez só. Ótima para terminar um navio ferido!',
        alvo: _chaveBomba,
        humor: Humor.uau,
      );
    }
    if (fase.tirosMax != null) {
      await _dica(
        'municao',
        'Munição contada!',
        'Nesta fase você tem ${fase.tirosMax} tiros. Afunde tudo antes que acabem. Mire bem: perto dos acertos!',
        alvo: _chaveMunicao,
        humor: Humor.uau,
      );
    }
  }

  void _vibrar(Tiro t) {
    if (!s.progresso.vibrar) return;
    switch (t) {
      case Tiro.agua:
        HapticFeedback.selectionClick();
      case Tiro.acerto:
        HapticFeedback.mediumImpact();
      case Tiro.afundou:
        HapticFeedback.heavyImpact();
    }
  }

  void _avisar(String texto, Color cor) => setState(() {
    _avisos++;
    _aviso = _Aviso(texto, cor, _avisos);
  });

  void _anunciarResultado(ResultadoTiro r, {required bool meu}) {
    _vibrar(r.tiro);
    switch (r.tiro) {
      case Tiro.agua:
        _avisar(meu ? 'Água!' : 'Ele errou!', meu ? Cores.turquesa : Cores.menta);
      case Tiro.acerto:
        _avisar(meu ? 'FOGO!' : 'Fomos atingidos!', meu ? Cores.fogo : Cores.rosa);
      case Tiro.afundou:
        _avisar(
          meu ? 'AFUNDOU ${r.navio!.tipo.nome.toUpperCase()}!' : '${r.navio!.tipo.nome} afundou!',
          meu ? Cores.ouro : Cores.rosa,
        );
    }
  }

  // ---- Toques no mar inimigo ----

  Future<void> _tocarMar(Pos p) async {
    if (_ocupado || partida.estado != Estado.emAndamento || !partida.vezDoJogador) return;
    switch (_modo) {
      case _Modo.tiro:
        if (!partida.inimiga.livre(p)) return;
        final r = partida.atirar(p);
        setState(() => _ultimoMeu = p);
        _anunciarResultado(r, meu: true);
        await _dicasDoTiro(r);
        await _depoisDaMinhaJogada();
      case _Modo.radar:
        if (_mira != p) {
          setState(() => _mira = p);
          return;
        }
        final achadas = partida.radar(p);
        await s.progresso.somarRadar(-1);
        setState(() {
          _modo = _Modo.tiro;
          _mira = null;
        });
        _avisar(
          achadas.isEmpty
              ? 'Radar: só água aqui'
              : 'Radar: ${achadas.length} ${achadas.length == 1 ? 'casa' : 'casas'} com navio!',
          Cores.menta,
        );
      case _Modo.bomba:
        if (_mira != p) {
          setState(() => _mira = p);
          return;
        }
        if (![p, ...p.vizinhas].any(partida.inimiga.livre)) return;
        final resultados = partida.bomba(p);
        await s.progresso.somarBomba(-1);
        setState(() {
          _modo = _Modo.tiro;
          _mira = null;
          _ultimoMeu = p;
        });
        final melhor = resultados.reduce((a, b) => a.tiro.index >= b.tiro.index ? a : b);
        _anunciarResultado(melhor, meu: true);
        await _depoisDaMinhaJogada();
    }
  }

  Future<void> _dicasDoTiro(ResultadoTiro r) async {
    switch (r.tiro) {
      case Tiro.agua:
        await _dica(
          'bat_agua',
          'Água!',
          'Errou o tiro: o círculo branco marca água. Quando você erra, é a vez do inimigo atirar.',
          alvo: _chaveMar,
        );
      case Tiro.acerto:
        await _dica(
          'bat_fogo',
          'Fogo! Você acertou!',
          'Quem acerta atira de novo! O resto do navio está num quadrado vizinho: '
              'tente em cima, embaixo, ou dos lados.',
          alvo: _chaveMar,
          humor: Humor.uau,
        );
      case Tiro.afundou:
        await _dica(
          'bat_afundou',
          'Afundou!',
          'Navios nunca encostam um no outro, então a água em volta fica marcada com um pontinho. '
              'Não precisa atirar ali!',
          alvo: _chaveMar,
          humor: Humor.piscando,
        );
    }
  }

  Future<void> _depoisDaMinhaJogada() async {
    if (partida.estado != Estado.emAndamento) return _fim();
    if (!partida.vezDoJogador) await _vezDoInimigo();
  }

  Future<void> _vezDoInimigo() async {
    setState(() => _ocupado = true);
    while (mounted && partida.estado == Estado.emAndamento && !partida.vezDoJogador) {
      await Future<void>.delayed(s.ritmo);
      if (!mounted) return;
      final r = partida.jogadaDoInimigo();
      setState(() => _ultimoDele = r.casa);
      _anunciarResultado(r, meu: false);
    }
    if (!mounted) return;
    setState(() => _ocupado = false);
    await _dica(
      'bat_minha',
      'A sua frota',
      'Aqui embaixo fica a sua frota. O inimigo também atira e, se acertar, joga de novo. '
          'Agora é a sua vez outra vez!',
      alvo: _chaveMinha,
    );
    if (partida.estado != Estado.emAndamento) await _fim();
  }

  // ---- Poderes ----

  Future<void> _poder(_Modo modo) async {
    if (_ocupado || !partida.vezDoJogador || partida.estado != Estado.emAndamento) return;
    if (_modo == modo) {
      setState(() {
        _modo = _Modo.tiro;
        _mira = null;
      });
      return;
    }
    final quantos = modo == _Modo.radar ? s.progresso.radares : s.progresso.bombas;
    if (quantos > 0) {
      setState(() {
        _modo = modo;
        _mira = null;
      });
      return;
    }
    final escolha = await showDialog<String>(
      context: context,
      builder: (context) => _DialogoSemPoder(titulo: modo == _Modo.radar ? 'Acabou o radar!' : 'Acabaram as bombas!'),
    );
    if (!mounted || escolha == null) return;
    if (escolha == 'anuncio') {
      final ganhou = await s.anuncios.mostrarPremiado();
      if (!ganhou) {
        _avisar('Anúncio indisponível agora', Cores.textoSuave);
        return;
      }
      if (modo == _Modo.radar) {
        await s.progresso.somarRadar(1);
      } else {
        await s.progresso.somarBomba(1);
      }
      setState(() => _modo = modo);
      _avisar('+1 ${modo == _Modo.radar ? 'Radar' : 'Bomba'}!', Cores.menta);
    } else {
      await Navigator.of(context).push(rota<void>(LojaTela(servicos: s)));
      if (mounted) setState(() {});
    }
  }

  // ---- Fim da fase ----

  Future<void> _fim() async {
    if (partida.estado == Estado.vitoria && !_registrado) {
      _registrado = true;
      await s.progresso.terminarFase(fase.numero, estrelas: partida.estrelas, moedas: partida.moedas);
    }
    if (mounted) setState(() {});
  }

  Future<void> _sair(Widget? proxima) async {
    if (!_registrado) {
      _registrado = true;
      await s.progresso.terminarFase(fase.numero, estrelas: 0, moedas: 0);
    }
    await s.anuncios.talvezIntersticial(rodadas: s.progresso.rodadas);
    if (!mounted) return;
    if (proxima == null) {
      Navigator.of(context).pop();
    } else {
      await Navigator.of(context).pushReplacement(rota<void>(proxima));
    }
  }

  Future<void> _dobrar() async {
    final ganhou = await s.anuncios.mostrarPremiado();
    if (!mounted) return;
    if (!ganhou) {
      _avisar('Anúncio indisponível agora', Cores.textoSuave);
      return;
    }
    await s.progresso.somarMoedas(partida.moedas);
    setState(() => _dobrou = true);
  }

  Future<void> _segundaChance() async {
    final ganhou = await s.anuncios.mostrarPremiado();
    if (!mounted) return;
    if (!ganhou) {
      _avisar('Anúncio indisponível agora', Cores.textoSuave);
      return;
    }
    setState(() {
      partida.segundaChance();
      _aviso = null;
    });
    _avisar(fase.tirosMax != null ? '+10 tiros e navio consertado!' : 'Navio consertado! Sua vez!', Cores.menta);
  }

  Future<bool> _confirmarSaida() async {
    if (partida.estado != Estado.emAndamento) return true;
    final sair = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sair da batalha?', style: estilo(22)),
        content: Text('O progresso desta fase será perdido.', style: estilo(17, peso: FontWeight.w500)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Continuar', style: estilo(17)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sair', style: estilo(17, cor: Cores.rosa)),
          ),
        ],
      ),
    );
    return sair ?? false;
  }

  // ---- Tela ----

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (saiu, _) async {
        if (saiu) return;
        if (partida.estado != Estado.emAndamento) return _sair(null);
        if (await _confirmarSaida() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: FundoOceano(
          cores: fase.mar.fundo,
          ondas: false,
          child: SafeArea(
            child: Stack(
              children: [
                LayoutBuilder(builder: (context, c) => c.maxWidth > c.maxHeight * 0.85 ? _largo(c) : _alto(c)),
                if (partida.estado != Estado.emAndamento) Positioned.fill(child: _resultado()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _alto(BoxConstraints c) {
    final baixo = min(c.maxWidth * 0.42, c.maxHeight * 0.24);
    return Column(
      children: [
        _topo(),
        _faixaDaVez(),
        _placar(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Center(child: _marInimigo()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: SizedBox(
            height: baixo + 26,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(width: baixo, child: _minhaFrota()),
                const SizedBox(width: 12),
                Expanded(child: _poderes()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _largo(BoxConstraints c) {
    final lateral = min(c.maxWidth * 0.32, 300.0);
    return Column(
      children: [
        _topo(),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _faixaDaVez(),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Center(child: _marInimigo()),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: lateral,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 14, 12),
                  child: Column(
                    children: [
                      _placar(),
                      const SizedBox(height: 8),
                      SizedBox(height: lateral * 0.8 + 26, child: _minhaFrota()),
                      const SizedBox(height: 12),
                      Expanded(child: _poderes()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _topo() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
    child: Row(
      children: [
        BotaoRedondo(
          icone: Icons.close_rounded,
          dica: 'Sair',
          onTap: () async {
            if (await _confirmarSaida() && mounted) {
              if (partida.estado == Estado.emAndamento) {
                if (mounted) Navigator.of(context).pop();
              } else {
                await _sair(null);
              }
            }
          },
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fase.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: estilo(22).copyWith(shadows: sombraTexto),
              ),
              Text(
                'Inimigo: ${fase.nivel.nome}',
                style: estilo(14, cor: Cores.textoSuave, peso: FontWeight.w500),
              ),
            ],
          ),
        ),
        if (partida.municao != null)
          Selo(
            key: _chaveMunicao,
            icone: Icons.gps_fixed_rounded,
            valor: '${partida.municao}',
            cor: partida.municao! <= 5 ? Cores.rosa : Cores.fogo,
          )
        else
          Selo(icone: Icons.track_changes_rounded, valor: '${(partida.pontaria * 100).round()}%', cor: Cores.turquesa),
      ],
    ),
  );

  Widget _faixaDaVez() {
    final minha = partida.vezDoJogador && partida.estado == Estado.emAndamento;
    final String texto;
    if (partida.estado != Estado.emAndamento) {
      texto = 'Fim da batalha';
    } else if (minha) {
      texto = switch (_modo) {
        _Modo.tiro => 'SUA VEZ! Toque no mar inimigo',
        _Modo.radar => _mira == null ? 'RADAR: toque onde procurar' : 'Toque de novo para confirmar',
        _Modo.bomba => _mira == null ? 'BOMBA: toque onde jogar' : 'Toque de novo para confirmar',
      };
    } else {
      texto = 'Vez do inimigo...';
    }
    final cores = !minha
        ? const [Color(0xFFFF6B8B), Color(0xFFC2185B)]
        : _modo == _Modo.tiro
        ? const [Color(0xFF34E89E), Color(0xFF0F9B6C)]
        : const [Color(0xFFFFD84D), Color(0xFFFF9F1C)];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: cores),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
        boxShadow: [BoxShadow(color: cores.first.withValues(alpha: 0.5), blurRadius: 12)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(minha ? Icons.ads_click_rounded : Icons.hourglass_top_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(texto, style: estilo(18).copyWith(shadows: sombraTexto)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placar() => Padding(
    key: _chavePlacar,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: [
        for (final n in partida.inimiga.navios)
          Opacity(
            opacity: partida.inimiga.afundado(n) ? 0.55 : 1,
            child: NavioIcone(n.tipo, casa: 17, afundado: partida.inimiga.afundado(n)),
          ),
      ],
    ),
  );

  Widget _marInimigo() {
    final mira = _mira == null
        ? const <Pos>{}
        : _modo == _Modo.bomba
        ? {_mira!, ..._mira!.vizinhas}
        : {
            for (var dy = -1; dy <= 1; dy++)
              for (var dx = -1; dx <= 1; dx++) Pos(_mira!.x + dx, _mira!.y + dy),
          };
    final minhaVez = partida.vezDoJogador && partida.estado == Estado.emAndamento;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          GradeWidget(
            key: _chaveMar,
            tabuleiro: partida.inimiga,
            detectadas: partida.detectadas,
            ultimoTiro: _ultimoMeu,
            mira: mira,
            rotulos: true,
            destaque: minhaVez ? (_modo == _Modo.tiro ? Cores.menta : Cores.ouro) : null,
            onToque: _tocarMar,
          ),
          if (_aviso != null)
            IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_aviso!.id),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1400),
                builder: (context, t, filho) {
                  final entra = Curves.elasticOut.transform((t * 3).clamp(0, 1));
                  final some = t < 0.75 ? 1.0 : 1 - (t - 0.75) / 0.25;
                  return Opacity(
                    opacity: some.clamp(0, 1),
                    child: Transform.scale(scale: 0.4 + entra * 0.6, child: filho),
                  );
                },
                child: _AvisoGrande(_aviso!),
              ),
            ),
        ],
      ),
    );
  }

  /// A sua grade pequena: o rótulo em cima e a grade no espaço que sobrar.
  Widget _minhaFrota() => Column(
    key: _chaveMinha,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Sua frota', maxLines: 1, style: estilo(15, cor: Cores.textoSuave)),
      const SizedBox(height: 4),
      Expanded(
        child: GradeWidget(
          tabuleiro: partida.minha,
          mostrarNavios: true,
          ultimoTiro: _ultimoDele,
          destaque: !partida.vezDoJogador && partida.estado == Estado.emAndamento ? Cores.rosa : null,
        ),
      ),
    ],
  );

  Widget _poderes() {
    final p = s.progresso;
    final botoes = <Widget>[
      if (_temRadar)
        _BotaoPoder(
          key: _chaveRadar,
          nome: 'Radar',
          icone: Icons.radar_rounded,
          quantos: p.radares,
          ativo: _modo == _Modo.radar,
          cores: BotaoGrande.verde,
          onTap: () => _poder(_Modo.radar),
        ),
      if (_temBomba)
        _BotaoPoder(
          key: _chaveBomba,
          nome: 'Bomba',
          icone: Icons.brightness_7_rounded,
          quantos: p.bombas,
          ativo: _modo == _Modo.bomba,
          cores: const [Color(0xFFFF8A4C), Color(0xFFE8361C)],
          onTap: () => _poder(_Modo.bomba),
        ),
    ];
    if (botoes.isEmpty) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Mascote(tamanho: 64),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0x55000000), borderRadius: BorderRadius.circular(16)),
                child: Text(
                  partida.vezDoJogador ? 'Acertou? Atire de novo!' : 'Segura firme, marujo!',
                  style: estilo(15, peso: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        for (final b in botoes) ...[Flexible(child: b), const SizedBox(height: 8)],
      ],
    );
  }

  /// Tela baixa: painel de resultado mais enxuto (mascote e títulos menores).
  bool get _baixa => MediaQuery.sizeOf(context).height < 700;

  Widget _resultado() {
    final venceu = partida.estado == Estado.vitoria;
    final ultima = fase.numero == todasAsFases.length;
    return ColoredBox(
      color: const Color(0xCC020B1F),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(_baixa ? 12 : 20),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (context, v, filho) => Transform.scale(scale: v, child: filho),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: venceu
                        ? const [Color(0xFF1E5BB8), Color(0xFF0E2A6B)]
                        : const [Color(0xFF5B2A7A), Color(0xFF2A1240)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: venceu ? Cores.ouro : Cores.rosa, width: 3),
                  boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: venceu ? _vitoria(ultima) : _derrota()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _vitoria(bool ultima) => [
    Mascote(tamanho: _baixa ? 64 : 96, humor: Humor.uau),
    ShaderMask(
      shaderCallback: (r) => const LinearGradient(colors: [Cores.ouro, Color(0xFFFF8A1C)]).createShader(r),
      child: Text('VITÓRIA!', style: estilo(_baixa ? 34 : 44)),
    ),
    Text(
      ultima ? 'Você venceu todos os mares!' : 'Frota inimiga no fundo do mar!',
      textAlign: TextAlign.center,
      style: estilo(17, cor: Cores.textoSuave, peso: FontWeight.w500),
    ),
    const SizedBox(height: 10),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 500 + i * 250),
            curve: Curves.elasticOut,
            builder: (context, v, _) => Transform.scale(
              scale: i < partida.estrelas ? v : 1,
              child: Padding(
                padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0),
                child: Icon(
                  Icons.star_rounded,
                  size: (i == 1 ? 68 : 54) * (_baixa ? 0.75 : 1),
                  color: i < partida.estrelas ? Cores.ouro : Colors.white.withValues(alpha: 0.18),
                  shadows: sombraTexto,
                ),
              ),
            ),
          ),
      ],
    ),
    Text('Pontaria: ${(partida.pontaria * 100).round()}%', style: estilo(18)),
    const SizedBox(height: 6),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.monetization_on_rounded, color: Color(0xFFF59E0B), size: 30),
        const SizedBox(width: 6),
        Text('+${partida.moedas * (_dobrou ? 2 : 1)}', style: estilo(30, cor: Cores.ouro)),
      ],
    ),
    const SizedBox(height: 14),
    if (!_dobrou) ...[
      BotaoGrande(
        texto: 'Dobrar moedas',
        icone: Icons.play_circle_fill_rounded,
        altura: 52,
        tamanhoTexto: 21,
        cores: BotaoGrande.rosa,
        corTexto: Colors.white,
        selo: const SeloAnuncio(),
        onTap: _dobrar,
      ),
      const SizedBox(height: 10),
    ],
    BotaoGrande(
      texto: ultima ? 'Ver o mapa' : 'Próxima fase',
      icone: Icons.arrow_forward_rounded,
      altura: 58,
      tamanhoTexto: 24,
      cores: BotaoGrande.verde,
      corTexto: const Color(0xFF053B22),
      onTap: () =>
          _sair(ultima ? MapaTela(servicos: s) : PosicionarTela(servicos: s, fase: faseNumero(fase.numero + 1))),
    ),
    TextButton(
      onPressed: () => _sair(MapaTela(servicos: s)),
      child: Text('Mapa de fases', style: estilo(17, cor: Cores.textoSuave)),
    ),
  ];

  List<Widget> _derrota() => [
    Mascote(tamanho: _baixa ? 64 : 96, humor: Humor.triste),
    Text(
      partida.minha.todosAfundados ? 'Sua frota afundou!' : 'Acabou a munição!',
      textAlign: TextAlign.center,
      style: estilo(_baixa ? 26 : 32, cor: const Color(0xFFFFB3C7)),
    ),
    const SizedBox(height: 4),
    Text(
      'Faltaram ${partida.inimiga.flutuando.length} navios inimigos. Não desista, marujo!',
      textAlign: TextAlign.center,
      style: estilo(17, cor: Cores.textoSuave, peso: FontWeight.w500),
    ),
    const SizedBox(height: 16),
    if (partida.podeSegundaChance) ...[
      BotaoGrande(
        texto: 'Segunda chance',
        subtitulo: fase.tirosMax != null ? '+10 tiros e um navio consertado' : 'Conserta o seu maior navio',
        icone: Icons.favorite_rounded,
        altura: 60,
        tamanhoTexto: 22,
        cores: BotaoGrande.rosa,
        corTexto: Colors.white,
        selo: const SeloAnuncio(),
        onTap: _segundaChance,
      ),
      const SizedBox(height: 10),
    ],
    BotaoGrande(
      texto: 'Tentar de novo',
      icone: Icons.replay_rounded,
      altura: 56,
      tamanhoTexto: 22,
      cores: BotaoGrande.azul,
      corTexto: Colors.white,
      onTap: () => _sair(PosicionarTela(servicos: s, fase: fase)),
    ),
    TextButton(
      onPressed: () => _sair(MapaTela(servicos: s)),
      child: Text('Mapa de fases', style: estilo(17, cor: Cores.textoSuave)),
    ),
  ];
}

class _Aviso {
  const _Aviso(this.texto, this.cor, this.id);
  final String texto;
  final Color cor;
  final int id;
}

class _AvisoGrande extends StatelessWidget {
  const _AvisoGrande(this.aviso);
  final _Aviso aviso;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xDD061736),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: aviso.cor, width: 3),
      boxShadow: [BoxShadow(color: aviso.cor.withValues(alpha: 0.6), blurRadius: 18)],
    ),
    child: Text(
      aviso.texto,
      textAlign: TextAlign.center,
      style: estilo(28, cor: aviso.cor).copyWith(shadows: sombraTexto),
    ),
  );
}

class _BotaoPoder extends StatelessWidget {
  const _BotaoPoder({
    super.key,
    required this.nome,
    required this.icone,
    required this.quantos,
    required this.ativo,
    required this.cores,
    required this.onTap,
  });

  final String nome;
  final IconData icone;
  final int quantos;
  final bool ativo;
  final List<Color> cores;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$nome, $quantos',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 48, maxHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: cores),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ativo ? Colors.white : Colors.white.withValues(alpha: 0.5), width: ativo ? 4 : 2),
          boxShadow: [
            BoxShadow(
              color: ativo ? cores.first.withValues(alpha: 0.8) : const Color(0x66000000),
              blurRadius: ativo ? 16 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icone, color: Colors.white, size: 28, shadows: sombraTexto),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(ativo ? 'Cancelar' : nome, style: estilo(19).copyWith(shadows: sombraTexto)),
              ),
            ),
            if (!ativo)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: quantos > 0 ? const Color(0x55000000) : Cores.rosa,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: quantos > 0
                    ? Text('×$quantos', style: estilo(16))
                    : const Icon(Icons.play_circle_fill_rounded, size: 18, color: Colors.white),
              ),
          ],
        ),
      ),
    ),
  );
}

class _DialogoSemPoder extends StatelessWidget {
  const _DialogoSemPoder({required this.titulo});
  final String titulo;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1B4C9C), Color(0xFF0F2E6B)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Cores.turquesa, width: 2.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Mascote(tamanho: 72, humor: Humor.uau),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: estilo(24, cor: Cores.ouro),
          ),
          const SizedBox(height: 4),
          Text(
            'Assista a um anúncio e ganhe 1 grátis, ou compre com moedas no Arsenal.',
            textAlign: TextAlign.center,
            style: estilo(16, peso: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          BotaoGrande(
            texto: 'Ganhar 1 grátis',
            icone: Icons.play_circle_fill_rounded,
            altura: 52,
            tamanhoTexto: 20,
            cores: BotaoGrande.rosa,
            corTexto: Colors.white,
            selo: const SeloAnuncio(),
            onTap: () => Navigator.pop(context, 'anuncio'),
          ),
          const SizedBox(height: 10),
          BotaoGrande(
            texto: 'Ir ao Arsenal',
            icone: Icons.rocket_launch_rounded,
            altura: 48,
            tamanhoTexto: 19,
            cores: BotaoGrande.roxo,
            corTexto: Colors.white,
            onTap: () => Navigator.pop(context, 'loja'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Agora não', style: estilo(16, cor: Cores.textoSuave)),
          ),
        ],
      ),
    ),
  );
}

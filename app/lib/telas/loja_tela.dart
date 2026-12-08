import 'package:material_ui/material_ui.dart';

import '../servicos/servicos.dart';
import '../tema.dart';
import '../widgets/botoes.dart';
import '../widgets/cabecalho.dart';
import '../widgets/oceano.dart';

const precoRadar = 40;
const precoBomba = 60;
const moedasDoAnuncio = 25;
const moedasDoBau = 30;

/// Arsenal: troca moedas por poderes; anúncios premiados dão moedas e poderes grátis.
class LojaTela extends StatefulWidget {
  const LojaTela({super.key, required this.servicos});

  final Servicos servicos;

  @override
  State<LojaTela> createState() => _LojaTelaState();
}

class _LojaTelaState extends State<LojaTela> {
  Servicos get s => widget.servicos;

  void _aviso(String texto) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(texto), duration: const Duration(milliseconds: 1600)));

  Future<void> _premiado(Future<void> Function() premio, String texto) async {
    final ganhou = await s.anuncios.mostrarPremiado();
    if (!mounted) return;
    if (!ganhou) return _aviso('Anúncio indisponível agora. Tente daqui a pouco.');
    await premio();
    if (!mounted) return;
    setState(() {});
    _aviso(texto);
  }

  Future<void> _comprar(int preco, Future<void> Function() item, String nome) async {
    if (!await s.progresso.gastar(preco)) return _aviso('Moedas insuficientes. Vença fases ou assista a um anúncio!');
    await item();
    if (!mounted) return;
    setState(() {});
    _aviso('+1 $nome!');
  }

  Future<void> _abrirBau() async {
    await s.progresso.abrirBau(s.diaDeHoje);
    await s.progresso.somarMoedas(moedasDoBau);
    await s.progresso.somarRadar(1);
    if (!mounted) return;
    setState(() {});
    _aviso('Baú aberto: +$moedasDoBau moedas e +1 Radar!');
  }

  @override
  Widget build(BuildContext context) {
    final p = s.progresso;
    final bauFechado = p.bauAberto != s.diaDeHoje;
    return Scaffold(
      body: FundoOceano(
        cores: const [Color(0xFF1A0B3D), Color(0xFF3B1C8C), Color(0xFF1263B8)],
        child: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                titulo: 'Arsenal',
                subtitulo: 'Poderes para vencer as batalhas',
                direita: Selo(icone: Icons.monetization_on_rounded, valor: '${p.moedas}', cor: const Color(0xFFF59E0B)),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          children: [
                            _Cartao(
                              icone: Icons.redeem_rounded,
                              corIcone: Cores.ouro,
                              titulo: 'Baú do dia',
                              texto: bauFechado
                                  ? 'Grátis! $moedasDoBau moedas e 1 Radar.'
                                  : 'Você já abriu hoje. Volte amanhã!',
                              destaque: bauFechado,
                              botoes: [
                                BotaoGrande(
                                  texto: bauFechado ? 'Abrir' : 'Amanhã',
                                  icone: bauFechado ? Icons.lock_open_rounded : Icons.schedule_rounded,
                                  altura: 46,
                                  tamanhoTexto: 19,
                                  onTap: bauFechado ? _abrirBau : null,
                                ),
                              ],
                            ),
                            _Cartao(
                              icone: Icons.monetization_on_rounded,
                              corIcone: const Color(0xFFF59E0B),
                              titulo: 'Moedas grátis',
                              texto: 'Assista a um anúncio e ganhe $moedasDoAnuncio moedas.',
                              botoes: [
                                BotaoGrande(
                                  texto: '+$moedasDoAnuncio',
                                  icone: Icons.play_circle_fill_rounded,
                                  altura: 46,
                                  tamanhoTexto: 19,
                                  cores: BotaoGrande.rosa,
                                  corTexto: Colors.white,
                                  selo: const SeloAnuncio(),
                                  onTap: () =>
                                      _premiado(() => p.somarMoedas(moedasDoAnuncio), '+$moedasDoAnuncio moedas!'),
                                ),
                              ],
                            ),
                            _Cartao(
                              icone: Icons.radar_rounded,
                              corIcone: Cores.menta,
                              titulo: 'Radar  ×${p.radares}',
                              texto: 'Mostra os navios num quadrado de 3×3. Não gasta a sua vez.',
                              botoes: _botoesDoPoder(
                                preco: precoRadar,
                                comprar: () => _comprar(precoRadar, () => p.somarRadar(1), 'Radar'),
                                gratis: () => _premiado(() => p.somarRadar(1), '+1 Radar!'),
                              ),
                            ),
                            _Cartao(
                              icone: Icons.brightness_7_rounded,
                              corIcone: Cores.fogo,
                              titulo: 'Bomba  ×${p.bombas}',
                              texto: 'Atinge 5 quadrados em cruz de uma vez só.',
                              botoes: _botoesDoPoder(
                                preco: precoBomba,
                                comprar: () => _comprar(precoBomba, () => p.somarBomba(1), 'Bomba'),
                                gratis: () => _premiado(() => p.somarBomba(1), '+1 Bomba!'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              s.anuncios.banner(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _botoesDoPoder({required int preco, required VoidCallback comprar, required VoidCallback gratis}) => [
    BotaoGrande(texto: '$preco', icone: Icons.monetization_on_rounded, altura: 46, tamanhoTexto: 19, onTap: comprar),
    BotaoGrande(
      texto: 'Grátis',
      icone: Icons.play_circle_fill_rounded,
      altura: 46,
      tamanhoTexto: 19,
      cores: BotaoGrande.rosa,
      corTexto: Colors.white,
      selo: const SeloAnuncio(),
      onTap: gratis,
    ),
  ];
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.icone,
    required this.corIcone,
    required this.titulo,
    required this.texto,
    required this.botoes,
    this.destaque = false,
  });

  final IconData icone;
  final Color corIcone;
  final String titulo;
  final String texto;
  final List<Widget> botoes;
  final bool destaque;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xCC1B3F8C), Color(0xCC12285E)]),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: destaque ? Cores.ouro : Colors.white.withValues(alpha: 0.3), width: destaque ? 3 : 1.5),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 5))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [corIcone, Color.lerp(corIcone, Colors.black, 0.4)!]),
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: Icon(icone, color: Colors.white, size: 32, shadows: sombraTexto),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: estilo(21)),
                  Text(
                    texto,
                    style: estilo(15, cor: Cores.textoSuave, peso: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < botoes.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: botoes[i]),
            ],
          ],
        ),
      ],
    ),
  );
}

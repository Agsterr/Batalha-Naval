import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

/// Quando mostrar o anúncio grande (intersticial) entre fases sem irritar quem joga.
///
/// - nunca nas [livres] primeiras fases (deixa a pessoa gostar do jogo antes);
/// - no máximo um a cada [cadaFases] fases (de 3 em 3);
/// - e pelo menos [intervaloMinimo] entre um e outro (quem perde rápido não vê anúncio atrás de anúncio).
class PoliticaIntersticial {
  PoliticaIntersticial({this.livres = 3, this.cadaFases = 3, this.intervaloMinimo = const Duration(seconds: 90)});

  final int livres;
  final int cadaFases;
  final Duration intervaloMinimo;
  DateTime? _ultimo;
  int _desdeUltimo = 0;

  /// Chame ao sair de cada resultado de fase.
  bool deveMostrar({required int rodadas, required DateTime agora}) {
    _desdeUltimo++;
    if (rodadas <= livres) return false;
    if (_desdeUltimo < cadaFases) return false;
    final ultimo = _ultimo;
    if (ultimo != null && agora.difference(ultimo) < intervaloMinimo) return false;
    return true;
  }

  void mostrou(DateTime agora) {
    _ultimo = agora;
    _desdeUltimo = 0;
  }
}

/// Anúncios do jogo:
/// - **pequeno**: banner no rodapé dos menus (nunca na batalha);
/// - **grande**: intersticial ao sair do resultado, de 3 em 3 fases;
/// - **grande com prêmio**: premiado, só quando o jogador toca (moedas em dobro, segunda chance, poder grátis, baú).
abstract class Anuncios {
  Future<void> iniciar();

  /// Anúncio premiado. Devolve `true` se o jogador assistiu até o fim e ganhou o prêmio.
  Future<bool> mostrarPremiado();

  /// Anúncio grande entre fases, respeitando a [PoliticaIntersticial].
  Future<void> talvezIntersticial({required int rodadas});

  /// Banner do rodapé (some se não houver anúncio).
  Widget banner();
}

/// Sem anúncios (testes e plataformas sem AdMob). O premiado sempre "dá" o prêmio.
class SemAnuncios implements Anuncios {
  const SemAnuncios();
  @override
  Future<void> iniciar() async {}
  @override
  Future<bool> mostrarPremiado() async => true;
  @override
  Future<void> talvezIntersticial({required int rodadas}) async {}
  @override
  Widget banner() => const SizedBox.shrink();
}

/// AdMob. Os IDs reais vêm de `--dart-define` (segredos do CI); sem eles usa os IDs de teste do Google.
class AnunciosAdMob implements Anuncios {
  AnunciosAdMob({PoliticaIntersticial? politica}) : _politica = politica ?? PoliticaIntersticial();

  static const _idPremiado = String.fromEnvironment(
    'ADMOB_PREMIADO',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const _idIntersticial = String.fromEnvironment(
    'ADMOB_INTERSTICIAL',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );
  static const idBanner = String.fromEnvironment(
    'ADMOB_BANNER',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );

  final PoliticaIntersticial _politica;
  RewardedAd? _premiado;
  InterstitialAd? _intersticial;

  /// Vira `true` depois do consentimento e da inicialização: só então os banners pedem anúncio.
  final pronto = ValueNotifier(false);

  @override
  Future<void> iniciar() async {
    await _pedirConsentimento();
    await MobileAds.instance.initialize();
    pronto.value = true;
    _carregarPremiado();
    _carregarIntersticial();
  }

  /// Formulário de consentimento do Google (UMP): aparece só onde a lei exige.
  Future<void> _pedirConsentimento() {
    final feito = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => feito.complete()),
      (_) => feito.complete(),
    );
    return feito.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  void _carregarPremiado() => RewardedAd.load(
    adUnitId: _idPremiado,
    request: const AdRequest(),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) => _premiado = ad,
      onAdFailedToLoad: (erro) => debugPrint('premiado não carregou: $erro'),
    ),
  );

  void _carregarIntersticial() => InterstitialAd.load(
    adUnitId: _idIntersticial,
    request: const AdRequest(),
    adLoadCallback: InterstitialAdLoadCallback(
      onAdLoaded: (ad) => _intersticial = ad,
      onAdFailedToLoad: (erro) => debugPrint('intersticial não carregou: $erro'),
    ),
  );

  @override
  Future<bool> mostrarPremiado() async {
    final ad = _premiado;
    if (ad == null) {
      _carregarPremiado();
      return false;
    }
    _premiado = null;
    final fim = Completer<bool>();
    var ganhou = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _carregarPremiado();
        if (!fim.isCompleted) fim.complete(ganhou);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _carregarPremiado();
        if (!fim.isCompleted) fim.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => ganhou = true);
    return fim.future;
  }

  @override
  Future<void> talvezIntersticial({required int rodadas}) async {
    final agora = DateTime.now();
    if (!_politica.deveMostrar(rodadas: rodadas, agora: agora)) return;
    final ad = _intersticial;
    if (ad == null) {
      _carregarIntersticial();
      return;
    }
    _intersticial = null;
    _politica.mostrou(agora);
    final fim = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _carregarIntersticial();
        if (!fim.isCompleted) fim.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _carregarIntersticial();
        if (!fim.isCompleted) fim.complete();
      },
    );
    await ad.show();
    return fim.future;
  }

  @override
  Widget banner() => _Banner(pronto);
}

/// Banner adaptativo no rodapé dos menus. Some sozinho se não carregar.
class _Banner extends StatefulWidget {
  const _Banner(this.pronto);
  final ValueNotifier<bool> pronto;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  BannerAd? _ad;
  bool _carregou = false;
  bool _pediu = false;

  @override
  void initState() {
    super.initState();
    widget.pronto.addListener(_tentar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tentar();
  }

  Future<void> _tentar() async {
    if (_pediu || !widget.pronto.value || !mounted) return;
    _pediu = true;
    final largura = MediaQuery.sizeOf(context).width.truncate();
    final tamanho = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(largura);
    if (!mounted || tamanho == null) return;
    final ad = BannerAd(
      adUnitId: AnunciosAdMob.idBanner,
      size: tamanho,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _carregou = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          if (mounted) setState(() => _ad = null);
        },
      ),
    );
    setState(() => _ad = ad);
    await ad.load();
  }

  @override
  void dispose() {
    widget.pronto.removeListener(_tentar);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_carregou) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

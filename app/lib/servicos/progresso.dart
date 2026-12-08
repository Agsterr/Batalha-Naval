import 'package:shared_preferences/shared_preferences.dart';

/// Tudo que o jogo guarda no aparelho.
class Progresso {
  Progresso._(this._prefs);

  static Future<Progresso> carregar() async => Progresso._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  /// Maior fase liberada (começa na 1).
  int get faseLiberada => _prefs.getInt('faseLiberada') ?? 1;

  int estrelas(int fase) => _prefs.getInt('estrelas_$fase') ?? 0;

  int get totalEstrelas {
    var total = 0;
    for (var n = 1; n < faseLiberada + 1; n++) {
      total += estrelas(n);
    }
    return total;
  }

  int get moedas => _prefs.getInt('moedas') ?? 60;
  int get radares => _prefs.getInt('radar') ?? 2;
  int get bombas => _prefs.getInt('bomba') ?? 1;

  /// Fases jogadas (vencidas ou perdidas): usado para espaçar os anúncios grandes.
  int get rodadas => _prefs.getInt('rodadas') ?? 0;

  /// Dia (aaaammdd) em que abriu o baú grátis da loja.
  int get bauAberto => _prefs.getInt('bauAberto') ?? 0;

  bool get vibrar => _prefs.getBool('vibrar') ?? true;
  Future<void> setVibrar(bool v) => _prefs.setBool('vibrar', v);

  /// Dicas de primeira vez já mostradas (tutorial).
  bool viuDica(String id) => (_prefs.getStringList('dicas') ?? const []).contains(id);

  Future<void> marcarDica(String id) async {
    final vistas = {...?_prefs.getStringList('dicas'), id};
    await _prefs.setStringList('dicas', vistas.toList());
  }

  Future<void> esquecerDicas() => _prefs.remove('dicas');

  Future<void> somarMoedas(int n) => _prefs.setInt('moedas', moedas + n);

  /// Gasta moedas se tiver o bastante. Devolve se gastou.
  Future<bool> gastar(int n) async {
    if (moedas < n) return false;
    await _prefs.setInt('moedas', moedas - n);
    return true;
  }

  Future<void> somarRadar(int n) => _prefs.setInt('radar', radares + n);
  Future<void> somarBomba(int n) => _prefs.setInt('bomba', bombas + n);

  Future<void> abrirBau(int dia) => _prefs.setInt('bauAberto', dia);

  /// Registra o fim de uma fase. Só melhora as estrelas; vencer libera a próxima.
  Future<void> terminarFase(int fase, {required int estrelas, required int moedas}) async {
    await _prefs.setInt('rodadas', rodadas + 1);
    if (estrelas == 0) return;
    if (estrelas > this.estrelas(fase)) await _prefs.setInt('estrelas_$fase', estrelas);
    if (fase + 1 > faseLiberada) await _prefs.setInt('faseLiberada', fase + 1);
    await somarMoedas(moedas);
  }
}

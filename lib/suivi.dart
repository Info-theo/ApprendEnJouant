import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Progression de l'enfant dans une liste d'éléments (mots, calculs...).
///
/// Niveau d'un élément : 0 = à découvrir, 1 et 2 = réussi (il sera encore
/// proposé 2 puis 1 fois), 3 = acquis (il n'est plus proposé).
class Suivi {
  Suivi(this._prefs, this._cle, this.elements, this._hasard) {
    final texte = _prefs.getString(_cle);
    if (texte != null) {
      _niveaux = Map<String, int>.from(jsonDecode(texte) as Map);
    }
  }

  static const seuilAcquis = 3;

  final SharedPreferences _prefs;
  final String _cle;
  final List<String> elements;
  final Random _hasard;
  Map<String, int> _niveaux = {};
  final _recents = <String>[];

  /// Le dernier élément choisi par [suivant].
  String? get dernier => _recents.lastOrNull;

  bool estRecent(String e) => _recents.contains(e);
  bool estAcquis(String e) => niveau(e) >= seuilAcquis;

  int niveau(String e) => _niveaux[e] ?? 0;

  List<String> get aDecouvrir => elements.where((e) => niveau(e) == 0).toList();
  List<String> get reussis =>
      elements.where((e) => niveau(e) > 0 && niveau(e) < seuilAcquis).toList();
  List<String> get acquis =>
      elements.where((e) => niveau(e) >= seuilAcquis).toList();
  int get restants => elements.where((e) => niveau(e) < seuilAcquis).length;

  /// Enregistre une réussite sans faute et renvoie le nouveau niveau.
  int reussir(String e) {
    final n = min(niveau(e) + 1, seuilAcquis);
    _niveaux[e] = n;
    _prefs.setString(_cle, jsonEncode(_niveaux));
    return n;
  }

  void effacer() {
    _niveaux = {};
    _recents.clear();
    _prefs.remove(_cle);
  }

  /// Choisit le prochain élément, ou null si tout est acquis.
  ///
  /// [premiers] limite les nouveautés aux premières de la liste, pour aller du
  /// plus facile au plus difficile. [prioritaires] sort plus souvent. [parmi]
  /// limite le choix à ces éléments.
  String? suivant(
      {int? premiers,
      Set<String> prioritaires = const {},
      Set<String>? parmi}) {
    bool permis(String e) => parmi == null || parmi.contains(e);
    final decouvrir = aDecouvrir.where(permis).toList();
    final enCours = reussis.where(permis).toList();
    bool frais(String e) => !_recents.contains(e);
    final aRevoir = enCours.where(frais).toList();
    var nouveaux = decouvrir.where(frais).toList();
    if (premiers != null) nouveaux = nouveaux.take(premiers).toList();

    List<String> choix;
    // Un élément réussi revient régulièrement, mais jamais juste après.
    if (aRevoir.isNotEmpty &&
        (nouveaux.isEmpty ||
            aRevoir.length >= 8 ||
            _hasard.nextDouble() < 0.4)) {
      choix = aRevoir;
    } else if (nouveaux.isNotEmpty) {
      choix = nouveaux;
    } else {
      final reste = [...decouvrir, ...enCours];
      final autres = reste.where((e) => e != _recents.last).toList();
      choix = autres.isEmpty ? reste : autres;
    }
    if (choix.isEmpty) return null;
    if (prioritaires.isNotEmpty && _hasard.nextDouble() < 0.65) {
      final cibles = choix.where(prioritaires.contains).toList();
      if (cibles.isNotEmpty) choix = cibles;
    }
    final e = choix[_hasard.nextInt(choix.length)];
    choisir(e);
    return e;
  }

  /// Retient que cet élément vient d'être proposé.
  void choisir(String e) {
    _recents.add(e);
    if (_recents.length > 4) _recents.removeAt(0);
  }
}

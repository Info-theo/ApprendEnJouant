import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'calculs.dart';
import 'donnees.dart';
import 'langues.dart';
import 'suivi.dart';

enum Mode {
  // Les noms debut, facile... servent à enregistrer la progression : ne pas
  // les changer.
  debut('Niveau 1 : Je débute', 'Je trouve la première lettre du mot', '🐣'),
  facile('Niveau 2 : Je maîtrise', 'Je trouve la lettre qui manque', '🐥'),
  moyen('Niveau 3 : Je sais presque lire',
      'Les lettres et les sons CH, ON, OU, AN, ILL…', '🦊'),
  ecrire('Niveau 4 : Je sais lire', "J'écris le mot en entier", '🦉');

  const Mode(this.nom, this.aide, this.image);
  final String nom, aide, image;

  List<Mot> get liste => switch (this) {
        Mode.debut => [for (final m in mots) m.debut].nonNulls.toList(),
        Mode.facile => mots.where((m) => !m.son.compose).toList(),
        Mode.moyen => mots,
        // Les mots les plus courts d'abord.
        Mode.ecrire => [...mots]
          ..sort((a, b) => a.texte.length.compareTo(b.texte.length)),
      };
}

/// Toute la progression : lecture, calcul et langues, séparée par
/// niveau.
class Progres {
  Progres(SharedPreferences prefs, [Random? hasard])
      : hasard = hasard ?? Random() {
    for (final mode in Mode.values) {
      _lire[mode] = Suivi(prefs, 'progres_${mode.name}',
          [for (final m in mode.liste) m.texte], this.hasard);
    }
    for (final n in Niveau.values) {
      _compter[n] = Suivi(prefs, 'compter_${n.name}',
          [for (final c in n.liste) c.cle], this.hasard);
    }
    for (final l in Langue.values) {
      for (final n in NiveauLangue.values) {
        _langues[(l, n)] = Suivi(prefs, '${l.name}_${n.name}',
            [for (final m in l.liste) m.texte], this.hasard);
      }
    }
  }

  static final _parTexte = {for (final m in mots) m.texte: m};
  static final _prioritaires = {
    for (final m in mots)
      if (_aDistinguer(m).isNotEmpty) m.texte
  };

  final Random hasard;
  final _lire = <Mode, Suivi>{};
  final _compter = <Niveau, Suivi>{};
  final _langues = <(Langue, NiveauLangue), Suivi>{};

  Suivi lire(Mode mode) => _lire[mode]!;
  Suivi compter(Niveau niveau) => _compter[niveau]!;
  Suivi langue(Langue langue, NiveauLangue niveau) =>
      _langues[(langue, niveau)]!;

  static Mot mot(String texte) => _parTexte[texte]!;

  /// Choisit le prochain mot, ou null si tous les mots sont acquis.
  Mot? suivant(Mode mode) {
    final texte = lire(mode).suivant(
      premiers: mode == Mode.ecrire ? 12 : null,
      // En mode moyen, on insiste sur les mots avec ou, on, an, en, ai.
      prioritaires: mode == Mode.moyen ? _prioritaires : const {},
    );
    if (texte == null) return null;
    return switch (mode) {
      Mode.debut => mot(texte).debut,
      Mode.moyen => _varier(mot(texte)),
      _ => mot(texte),
    };
  }

  static List<Mot> _aDistinguer(Mot mot) =>
      [mot, ...mot.variantes].where((m) => m.son.aDistinguer).toList();

  /// Choisit le son à trouver quand le mot en a plusieurs : le plus souvent
  /// ou, on, an, en ou ai.
  Mot _varier(Mot mot) {
    final cibles = _aDistinguer(mot);
    if (cibles.isEmpty || hasard.nextDouble() < 0.2) return mot;
    return cibles[hasard.nextInt(cibles.length)];
  }

  /// « ai » se prononce comme é ou è : ils ne sont jamais proposés ensemble.
  static bool _memeSon(Son a, Son b) =>
      a.famille == b.famille || {a.famille, b.famille}.containsAll({'ai', 'é'});

  static final _sonsDebut = {for (final m in Mode.debut.liste) m.son};

  /// Des lettres faciles à confondre à l'oreille, évitées au niveau 1.
  static const _confus = [
    {'b', 'p'}, {'d', 't'}, {'f', 'v'}, {'m', 'n'}, //
    {'k', 'g'}, {'s', 'z'}, {'j', 'z'}, {'j', 's'},
  ];

  /// Niveau 1 : trois lettres aux sons bien différents.
  List<Son> _propositionsDebut(Son bon) {
    final pieges = _sonsDebut
        .where((s) =>
            !_memeSon(s, bon) &&
            !_confus.any((c) => c.containsAll({s.famille, bon.famille})))
        .toList()
      ..shuffle(hasard);
    final choix = [bon];
    for (final s in pieges) {
      if (choix.length == 3) break;
      if (!choix.any((c) => _memeSon(c, s))) choix.add(s);
    }
    return choix..shuffle(hasard);
  }

  /// Les lettres proposées sous le mot : la bonne et des pièges qui ne
  /// peuvent pas faire le même son.
  List<Son> propositions(Mode mode, Mot mot) {
    final bon = mot.son;
    if (mode == Mode.debut) return _propositionsDebut(bon);
    final possibles = sons.values
        .where((s) =>
            !_memeSon(s, bon) &&
            s.lettres != bon.lettres &&
            (mode != Mode.facile || !s.compose))
        .toList()
      ..shuffle(hasard);
    // Pour ou, on, an, ai, l'enfant choisit entre les quatre. Sinon, deux
    // pièges au moins ressemblent au son cherché.
    final proches = bon.aDistinguer
        ? [
            for (final f in famillesADistinguer.difference({bon.famille}))
              possibles.firstWhere((s) =>
                  s.famille == f &&
                  // « am » et « om » seulement face à un autre son en « m ».
                  (!{'an', 'on'}.contains(f) ||
                      s.lettres.endsWith('m') == bon.lettres.endsWith('m')))
          ]
        : possibles
            .where((s) => s.voyelle == bon.voyelle && s.compose == bon.compose)
            .take(2);
    final choix = [bon];
    for (final s in [...proches, ...possibles]) {
      if (choix.length == (mode == Mode.facile ? 4 : 5)) break;
      if (!choix.any((c) => c.lettres == s.lettres || _memeSon(c, s))) {
        choix.add(s);
      }
    }
    return choix..shuffle(hasard);
  }
}

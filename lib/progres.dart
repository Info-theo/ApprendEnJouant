import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'calculs.dart';
import 'couleurs.dart';
import 'donnees.dart';
import 'langues.dart';
import 'suivi.dart';

enum Mode {
  // Les noms debut, facile... servent à enregistrer la progression : ne pas
  // les changer.
  debut('Niveau 1 : Je débute', 'Je trouve la première lettre du mot', '🐣'),
  facile('Niveau 2 : Je maîtrise', 'Je trouve la lettre qui manque dans le mot',
      '🐥'),
  moyen('Niveau 3 : Je sais presque lire',
      'Les lettres et les sons CH, ON, OU, AN, ILL…', '🦊'),
  ecrire('Niveau 4 : Je sais lire', "J'écris le mot en entier", '🦉');

  const Mode(this.nom, this.aide, this.image);
  final String nom, aide, image;

  /// Vrai quand une seule lettre est à trouver : on les travaille toutes autant.
  bool get lettreSeule => this == debut || this == facile;

  /// Toutes les questions possibles : un mot peut en avoir plusieurs.
  List<Mot> get questions => switch (this) {
        Mode.facile => [for (final m in liste) ...m.milieux],
        Mode.moyen => [
            for (final m in liste) ...[m, ...m.variantes]
          ],
        _ => liste,
      };

  List<Mot> get liste => switch (this) {
        Mode.debut => [for (final m in mots) m.debut].nonNulls.toList(),
        Mode.facile => mots.where((m) => m.milieux.isNotEmpty).toList(),
        Mode.moyen => mots,
        // Les mots les plus courts d'abord.
        Mode.ecrire => [...mots]
          ..sort((a, b) => a.texte.length.compareTo(b.texte.length)),
      };
}

/// Toute la progression : lecture, calcul, couleurs et langues, séparée par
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
    for (final n in NiveauCouleur.values) {
      _couleurs[n] = Suivi(prefs, 'couleurs_${n.name}', n.cles, this.hasard);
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
  final _couleurs = <NiveauCouleur, Suivi>{};
  final _langues = <(Langue, NiveauLangue), Suivi>{};

  Suivi lire(Mode mode) => _lire[mode]!;
  Suivi compter(Niveau niveau) => _compter[niveau]!;
  Suivi couleurs(NiveauCouleur niveau) => _couleurs[niveau]!;
  Suivi langue(Langue langue, NiveauLangue niveau) =>
      _langues[(langue, niveau)]!;

  static Mot mot(String texte) => _parTexte[texte]!;

  /// Choisit le prochain mot, ou null si tous les mots sont acquis.
  Mot? suivant(Mode mode) {
    if (mode.lettreSeule) return _suivantParLettre(mode);
    final texte = lire(mode).suivant(
      premiers: mode == Mode.ecrire ? 12 : null,
      // En mode moyen, on insiste sur les mots avec ou, on, an, en, ai.
      prioritaires: mode == Mode.moyen ? _prioritaires : const {},
    );
    return texte == null ? null : _question(mode, mot(texte));
  }

  /// La question sur un mot choisi par l'enfant.
  Mot choisi(Mode mode, String texte) {
    lire(mode).choisir(texte);
    if (!mode.lettreSeule) return _question(mode, mot(texte));
    final lettres = {
      for (final MapEntry(key: lettre, value: mots)
          in _parLettre[mode]!.entries)
        if (mots.containsKey(texte)) lettre
    };
    return _poserLettre(mode, _moinsVue(_cherchees[mode]!, lettres), texte);
  }

  Mot _question(Mode mode, Mot mot) => mode == Mode.moyen ? _varier(mot) : mot;

  /// Pour chaque lettre à trouver, les mots où on peut la chercher.
  static final _parLettre = {
    for (final mode in Mode.values.where((m) => m.lettreSeule))
      mode: _grouper(mode.questions)
  };

  static Map<String, Map<String, List<Mot>>> _grouper(List<Mot> questions) {
    final groupes = <String, Map<String, List<Mot>>>{};
    for (final q in questions) {
      ((groupes[q.lettres] ??= {})[q.texte] ??= []).add(q);
    }
    return groupes;
  }

  /// Combien de fois chaque lettre a été cherchée, et proposée en réponse.
  final _cherchees = {for (final m in Mode.values) m: <String, int>{}};
  final _proposees = {for (final m in Mode.values) m: <String, int>{}};

  /// Une des lettres les moins vues, au hasard.
  String _moinsVue(Map<String, int> vues, Iterable<String> lettres) {
    final moins = lettres.map((l) => vues[l] ?? 0).reduce(min);
    final choix = lettres.where((l) => (vues[l] ?? 0) == moins).toList();
    return choix[hasard.nextInt(choix.length)];
  }

  Mot _poserLettre(Mode mode, String lettre, String texte) {
    final vues = _cherchees[mode]!;
    vues[lettre] = (vues[lettre] ?? 0) + 1;
    final questions = _parLettre[mode]![lettre]![texte]!;
    return questions[hasard.nextInt(questions.length)];
  }

  /// Niveaux 1 et 2 : on choisit d'abord la lettre, pour que toutes reviennent
  /// aussi souvent, puis un mot qui la contient.
  Mot? _suivantParLettre(Mode mode) {
    final suivi = lire(mode);
    if (suivi.restants == 0) return null;
    final groupes = _parLettre[mode]!;
    List<String> lettres(bool Function(String) convient) => [
          for (final MapEntry(key: lettre, value: mots) in groupes.entries)
            if (mots.keys.any((m) => !suivi.estAcquis(m) && convient(m))) lettre
        ];
    // Pas un mot vu à l'instant, tant qu'il en reste d'autres.
    var possibles = lettres((m) => !suivi.estRecent(m));
    if (possibles.isEmpty) possibles = lettres((m) => m != suivi.dernier);
    if (possibles.isEmpty) possibles = lettres((_) => true);
    final lettre = _moinsVue(_cherchees[mode]!, possibles);
    final texte = suivi.suivant(parmi: groupes[lettre]!.keys.toSet())!;
    return _poserLettre(mode, lettre, texte);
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

  /// Mélange les sons, les moins proposés d'abord aux niveaux 1 et 2.
  List<Son> _melanger(Mode mode, Iterable<Son> sons) {
    final liste = sons.toList()..shuffle(hasard);
    if (!mode.lettreSeule) return liste;
    final vues = _proposees[mode]!;
    final rang = {
      for (final (i, s) in liste.indexed)
        s: (vues[s.lettres] ?? 0) * liste.length + i
    };
    return liste..sort((a, b) => rang[a]!.compareTo(rang[b]!));
  }

  /// Les réponses proposées : la bonne et des pièges qui ne peuvent pas faire
  /// le même son.
  List<Son> propositions(Mode mode, Mot mot) {
    final choix = mode == Mode.debut
        ? _propositionsDebut(mot.son)
        : _propositions(mode, mot);
    final vues = _proposees[mode]!;
    for (final s in choix) {
      vues[s.lettres] = (vues[s.lettres] ?? 0) + 1;
    }
    return choix..shuffle(hasard);
  }

  /// Des lettres faciles à confondre à l'oreille, évitées au niveau 1.
  static const _confus = [
    {'b', 'p'}, {'d', 't'}, {'f', 'v'}, {'m', 'n'}, //
    {'k', 'g'}, {'s', 'z'}, {'j', 'z'}, {'j', 's'},
  ];

  /// Niveau 1 : trois lettres aux sons bien différents.
  List<Son> _propositionsDebut(Son bon) {
    final pieges = _melanger(
        Mode.debut,
        _sonsDebut.where((s) =>
            !_memeSon(s, bon) &&
            !_confus.any((c) => c.containsAll({s.famille, bon.famille}))));
    final choix = [bon];
    for (final s in pieges) {
      if (choix.length == 3) break;
      if (!choix.any((c) => _memeSon(c, s))) choix.add(s);
    }
    return choix;
  }

  List<Son> _propositions(Mode mode, Mot mot) {
    final bon = mot.son;
    final possibles = _melanger(
        mode,
        sons.values.where((s) =>
            !_memeSon(s, bon) &&
            s.lettres != bon.lettres &&
            (mode != Mode.facile || !s.compose)));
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
    return choix;
  }
}

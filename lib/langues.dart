import 'dart:math';

import 'anglais.dart';
import 'donnees.dart';
import 'espagnol.dart';
import 'verbes.dart';

/// Un mot étranger, avec le mot français et son dessin.
class MotEtranger {
  const MotEtranger(this.texte, this.francais, this.image);
  final String texte, francais, image;
}

/// Les langues étrangères : les mots de la lecture, plus des verbes.
enum Langue {
  // Les noms anglais, espagnol servent à enregistrer la progression : ne pas
  // les changer.
  anglais("J'apprends l'anglais", 'en anglais', '🇬🇧', enAnglais,
      parlee: true),
  espagnol("J'apprends l'espagnol", 'en espagnol', '🇪🇸', enEspagnol,
      parlee: false);

  const Langue(this.titre, this.enLangue, this.image, this.traductions,
      {required this.parlee});
  final String titre, enLangue, image;

  /// Le mot étranger de chaque mot français.
  final Map<String, String> traductions;

  /// Vrai si les mots sont enregistrés dans assets, et donc lus à l'enfant.
  final bool parlee;

  static final _listes = {for (final l in values) l: l._trier()};
  static final _parTexte = {
    for (final l in values) l: {for (final m in l.liste) m.texte: m}
  };

  /// Les mots les plus courts d'abord.
  List<MotEtranger> get liste => _listes[this]!;
  MotEtranger mot(String texte) => _parTexte[this]![texte]!;

  List<MotEtranger> _trier() => [
        for (final m in mots)
          MotEtranger(traductions[m.texte]!, m.texte, m.image),
        for (final MapEntry(key: francais, value: image) in verbes.entries)
          MotEtranger(traductions[francais]!, francais, image),
      ]..sort((a, b) {
          final n = a.texte.length.compareTo(b.texte.length);
          return n != 0 ? n : a.texte.compareTo(b.texte);
        });

  /// Lettres à ajouter au clavier : á, ñ...
  List<String> get lettresEnPlus => ({
        for (final m in liste) ...m.texte.split('')
      }.where((c) => !RegExp('[a-z ]').hasMatch(c)).toList()
        ..sort());

  /// Le bon mot et trois autres, bien différents.
  List<MotEtranger> propositionsMots(MotEtranger bon, Random hasard) {
    final autres = liste
        .where((m) =>
            m != bon &&
            !_proches
                .any((p) => p.contains(m.francais) && p.contains(bon.francais)))
        .toList()
      ..shuffle(hasard);
    return [bon, ...autres.take(3)]..shuffle(hasard);
  }
}

enum NiveauLangue {
  // Les noms ecouter, lire... servent à enregistrer la progression : ne pas
  // les changer.
  ecouter('👂'),
  lire('📖'),
  ecrire('✏️');

  const NiveauLangue(this._image);
  final String _image;

  String image(Langue langue) =>
      this == ecouter && !langue.parlee ? '👀' : _image;

  String nom(Langue langue) => switch (this) {
        ecouter when langue.parlee => "Niveau 1 : J'écoute",
        ecouter => 'Niveau 1 : Je découvre',
        lire => 'Niveau 2 : Je lis',
        ecrire => "Niveau 3 : J'écris",
      };

  String aide(Langue langue) => switch (this) {
        ecouter when langue.parlee => "J'entends le mot, je trouve le dessin",
        ecouter => 'Je vois le mot, je trouve le dessin',
        lire => 'Je vois le dessin, je trouve le mot',
        ecrire => "J'écris le mot en entier",
      };
}

/// Dessins trop proches pour être proposés ensemble (mots français).
const _proches = [
  {'coq', 'poule', 'poulet', 'poussin'},
  {'pain', 'baguette'},
  {'souris', 'rat'},
  {'arbre', 'sapin', 'palmier', 'feuille'},
  {'rose', 'fleur'},
  {'train', 'wagon', 'gare'},
  {'glaçon', 'glace'},
  {'garçon', 'fille', 'bébé'},
  {'vélo', 'moto'},
  {'jambe', 'pied'},
  {'main', 'pouce', 'gant', 'boxe'},
  {'voiture', 'taxi'},
  {'singe', 'gorille'},
  {'maison', 'école', 'usine', 'gare'},
  {'sac', 'valise'},
  {'princesse', 'couronne'},
  {'livre', 'lire'},
  {'crayon', 'écrire', 'dessiner', 'peindre'},
  {'ouvrir', 'fermer', 'clé'},
  {'rire', 'sourire', 'aimer', 'embrasser', 'manger'},
  {'aimer', 'embrasser', 'cœur'},
  {'dormir', 'bâiller'},
  {'courir', 'marcher'},
  {'parler', 'chanter', 'crier', 'bouche'},
  {'écouter', 'oreille'},
  {'jus', 'boire'},
  {'main', 'applaudir', 'écrire'},
  {'pleurer', 'éternuer'},
  {'feuille', 'planter'},
  {'médaille', 'gagner'},
  {'savon', 'laver'},
];

import 'dart:math';

/// Une couleur à apprendre. [code] : opacité, rouge, vert, bleu.
class Couleur {
  const Couleur(this.nom, this.code);
  final String nom;
  final int code;

  /// À quel point deux couleurs se distinguent à l'œil (0 : identiques).
  double distance(Couleur autre) {
    int part(Couleur c, int decalage) => (c.code >> decalage) & 0xFF;
    final r = part(this, 16) - part(autre, 16);
    final v = part(this, 8) - part(autre, 8);
    final b = part(this, 0) - part(autre, 0);
    final rouge = (part(this, 16) + part(autre, 16)) / 2 / 256;
    return sqrt((2 + rouge) * r * r + 4 * v * v + (3 - rouge) * b * b);
  }
}

const _simples = [
  Couleur('rouge', 0xFFE3171B),
  Couleur('bleu', 0xFF1450D2),
  Couleur('jaune', 0xFFFFDD00),
  Couleur('vert', 0xFF1E9E3A),
  Couleur('orange', 0xFFFF8200),
  Couleur('rose', 0xFFFF8FC0),
  Couleur('violet', 0xFF7A28B4),
  Couleur('marron', 0xFF7B4420),
  Couleur('noir', 0xFF111111),
  Couleur('blanc', 0xFFFFFFFF),
  Couleur('gris', 0xFF8E8E8E),
];

const _avancees = [
  Couleur('magenta', 0xFFFF00C8),
  Couleur('cyan', 0xFF00E5FF),
  Couleur('turquoise', 0xFF1FB5A8),
  Couleur('beige', 0xFFE8D3AE),
  Couleur('bordeaux', 0xFF7A0C24),
  Couleur('bleu ciel', 0xFF8CCBF5),
  Couleur('bleu marine', 0xFF0B1F57),
  Couleur('vert clair', 0xFF97E07A),
  Couleur('vert foncé', 0xFF0D4F22),
  Couleur('lilas', 0xFFC3A2E3),
  Couleur('saumon', 0xFFFF9B7E),
  Couleur('kaki', 0xFF8A8445),
  Couleur('moutarde', 0xFFD2A017),
  Couleur('prune', 0xFF6B2358),
  Couleur('corail', 0xFFFF5F4A),
  Couleur('chocolat', 0xFF4A2511),
  Couleur('crème', 0xFFFFF2C2),
  Couleur('gris clair', 0xFFCFCFCF),
  Couleur('gris foncé', 0xFF4C4C4C),
  Couleur('vert pomme', 0xFF8FD400),
  Couleur('bleu roi', 0xFF3B63E6),
  Couleur('lavande', 0xFFACACF2),
  Couleur('indigo', 0xFF3D0F99),
];

final _parNom = {
  for (final c in [..._simples, ..._avancees]) c.nom: c
};

/// Deux couleurs de peinture, et ce qu'elles donnent.
class Melange {
  Melange(String un, String deux, String resultat)
      : un = _parNom[un]!,
        deux = _parNom[deux]!,
        resultat = _parNom[resultat]!;
  final Couleur un, deux, resultat;

  String get cle => '${un.nom} + ${deux.nom}';
}

/// Du plus connu au plus difficile.
final melanges = [
  Melange('jaune', 'rouge', 'orange'),
  Melange('bleu', 'jaune', 'vert'),
  Melange('bleu', 'rouge', 'violet'),
  Melange('rouge', 'blanc', 'rose'),
  Melange('noir', 'blanc', 'gris'),
  Melange('rouge', 'vert', 'marron'),
  Melange('bleu', 'blanc', 'bleu ciel'),
  Melange('bleu', 'noir', 'bleu marine'),
  Melange('vert', 'blanc', 'vert clair'),
  Melange('vert', 'noir', 'vert foncé'),
  Melange('rouge', 'noir', 'bordeaux'),
  Melange('violet', 'blanc', 'lilas'),
  Melange('bleu', 'vert', 'turquoise'),
  Melange('marron', 'blanc', 'beige'),
  Melange('orange', 'blanc', 'saumon'),
  // Les encres d'une imprimante.
  Melange('cyan', 'jaune', 'vert'),
  Melange('magenta', 'jaune', 'rouge'),
  Melange('cyan', 'magenta', 'bleu'),
];

enum NiveauCouleur {
  // Les noms servent à enregistrer la progression : ne pas les changer.
  simple('Niveau 1 : Les couleurs', 'Rouge, bleu, jaune, vert…', '🖍️',
      'couleurs'),
  avance('Niveau 2 : Plus de couleurs', 'Magenta, cyan, turquoise, beige…',
      '🌈', 'couleurs'),
  melange('Niveau 3 : Je mélange', 'Jaune et rouge, ça fait orange', '🖌️',
      'mélanges');

  const NiveauCouleur(this.nom, this.aide, this.image, this.unite);
  final String nom, aide, image, unite;

  /// Les couleurs que l'on peut proposer en réponse.
  List<Couleur> get couleurs => switch (this) {
        simple => _simples,
        // Des couleurs courantes se glissent parmi les réponses.
        avance => [..._avancees, ..._simples],
        melange => {
            for (final m in melanges) m.resultat,
            ..._simples,
          }.toList(),
      };

  /// Les clés des questions.
  List<String> get cles => switch (this) {
        melange => [for (final m in melanges) m.cle],
        simple => [for (final c in _simples) c.nom],
        avance => [for (final c in _avancees) c.nom],
      };

  static final _parCle = {for (final m in melanges) m.cle: m};
  Melange? melangeDe(String cle) => _parCle[cle];

  /// La couleur à trouver pour cette question.
  Couleur reponse(String cle) => melangeDe(cle)?.resultat ?? _parNom[cle]!;

  /// La bonne couleur et trois autres, toutes faciles à distinguer.
  List<Couleur> propositions(String cle, Random hasard) {
    final choix = [reponse(cle)];
    for (final c in [...couleurs]..shuffle(hasard)) {
      if (choix.length == 4) break;
      if (choix.every((d) => c.distance(d) >= ecartMinimum)) choix.add(c);
    }
    return choix..shuffle(hasard);
  }

  static const ecartMinimum = 150.0;
}

/// Tous les noms de couleurs, pour la voix.
Iterable<String> get nomsCouleurs => _parNom.keys;

import 'calculs.dart';
import 'couleurs.dart';
import 'donnees.dart';
import 'langues.dart';

/// Les langues lues à voix haute.
enum Parler {
  // Les noms servent à enregistrer le réglage et à ranger les fichiers de
  // assets/voix : ne pas les changer.
  francais('Français', '🇫🇷', ['fr-FR', 'fr'], 'papillon', enregistree: true),
  anglais('Anglais', '🇬🇧', ['en-US', 'en-GB', 'en'], 'butterfly',
      enregistree: true),
  espagnol('Espagnol', '🇪🇸', ['es-ES', 'es'], 'mariposa', enregistree: false);

  const Parler(this.nom, this.image, this.codes, this.exemple,
      {required this.enregistree});
  final String nom, image, exemple;

  /// Codes de langue acceptés, du préféré au moins bon.
  final List<String> codes;

  /// Vrai si les [textes] ont leur enregistrement dans assets/voix.
  final bool enregistree;

  static final _textes = {for (final l in values) l: l.textes};

  /// Vrai si ce texte précis est enregistré.
  bool estEnregistre(String texte) =>
      enregistree && _textes[this]!.contains(texte);

  /// Les textes à enregistrer : tout ce qui est dit dans cette langue, sauf les
  /// additions et les soustractions, laissées à la voix de l'appareil.
  Set<String> get textes => switch (this) {
        francais => _francais(),
        anglais => {for (final m in Langue.anglais.liste) m.texte},
        espagnol => {for (final m in Langue.espagnol.liste) m.texte},
      };

  /// Le fichier où [texte] est enregistré, sous assets.
  String fichier(String texte) => 'voix/$name/${_nomDeFichier(texte)}.mp3';
}

const felicitations = ['BRAVO', 'SUPER', 'GÉNIAL', 'CHAMPION'];
const encouragements = ['TROUVÉ', 'BIEN JOUÉ'];

const toutAcquis = 'Bravo ! Tout est acquis !';
String combienReussir(String unite) => 'Combien de $unite veux-tu réussir ?';
String objectifAtteint(int objectif, String unite) =>
    'Bravo ! Tu as réussi tes $objectif $unite !';

Set<String> _francais() => {
      for (final m in mots) m.texte,
      for (var n = 1; n <= 100; n++) '$n',
      ...nomsCouleurs,
      ...felicitations,
      ...encouragements,
      toutAcquis,
      for (final unite in [
        'mots',
        'questions',
        for (final n in NiveauCouleur.values) n.unite,
      ]) ...[
        combienReussir(unite),
        // Moins de 10 quand il reste peu à apprendre.
        for (final n in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 30, 50, 100])
          objectifAtteint(n, unite),
      ],
      for (final niveau in Niveau.values)
        for (final c in niveau.liste)
          if (c.compter) ...[c.question, c.reponse],
    };

const _accents = {
  'à': 'a', 'â': 'a', 'á': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', //
  'ë': 'e', 'î': 'i', 'ï': 'i', 'í': 'i', 'ñ': 'n', 'ô': 'o', 'ó': 'o',
  'û': 'u', 'ù': 'u', 'ú': 'u', 'ü': 'u', 'œ': 'oe',
};

String _nomDeFichier(String texte) => texte
    .toLowerCase()
    .split('')
    .map((c) => _accents[c] ?? c)
    .join()
    .replaceAll(RegExp('[^a-z0-9]+'), '_')
    .replaceAll(RegExp(r'^_|_$'), '');

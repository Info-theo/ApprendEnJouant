import 'dart:math';

/// Un dessin à compter, avec son nom au singulier.
class Objet {
  const Objet(this.nom, this.image, {this.feminin = false});
  final String nom, image;
  final bool feminin;
}

const objets = [
  Objet('pomme', '🍎', feminin: true),
  Objet('chat', '🐱'),
  Objet('fleur', '🌸', feminin: true),
  Objet('poisson', '🐟'),
  Objet('voiture', '🚗', feminin: true),
  Objet('ballon', '🎈'),
  Objet('fraise', '🍓', feminin: true),
  Objet('canard', '🦆'),
  Objet('banane', '🍌', feminin: true),
  Objet('papillon', '🦋'),
];

enum Operation { compter, compterParDix, plus, moins }

/// Une question : compter [a] objets, ou calculer [a] plus ou moins [b].
class Calcul {
  const Calcul(this.a, this.objet,
      {this.b = 0,
      this.operation = Operation.compter,
      this.boiteIncomplete = false});
  final int a, b;
  final Operation operation;
  final Objet objet;

  /// Les unités sont dans une boîte pas pleine, au lieu d'être sans boîte.
  final bool boiteIncomplete;

  bool get compter =>
      operation == Operation.compter || operation == Operation.compterParDix;

  int get resultat => operation == Operation.moins ? a - b : a + b;

  /// Le début de l'opération écrite, ex. « 5 - 2 ».
  String get ecrit => '$a ${operation == Operation.moins ? '-' : '+'} $b';

  String get _dit => '$a ${operation == Operation.moins ? 'moins' : 'plus'} $b';

  /// Clé de sauvegarde, à ne pas changer : elle garde la progression.
  String get cle => compter ? '$a ${objet.nom}' : ecrit;

  String get question => switch (operation) {
        Operation.compter => 'Combien de ${objet.nom}s ?',
        Operation.compterParDix => 'Combien de ${objet.nom}s ? Il y en a 10 '
            '${boiteIncomplete ? 'dans une boîte pleine' : 'par boîte'}.',
        _ => '$_dit, ça fait combien ?',
      };

  String get reponse {
    if (!compter) return '$_dit égale $resultat';
    if (a > 1) return '$a ${objet.nom}s';
    return '${objet.feminin ? 'une' : 'un'} ${objet.nom}';
  }
}

enum Niveau {
  // Les noms dix, vingt... servent à enregistrer la progression : ne pas les
  // changer.
  dix("Jusqu'à 10", 'Je compte les dessins', '🖐️'),
  vingt("Jusqu'à 20", 'Je compte encore plus loin', '🎲'),
  dizaines(
      "J'apprends les dizaines", '10, 20, 30… avec des boîtes de 10', '🔟'),
  cent("Jusqu'à 100", 'Des boîtes de 10, et des dessins en plus', '📦'),
  calcul("J'additionne", 'Je calcule avec des dessins', '➕'),
  soustraction('Je soustrais', "J'enlève des dessins", '➖');

  const Niveau(this.nom, this.aide, this.image);
  final String nom, aide, image;

  int get maximum =>
      switch (this) { vingt => 20, dizaines || cent => 100, _ => 10 };

  /// Les questions, de la plus facile à la plus difficile.
  List<Calcul> get liste => switch (this) {
        // Chaque nombre est travaillé avec trois dessins différents.
        dix || vingt => [
            for (var n = maximum - 9; n <= maximum; n++)
              for (var i = 0; i < 3; i++)
                Calcul(n, objets[(n + i * 3) % objets.length]),
          ],
        dizaines => [
            for (var d = 1; d <= 10; d++)
              for (var i = 0; i < 3; i++)
                Calcul(d * 10, objets[(d + i * 3) % objets.length],
                    operation: Operation.compterParDix),
          ],
        // Cinq nombres par dizaine, jamais une dizaine entière. Ce qui reste
        // est une fois sur deux dans une boîte incomplète.
        cent => [
            for (var d = 1; d <= 9; d++)
              for (var i = 0; i < 5; i++)
                _parDix(d * 10 + (d + 2 * i) % 9 + 1, (d + i).isOdd),
          ],
        calcul => [
            for (var somme = 2; somme <= 10; somme++)
              for (var a = 1; a < somme; a++)
                Calcul(a, objets[(somme + a) % objets.length],
                    b: somme - a, operation: Operation.plus),
          ],
        soustraction => [
            for (var a = 2; a <= 10; a++)
              for (var b = 1; b < a; b++)
                Calcul(a, objets[(a + b) % objets.length],
                    b: b, operation: Operation.moins),
          ],
      };

  static Calcul _parDix(int n, bool boiteIncomplete) =>
      Calcul(n, objets[(n ~/ 10 + n % 10) % objets.length],
          operation: Operation.compterParDix, boiteIncomplete: boiteIncomplete);

  /// La bonne réponse et trois pièges, dans l'ordre.
  List<int> propositions(Calcul c, Random hasard) {
    final n = c.resultat;
    final pieges = switch (this) {
      dizaines => [
          for (final d in [10, 20, 30]) ...[n - d, n + d]
        ],
      // Une dizaine ou un dessin d'écart, ou les chiffres inversés.
      cent => [n - 10, n + 10, n - 1, n + 1, n % 10 * 10 + n ~/ 10],
      _ => [
          for (final d in [1, 2, 3]) ...[n - d, n + d]
        ],
    }
        .where((x) => x != n && x >= 1 && x <= maximum)
        .toSet()
        .toList()
      ..shuffle(hasard);
    return [n, ...pieges.take(3)]..sort();
  }
}

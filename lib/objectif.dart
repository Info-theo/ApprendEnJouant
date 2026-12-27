import 'package:flutter/material.dart';

import 'recompense.dart';
import 'style.dart';

/// Nombres de mots proposés avant une partie.
const objectifs = [10, 30, 50, 100];

/// Les objectifs encore possibles avec [restants] mots non acquis.
List<int> objectifsPossibles(int restants) {
  final possibles = objectifs.where((n) => n <= restants).toList();
  return possibles.isEmpty ? [restants] : possibles;
}

class ChoixObjectif extends StatelessWidget {
  const ChoixObjectif(
      {super.key,
      required this.restants,
      required this.unite,
      required this.couleur,
      required this.choisir});
  final int restants;
  final String unite;
  final Color couleur;
  final void Function(int) choisir;

  @override
  Widget build(BuildContext context) => Column(children: [
        const Dessin('🎯', taille: 90),
        Text('Combien de $unite veux-tu réussir ?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final n in objectifsPossibles(restants))
              SizedBox(
                height: 100,
                child: Bouton('$n',
                    taille: 40, couleur: couleur, action: () => choisir(n)),
              ),
          ],
        ),
      ]);
}

/// Avancée vers l'objectif de la partie.
class BarreObjectif extends StatelessWidget {
  const BarreObjectif(
      {super.key,
      required this.reussis,
      required this.objectif,
      required this.couleur});
  final int reussis, objectif;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Row(children: [
        const Dessin('🎯', taille: 24),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: reussis / objectif,
                minHeight: 14,
                color: couleur,
                backgroundColor: Colors.white),
          ),
        ),
        const SizedBox(width: 10),
        Text('$reussis sur $objectif'),
      ]);
}

class ObjectifAtteint extends StatelessWidget {
  const ObjectifAtteint(
      {super.key,
      required this.objectif,
      required this.unite,
      required this.couleur,
      required this.continuer,
      required this.arreter});
  final int objectif;
  final String unite;
  final Color couleur;
  final VoidCallback continuer, arreter;

  @override
  Widget build(BuildContext context) => Column(children: [
        const Dessin('🏅', taille: 120),
        Recompense('BRAVO', couleur: couleur, fete: true),
        const SizedBox(height: 12),
        Text(
            objectif == 1
                ? 'Tu as réussi !'
                : 'Tu as réussi tes $objectif $unite !',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            Bouton('Continuer',
                icone: Icons.arrow_forward,
                fondBouton: couleur,
                couleur: Colors.white,
                taille: 26,
                action: continuer),
            Bouton("J'ai fini", taille: 26, action: arreter),
          ],
        ),
      ]);
}

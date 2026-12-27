import 'package:flutter/material.dart' hide Page;

import 'style.dart';
import 'suivi.dart';

/// Demande confirmation avant d'effacer une progression.
Future<bool> confirmerEffacement(BuildContext context, String texte) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recommencer à zéro ?'),
        content: Text(texte),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Garder')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Effacer', style: TextStyle(color: rouge))),
        ],
      ),
    ) ??
    false;

/// Ce qui est acquis, réussi et à découvrir dans un jeu.
/// Renvoie true à l'écran précédent si la progression a été effacée.
class EcranDetail extends StatelessWidget {
  const EcranDetail(
      {super.key,
      required this.titre,
      required this.nom,
      required this.suivi,
      required this.image,
      required this.legende,
      this.toutMontrer = false,
      this.ecouter});
  final String titre, nom;
  final Suivi suivi;
  final String Function(String) image, legende;

  /// Vrai pour écrire aussi les mots à découvrir.
  final bool toutMontrer;

  /// Si présent, on touche un mot pour l'entendre.
  final void Function(String)? ecouter;

  Future<void> _effacer(BuildContext context) async {
    final navigateur = Navigator.of(context);
    if (!await confirmerEffacement(
        context, 'Toute la progression de « $nom » sera effacée.')) {
      return;
    }
    suivi.effacer();
    navigateur.pop(true);
  }

  @override
  Widget build(BuildContext context) => Page(children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Bouton('Retour au jeu',
              icone: Icons.arrow_back,
              action: () => Navigator.of(context).pop(false)),
        ),
        Titre(titre),
        Text(nom, textAlign: TextAlign.center),
        if (ecouter != null)
          const Text("Touche un dessin pour l'écouter.",
              textAlign: TextAlign.center),
        ..._bloc(context, 'Acquis', suivi.acquis,
            vide: "Ce qui est trouvé trois fois arrive ici.", texte: legende),
        ..._bloc(context, 'Réussi', suivi.reussis,
            vide: 'Trouve du premier coup pour remplir cette case.',
            texte: (e) =>
                '${legende(e)}\nencore ${Suivi.seuilAcquis - suivi.niveau(e)} fois'),
        ..._bloc(context, 'À découvrir', suivi.aDecouvrir,
            vide: 'Tout a été découvert.', texte: toutMontrer ? legende : null),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
              onPressed: () => _effacer(context),
              child: const Text('Recommencer ce jeu à zéro',
                  style: TextStyle(color: rouge))),
        ),
      ]);

  List<Widget> _bloc(BuildContext context, String titre, List<String> liste,
          {required String vide, String Function(String)? texte}) =>
      [
        const SizedBox(height: 22),
        Text('$titre (${liste.length})',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (liste.isEmpty) Text(vide),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final e in liste)
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: ecouter == null ? null : () => ecouter!(e),
                child: Container(
                  width: 112,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Column(children: [
                    Dessin(image(e), taille: 38),
                    if (texte != null)
                      Text(texte(e),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14)),
                  ]),
                ),
              ),
            ),
        ]),
      ];
}

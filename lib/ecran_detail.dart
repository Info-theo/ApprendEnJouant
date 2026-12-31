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

/// Ce que l'enfant a fait dans l'écran de détail.
sealed class RetourDetail {}

/// La progression du jeu a été effacée.
class Efface extends RetourDetail {}

/// L'enfant veut deviner cet élément.
class Choisi extends RetourDetail {
  Choisi(this.element);
  final String element;
}

/// Ce qui est acquis, réussi et à découvrir dans un jeu. On touche un élément
/// pour le deviner.
class EcranDetail extends StatelessWidget {
  const EcranDetail(
      {super.key,
      required this.titre,
      required this.nom,
      required this.suivi,
      required this.dessin,
      required this.legende,
      this.legendeColoree,
      this.toutMontrer = false,
      this.ecouter});
  final String titre, nom;
  final Suivi suivi;
  final Widget Function(String) dessin;
  final String Function(String) legende;

  /// La même légende, avec les lettres en couleur.
  final InlineSpan Function(String)? legendeColoree;

  /// Vrai pour écrire aussi les mots à découvrir.
  final bool toutMontrer;

  /// Si présent, un haut-parleur fait entendre le mot.
  final void Function(String)? ecouter;

  Future<void> _effacer(BuildContext context) async {
    final navigateur = Navigator.of(context);
    if (!await confirmerEffacement(
        context, 'Toute la progression de « $nom » sera effacée.')) {
      return;
    }
    suivi.effacer();
    navigateur.pop(Efface());
  }

  @override
  Widget build(BuildContext context) => Page(children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Bouton('Retour au jeu',
              icone: Icons.arrow_back,
              action: () => Navigator.of(context).pop()),
        ),
        Titre(titre),
        Text(nom, textAlign: TextAlign.center),
        const Text('Touche un dessin pour le deviner.',
            textAlign: TextAlign.center),
        if (legendeColoree != null)
          const Text.rich(
            TextSpan(children: [
              TextSpan(text: 'En gris', style: TextStyle(color: grisMuet)),
              TextSpan(text: ' : lettre muette. '),
              TextSpan(
                  text: 'En couleur',
                  style: TextStyle(color: Color(0xFFC2187A))),
              TextSpan(text: ' : lettres qui font un seul son.'),
            ]),
            textAlign: TextAlign.center,
          ),
        ..._bloc(context, 'Acquis', suivi.acquis,
            vide: "Ce qui est trouvé trois fois arrive ici.", suite: (_) => ''),
        ..._bloc(context, 'Réussi', suivi.reussis,
            vide: 'Trouve du premier coup pour remplir cette case.',
            suite: (e) =>
                '\nencore ${Suivi.seuilAcquis - suivi.niveau(e)} fois'),
        ..._bloc(context, 'À découvrir', suivi.aDecouvrir,
            vide: 'Tout a été découvert.',
            suite: toutMontrer ? (_) => '' : null),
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
          {required String vide, String Function(String)? suite}) =>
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
                onTap: () => Navigator.of(context).pop(Choisi(e)),
                child: Container(
                  width: 112,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Column(children: [
                    dessin(e),
                    if (suite != null)
                      Text.rich(
                          TextSpan(children: [
                            legendeColoree?.call(e) ??
                                TextSpan(text: legende(e)),
                            TextSpan(text: suite(e)),
                          ]),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14)),
                    if (ecouter != null)
                      IconButton(
                          onPressed: () => ecouter!(e),
                          tooltip: 'Écouter ${legende(e)}',
                          color: encre,
                          icon: const Icon(Icons.volume_up)),
                  ]),
                ),
              ),
            ),
        ]),
      ];
}

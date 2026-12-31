import 'package:flutter/material.dart';

import 'calculs.dart';
import 'couleurs.dart';
import 'donnees.dart';
import 'langues.dart';
import 'progres.dart';

const encre = Color(0xFF1F2A5A);
const encreDouce = Color(0xFF56608C);
const fond = Color(0xFFD9ECF8);
const ligne = Color(0xFFC5DCF0);
const marge = Color(0xFFF2604C);
const vert = Color(0xFF1C7F50);
const vertClair = Color(0xFFD6F3E2);
const rouge = Color(0xFFC23A28);
const rougeClair = Color(0xFFFDE1DC);
const jaune = Color(0xFFFFC93C);
const grisMuet = Color(0xFF7C8294);
const couleursSons = [Color(0xFFC2187A), Color(0xFF0B74C4)];

/// La couleur de chaque lettre du mot : gris pour une lettre muette, une autre
/// couleur pour un son composé, null pour les autres. Deux sons composés qui se
/// suivent (ch-ou) n'ont pas la même couleur. Avec [cacher], rien ne trahit les
/// lettres que l'enfant doit encore trouver.
List<Color?> couleursLettres(Mot mot, {bool cacher = false}) {
  final couleurs = List<Color?>.filled(mot.texte.length, null);
  final debut = mot.avant.length, fin = debut + mot.lettres.length;
  Groupe? precedent;
  var son = 0;
  for (final g in mot.groupes) {
    if (cacher && g.debut < fin && g.fin > debut) continue;
    if (!g.muet) {
      son = precedent != null && precedent.fin == g.debut ? 1 - son : 0;
      precedent = g;
    }
    couleurs.fillRange(g.debut, g.fin, g.muet ? grisMuet : couleursSons[son]);
  }
  return couleurs;
}

/// Une partie du mot en majuscules, avec ses couleurs.
TextSpan lettresColorees(Mot mot,
    {int debut = 0, int? fin, bool cacher = false}) {
  final couleurs = couleursLettres(mot, cacher: cacher);
  return TextSpan(children: [
    for (var i = debut; i < (fin ?? mot.texte.length); i++)
      TextSpan(
          text: mot.texte[i].toUpperCase(),
          style: TextStyle(color: couleurs[i])),
  ]);
}

Color couleurDe(Mode mode) => switch (mode) {
      Mode.debut => const Color(0xFF1F6FB2),
      Mode.facile => vert,
      Mode.moyen => const Color(0xFFB05A00),
      Mode.ecrire => const Color(0xFF7A3AA8),
    };

Color couleurNiveau(Niveau niveau) => switch (niveau) {
      Niveau.dix => const Color(0xFF1F6FB5),
      Niveau.vingt => const Color(0xFFB3306B),
      Niveau.dizaines => const Color(0xFF3F7A1F),
      Niveau.cent => const Color(0xFF8A5A00),
      Niveau.ecoute => const Color(0xFF9A3B96),
      Niveau.soustraction => const Color(0xFF6A45B0),
      Niveau.calcul => const Color(0xFF0E7C7B),
    };

Color couleurNiveauCouleur(NiveauCouleur niveau) => switch (niveau) {
      NiveauCouleur.simple => couleurDe(Mode.debut),
      NiveauCouleur.avance => const Color(0xFFB3306B),
      NiveauCouleur.melange => couleurDe(Mode.moyen),
    };

Color couleurLangue(NiveauLangue niveau) => switch (niveau) {
      NiveauLangue.ecouter => couleurDe(Mode.debut),
      NiveauLangue.lire => couleurDe(Mode.facile),
      NiveauLangue.ecrire => couleurDe(Mode.ecrire),
    };

final theme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: encre, surface: Colors.white),
  scaffoldBackgroundColor: fond,
  // Le « a » de cette police ressemble à celui que les enfants tracent.
  fontFamily: 'Comic Sans MS',
  fontFamilyFallback: const ['Chalkboard SE', 'Comic Neue', 'Roboto'],
  textTheme: const TextTheme(
    headlineLarge: TextStyle(fontWeight: FontWeight.bold, fontSize: 40),
    titleLarge: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
    bodyLarge: TextStyle(fontSize: 20),
    bodyMedium: TextStyle(fontSize: 17),
  ).apply(bodyColor: encre, displayColor: encre),
);

/// Écran de téléphone tenu debout, ou très petite fenêtre.
bool estEtroit(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

/// Écran couché assez large pour mettre deux colonnes côte à côte.
bool estCouche(BuildContext context, {double largeurMin = 600}) {
  final ecran = MediaQuery.sizeOf(context);
  return ecran.width >= largeurMin && ecran.width > ecran.height;
}

/// Un titre qui rétrécit pour tenir sur une seule ligne.
class Titre extends StatelessWidget {
  const Titre(this.texte, {super.key});
  final String texte;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(texte, style: Theme.of(context).textTheme.headlineLarge),
      );
}

/// Page qui défile, centrée et limitée en largeur sur grand écran.
class Page extends StatelessWidget {
  const Page({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(estEtroit(context) ? 10 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      );
}

/// Le dessin d'un mot.
class Dessin extends StatelessWidget {
  const Dessin(this.image, {super.key, required this.taille});
  final String image;
  final double taille;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Text(
          image,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: taille,
            height: 1.25,
            fontFamily: 'Segoe UI Emoji',
            fontFamilyFallback: const [
              'Apple Color Emoji',
              'Noto Color Emoji',
            ],
          ),
        ),
      );
}

class Bouton extends StatelessWidget {
  const Bouton(this.texte,
      {super.key,
      required this.action,
      this.icone,
      this.fondBouton = Colors.white,
      this.couleur = encre,
      this.taille = 18,
      this.autofocus = false});
  final String texte;
  final VoidCallback action;
  final IconData? icone;
  final Color fondBouton, couleur;
  final double taille;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: fondBouton,
      foregroundColor: couleur,
      minimumSize: const Size(48, 48),
      padding: EdgeInsets.symmetric(horizontal: taille, vertical: taille / 2),
      textStyle: theme.textTheme.bodyLarge!.copyWith(fontSize: taille),
    );
    final label = Text(texte);
    return icone == null
        ? FilledButton(
            onPressed: action, style: style, autofocus: autofocus, child: label)
        : FilledButton.icon(
            onPressed: action,
            style: style,
            autofocus: autofocus,
            icon: Icon(icone),
            label: label);
  }
}

/// Une page de cahier d'écolier avec ses lignes et sa marge rouge.
class Cahier extends StatelessWidget {
  const Cahier({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final trait = estEtroit(context) ? 10.0 : 22.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: CustomPaint(
        painter: _Lignes(trait),
        child: Padding(
          padding: EdgeInsets.fromLTRB(trait + 14, 12, trait - 2, 20),
          child: child,
        ),
      ),
    );
  }
}

class _Lignes extends CustomPainter {
  _Lignes(this.trait);

  /// Position de la marge rouge.
  final double trait;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final bleu = Paint()..color = ligne;
    for (var y = 30.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), bleu);
    }
    canvas.drawRect(
        Rect.fromLTWH(trait, 0, 2, size.height), Paint()..color = marge);
  }

  @override
  bool shouldRepaint(_Lignes ancien) => ancien.trait != trait;
}

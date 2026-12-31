import 'dart:async';

import 'package:flutter/material.dart' hide Page;

import 'ecran_detail.dart';
import 'objectif.dart';
import 'recompense.dart';
import 'style.dart';
import 'suivi.dart';
import 'textes.dart';
import 'voix.dart';

enum _Etape { choix, jeu, atteint }

/// Temps laissé pour voir la réponse avant de passer seul à la suite.
/// Null : on attend le bouton « Suivant » (utile aux tests).
Duration? delaiSuivant = const Duration(seconds: 2);

/// Le déroulé commun à tous les jeux : objectif, question, récompense.
mixin Partie<T extends StatefulWidget> on State<T> {
  Suivi get suivi;
  Voix get voix;
  Color get couleur;

  /// Ce que l'on réussit : « mots » ou « questions ».
  String get unite;
  String get titreDetail;

  /// Largeur d'écran à partir de laquelle les réponses vont à droite.
  double get largeurDeuxColonnes => 600;

  /// Prépare la question suivante (message compris) et la prononce. Avec
  /// [choisie], c'est la question que l'enfant a touchée dans la liste.
  /// Renvoie sa clé dans [suivi], ou null si tout est acquis.
  String? poser([String? choisie]);
  Widget enonce(BuildContext context);
  Widget reponses(BuildContext context);
  Widget detail();

  bool trouve = false;
  String message = '';
  int tour = 0;

  /// Garde la saisie en cours quand on tourne la tablette.
  final _cleReponses = GlobalKey();
  final _cleSuivant = GlobalKey();
  final _cleEntete = GlobalKey();

  Timer? _attente;
  Future<void>? _lecture;
  _Etape _etape = _Etape.choix;
  String? _cle;
  String _bravo = '';
  bool _fete = false;

  /// Nombre à réussir, ou null quand l'enfant continue librement.
  int? _objectif;
  final _reussisPartie = <String>{};

  @override
  void initState() {
    super.initState();
    voix.addListener(_voixChangee);
    _nouvellePartie();
  }

  void _nouvellePartie() {
    _objectif = null;
    _reussisPartie.clear();
    _fete = false;
    if (suivi.restants == 0) {
      _etape = _Etape.jeu;
      _suivante();
    } else {
      _etape = _Etape.choix;
      voix.dire([combienReussir(unite)]);
    }
  }

  void _commencer(int? objectif) => setState(() {
        _objectif = objectif;
        _etape = _Etape.jeu;
        _suivante();
      });

  void _suivante([String? choisie]) {
    _annulerSuite();
    tour++;
    trouve = false;
    _fete = false;
    _cle = poser(choisie);
    _montrer(_cleEntete);
    if (_cle == null) voix.dire([toutAcquis]);
  }

  /// Fait défiler la page jusqu'à cet élément s'il n'est pas visible.
  void _montrer(GlobalKey cle) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final element = cle.currentContext;
        if (element == null) return;
        Scrollable.ensureVisible(element,
            duration: const Duration(milliseconds: 300),
            alignmentPolicy: cle == _cleEntete
                ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
                : ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      });

  /// Passe à la suite, ou félicite l'enfant si l'objectif est atteint.
  void _avancer() => setState(() {
        final objectif = _objectif;
        if (objectif != null &&
            _reussisPartie.length >= objectif &&
            suivi.restants > 0) {
          _etape = _Etape.atteint;
          _fete = true;
          tour++;
          voix.dire([objectifAtteint(objectif, unite)]);
        } else {
          _suivante();
        }
      });

  /// Seule une réponse sans faute avance vers Réussi puis Acquis.
  void gagner(
      {required bool sansFaute,
      String? dire,
      Parler langue = Parler.francais,
      List<String> mots = const []}) {
    setState(() {
      trouve = true;
      final possibles = (sansFaute ? felicitations : encouragements)
          .where((b) => b != _bravo)
          .toList()
        ..shuffle();
      _bravo = possibles.first;
      if (sansFaute) {
        _reussisPartie.add(_cle!);
        final n = suivi.reussir(_cle!);
        _fete = n >= Suivi.seuilAcquis;
        message = switch (n) {
          1 => 'Bravo ! Tu as réussi.',
          2 => "Bravo ! Encore une fois et c'est acquis.",
          _ => "C'est acquis, tu le connais !",
        };
      } else {
        message = 'Trouvé ! On le reverra plus tard.';
      }
    });
    _montrer(_cleSuivant);
    _lecture =
        voix.dire([if (dire != null) dire, _bravo], langue: langue, mots: mots);
    _programmerSuite();
  }

  /// Passe seul à la suite après [delaiSuivant], sans couper la voix.
  void _programmerSuite() {
    final delai = delaiSuivant;
    if (delai == null) return;
    final question = tour;
    _attente = Timer(delai, () async {
      final attente = _attente;
      await _lecture;
      if (mounted && trouve && tour == question && attente == _attente) {
        _avancer();
      }
    });
  }

  void _annulerSuite() {
    _attente?.cancel();
    _attente = null;
  }

  /// Les voix de l'appareil peuvent arriver après le début du jeu.
  void _voixChangee() => setState(() {});

  @override
  void dispose() {
    voix.removeListener(_voixChangee);
    _annulerSuite();
    super.dispose();
  }

  Future<void> _voirDetail() async {
    _annulerSuite();
    final retour = await Navigator.of(context)
        .push(MaterialPageRoute<RetourDetail>(builder: (_) => detail()));
    if (!mounted) return;
    if (retour is Efface) {
      setState(_nouvellePartie);
    } else if (retour is Choisi) {
      setState(() {
        _etape = _Etape.jeu;
        _suivante(retour.element);
      });
    } else if (trouve && _etape == _Etape.jeu) {
      _programmerSuite();
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = Page(children: [
      _entete(),
      const SizedBox(height: 14),
      ...switch (_etape) {
        _Etape.choix => [
            ChoixObjectif(
                restants: suivi.restants,
                unite: unite,
                couleur: couleur,
                choisir: _commencer)
          ],
        _Etape.atteint => [
            ObjectifAtteint(
                objectif: _objectif!,
                unite: unite,
                couleur: couleur,
                continuer: () => _commencer(null),
                arreter: () => Navigator.of(context).pop())
          ],
        _Etape.jeu when _cle == null => [
            const Dessin('🏆', taille: 130),
            const Titre('Tout est acquis !'),
          ],
        _Etape.jeu => _jeu(context),
      },
    ]);
    return Stack(children: [
      page,
      if (_fete) Positioned.fill(child: Confettis(key: ValueKey(tour))),
    ]);
  }

  List<Widget> _jeu(BuildContext context) {
    final question = [
      Cahier(child: enonce(context)),
    ];
    final suite = [
      Semantics(
        liveRegion: true,
        child: Text(message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
      ),
      const SizedBox(height: 12),
      KeyedSubtree(key: _cleReponses, child: reponses(context)),
      if (trouve) ...[
        const SizedBox(height: 14),
        Recompense(_bravo,
            key: ValueKey('bravo$tour'), couleur: couleur, fete: _fete),
        const SizedBox(height: 14),
        Center(
          key: _cleSuivant,
          child: Bouton('Suivant',
              icone: Icons.arrow_forward,
              fondBouton: couleur,
              couleur: Colors.white,
              taille: 26,
              autofocus: true,
              action: _avancer),
        ),
      ],
    ];
    return [
      if (_objectif != null) ...[
        BarreObjectif(
            reussis: _reussisPartie.length,
            objectif: _objectif!,
            couleur: couleur),
        const SizedBox(height: 10),
      ],
      if (estCouche(context, largeurMin: largeurDeuxColonnes))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              flex: 11,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: question)),
          const SizedBox(width: 16),
          Expanded(
            flex: 9,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: suite),
          ),
        ])
      else ...[
        ...question,
        const SizedBox(height: 12),
        ...suite,
      ],
    ];
  }

  Widget _entete() {
    void retour() => Navigator.of(context).pop();
    final reussis = _Compteur('Réussi', suivi.reussis.length);
    final acquis = _Compteur('Acquis', suivi.acquis.length);
    if (estEtroit(context)) {
      // Sur un téléphone, tout tient sur une ligne.
      return Row(key: _cleEntete, children: [
        _BoutonIcone('Retour', Icons.arrow_back, retour),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(children: [reussis, const SizedBox(width: 8), acquis]),
          ),
        ),
        _BoutonIcone(titreDetail, Icons.format_list_bulleted, _voirDetail),
      ]);
    }
    return Wrap(
      key: _cleEntete,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Bouton('Retour', icone: Icons.arrow_back, action: retour),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Compteur('À découvrir', suivi.aDecouvrir.length),
          reussis,
          acquis,
        ]),
        Bouton(titreDetail, action: _voirDetail),
      ],
    );
  }
}

class _BoutonIcone extends StatelessWidget {
  const _BoutonIcone(this.nom, this.icone, this.action);
  final String nom;
  final IconData icone;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: action,
        tooltip: nom,
        icon: Icon(icone),
        color: encre,
        style: IconButton.styleFrom(
            backgroundColor: Colors.white, fixedSize: const Size(48, 48)),
      );
}

class _Compteur extends StatelessWidget {
  const _Compteur(this.nom, this.nombre);
  final String nom;
  final int nombre;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Text('$nom $nombre'),
      );
}

/// Les réponses proposées. Jusqu'à quatre, elles restent sur une seule ligne
/// pour que l'enfant voie tous les choix.
class Reponses extends StatelessWidget {
  const Reponses(this.tuiles, {super.key});
  final List<Tuile> tuiles;

  @override
  Widget build(BuildContext context) => tuiles.length <= 4
      ? FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (i, tuile) in tuiles.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              tuile,
            ],
          ]),
        )
      : Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: tuiles);
}

/// Une réponse à choisir : des lettres, un nombre, un mot ou un dessin.
class Tuile extends StatelessWidget {
  const Tuile(this.texte,
      {super.key,
      required this.refusee,
      required this.bonne,
      required this.couleur,
      required this.action,
      this.taille = 42,
      this.dessin = false,
      this.nom,
      this.enfant});
  final String texte;
  final bool refusee, bonne;
  final Color couleur;
  final double taille;

  /// Vrai si [texte] est le dessin d'un mot.
  final bool dessin;

  /// Ce que lit un lecteur d'écran à la place du dessin.
  final String? nom;

  /// Montré à la place de [texte].
  final Widget? enfant;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Material(
        color: refusee
            ? rougeClair
            : bonne
                ? vertClair
                : Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action,
          child: Container(
            constraints:
                BoxConstraints(minWidth: 88, minHeight: taille < 42 ? 64 : 88),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: refusee ? rouge : couleur, width: 6))),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: dessin || enfant != null
                  ? Semantics(
                      label: nom,
                      child: Opacity(
                          opacity: refusee ? 0.35 : 1,
                          child: enfant ?? Dessin(texte, taille: taille)))
                  : Text(texte,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: taille,
                          fontWeight: FontWeight.bold,
                          decoration:
                              refusee ? TextDecoration.lineThrough : null,
                          color: refusee
                              ? rouge
                              : bonne
                                  ? vert
                                  : encre)),
            ),
          ),
        ),
      );
}

/// La case à remplir dans un mot ou une opération.
class Trou extends StatelessWidget {
  const Trou(this.texte,
      {super.key, required this.plein, required this.couleur});
  final String texte;
  final bool plein;
  final Color couleur;

  static const style = TextStyle(
      fontSize: 60, fontWeight: FontWeight.bold, color: encre, height: 1.3);

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        constraints: const BoxConstraints(minWidth: 90),
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: plein ? vertClair : Colors.white,
          border: Border.all(color: plein ? vert : couleur, width: 4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(plein ? texte : ' ', style: style.copyWith(color: vert)),
      );
}

import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import 'couleurs.dart';
import 'ecran_detail.dart';
import 'partie.dart';
import 'progres.dart';
import 'style.dart';
import 'suivi.dart';
import 'voix.dart';

/// Le jeu des couleurs : trouver une couleur, ou le résultat d'un mélange.
class EcranCouleurs extends StatefulWidget {
  const EcranCouleurs(
      {super.key,
      required this.niveau,
      required this.progres,
      required this.voix});
  final NiveauCouleur niveau;
  final Progres progres;
  final Voix voix;

  @override
  State<EcranCouleurs> createState() => _EcranCouleursState();
}

class _EcranCouleursState extends State<EcranCouleurs> with Partie {
  late String _cle;
  late Couleur _bonne;
  Melange? _melange;
  List<Couleur> _choix = [];
  final _refusees = <Couleur>{};

  NiveauCouleur get niveau => widget.niveau;
  @override
  Suivi get suivi => widget.progres.couleurs(niveau);
  @override
  Voix get voix => widget.voix;
  @override
  Color get couleur => couleurNiveauCouleur(niveau);
  @override
  String get unite => niveau.unite;
  @override
  String get titreDetail =>
      niveau == NiveauCouleur.melange ? 'Mes mélanges' : 'Mes couleurs';

  /// Dit la couleur à trouver, ou les deux couleurs à mélanger.
  List<String> get _question => switch (_melange) {
        final m? => [m.un.nom, m.deux.nom],
        null => [_bonne.nom],
      };

  @override
  String? poser([String? choisie]) {
    if (choisie != null) suivi.choisir(choisie);
    final cle = choisie ?? suivi.suivant(premiers: 6);
    if (cle == null) return null;
    _cle = cle;
    _melange = niveau.melangeDe(cle);
    _bonne = niveau.reponse(cle);
    _choix = niveau.propositions(cle, widget.progres.hasard);
    _refusees.clear();
    message = _melange == null
        ? 'Touche la bonne couleur.'
        : 'Quelle couleur obtient-on ?';
    voix.dire(_question);
    return cle;
  }

  void _choisir(Couleur choix) {
    if (choix == _bonne) {
      gagner(sansFaute: _refusees.isEmpty, dire: _bonne.nom);
      return;
    }
    // L'enfant entend la couleur qu'il a touchée, puis la question.
    voix.dire([choix.nom, ..._question]);
    setState(() {
      _refusees.add(choix);
      message = "Ça, c'est ${choix.nom.toUpperCase()}. Essaie encore !";
    });
  }

  @override
  Widget detail() => EcranDetail(
        titre: titreDetail,
        nom: niveau.nom,
        suivi: suivi,
        dessin: (e) => switch (niveau.melangeDe(e)) {
          final m? => Row(mainAxisSize: MainAxisSize.min, children: [
              Tache(m.un, taille: 38),
              const SizedBox(width: 6),
              Tache(m.deux, taille: 38),
            ]),
          null => Tache(niveau.reponse(e), taille: 46),
        },
        legende: (e) => e.toUpperCase(),
        toutMontrer: true,
      );

  @override
  Widget enonce(BuildContext context) {
    final ecran = MediaQuery.sizeOf(context);
    final taille =
        min(ecran.width * 0.28, ecran.height * 0.2).clamp(72.0, 190.0);
    return Column(children: [
      if (_melange case final m?)
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _nommee(m.un, taille),
            _signe('+', taille),
            _nommee(m.deux, taille),
            _signe('=', taille),
            _nommee(trouve ? _bonne : null, taille),
          ]),
        )
      else ...[
        if (trouve)
          Tache(_bonne, taille: taille * 1.25)
        else
          Dessin('🎨', taille: taille),
        const SizedBox(height: 8),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(_cle.toUpperCase(), style: Trou.style)),
      ],
      const SizedBox(height: 8),
      Bouton('Écouter',
          icone: Icons.volume_up,
          fondBouton: encre,
          couleur: Colors.white,
          action: () =>
              voix.dire({..._question, if (trouve) _bonne.nom}.toList())),
    ]);
  }

  Widget _signe(String signe, double taille) => SizedBox(
        height: taille,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(child: Text(signe, style: Trou.style)),
        ),
      );

  /// Une tache et son nom, ou la place de la couleur à trouver.
  Widget _nommee(Couleur? c, double taille) => Column(children: [
        if (c != null)
          Tache(c, taille: taille)
        else
          Container(
            width: taille,
            height: taille,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: couleur, width: 4)),
            child: const Text('?', style: Trou.style),
          ),
        const SizedBox(height: 4),
        Text(c?.nom.toUpperCase() ?? '',
            style: Theme.of(context).textTheme.titleLarge),
      ]);

  @override
  Widget reponses(BuildContext context) => Reponses([
        for (final c in _choix)
          Tuile(
            '',
            key: ValueKey('couleur-${c.nom}'),
            nom: c.nom,
            refusee: _refusees.contains(c),
            bonne: trouve && c == _bonne,
            couleur: couleur,
            action: trouve || _refusees.contains(c) ? null : () => _choisir(c),
            enfant: Tache(c, taille: 80),
          ),
      ]);
}

/// Une tache de peinture.
class Tache extends StatelessWidget {
  const Tache(this.couleur, {super.key, required this.taille});
  final Couleur couleur;
  final double taille;

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: Color(couleur.code),
          // Le bord laisse voir le blanc sur le papier.
          border: Border.all(color: encreDouce, width: 1.5),
          borderRadius: BorderRadius.only(
            topLeft: Radius.elliptical(taille * 0.55, taille * 0.45),
            topRight: Radius.elliptical(taille * 0.45, taille * 0.6),
            bottomRight: Radius.elliptical(taille * 0.6, taille * 0.4),
            bottomLeft: Radius.elliptical(taille * 0.4, taille * 0.55),
          ),
        ),
      );
}

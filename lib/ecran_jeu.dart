import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import 'donnees.dart';
import 'ecran_detail.dart';
import 'jeu_ecrire.dart';
import 'partie.dart';
import 'progres.dart';
import 'style.dart';
import 'suivi.dart';
import 'voix.dart';

/// Le jeu de lecture, dans ses quatre niveaux.
class EcranJeu extends StatefulWidget {
  const EcranJeu(
      {super.key,
      required this.mode,
      required this.progres,
      required this.voix});
  final Mode mode;
  final Progres progres;
  final Voix voix;

  @override
  State<EcranJeu> createState() => _EcranJeuState();
}

class _EcranJeuState extends State<EcranJeu> with Partie {
  late Mot _mot;
  List<Son> _choix = [];
  final _refuses = <Son>{};

  Mode get mode => widget.mode;
  @override
  Suivi get suivi => widget.progres.lire(mode);
  @override
  Voix get voix => widget.voix;
  @override
  Color get couleur => couleurDe(mode);
  @override
  String get unite => 'mots';
  @override
  String get titreDetail => 'Mes mots';

  /// Le clavier a besoin de plus de place que quelques lettres.
  @override
  double get largeurDeuxColonnes => mode == Mode.ecrire ? 1000 : 600;

  @override
  String? poser([String? choisie]) {
    final mot = choisie == null
        ? widget.progres.suivant(mode)
        : widget.progres.choisi(mode, choisie);
    if (mot == null) return null;
    _mot = mot;
    _refuses.clear();
    if (mode == Mode.ecrire) {
      message = 'Écris le mot.';
    } else {
      _choix = widget.progres.propositions(mode, mot);
      message = mode == Mode.debut
          ? 'Par quelle lettre commence le mot ?'
          : mot.lettres.length == 1
              ? 'Quelle lettre manque ?'
              : 'Quelles lettres manquent ?';
    }
    voix.dire([mot.texte]);
    return mot.texte;
  }

  void _choisir(Son son) {
    if (son == _mot.son) {
      gagner(sansFaute: _refuses.isEmpty, dire: _mot.texte);
      return;
    }
    voix.dire([_mot.texte]);
    setState(() {
      _refuses.add(son);
      message = 'Pas celle-là. Essaie encore !';
    });
  }

  @override
  Widget detail() => EcranDetail(
        titre: titreDetail,
        nom: mode.nom,
        suivi: suivi,
        dessin: (e) => Dessin(Progres.mot(e).image, taille: 38),
        legende: (e) => e.toUpperCase(),
        legendeColoree: (e) => lettresColorees(Progres.mot(e)),
      );

  @override
  Widget enonce(BuildContext context) => Column(children: [
        Dessin(_mot.image,
            taille: min(MediaQuery.sizeOf(context).width * 0.28,
                    MediaQuery.sizeOf(context).height * 0.2)
                .clamp(72.0, 190.0)),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            Bouton('Le mot',
                icone: Icons.volume_up,
                fondBouton: encre,
                couleur: Colors.white,
                action: () => voix.dire([_mot.texte])),
          ],
        ),
        if (mode != Mode.ecrire) ...[
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              label: trouve ? _mot.texte : 'Mot à compléter',
              excludeSemantics: true,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text.rich(
                    lettresColorees(_mot,
                        fin: _mot.avant.length, cacher: !trouve),
                    style: Trou.style),
                Trou(_mot.lettres.toUpperCase(),
                    plein: trouve, couleur: couleur),
                Text.rich(
                    lettresColorees(_mot,
                        debut: _mot.avant.length + _mot.lettres.length,
                        cacher: !trouve),
                    style: Trou.style),
              ]),
            ),
          ),
        ],
      ]);

  @override
  Widget reponses(BuildContext context) => mode == Mode.ecrire
      ? JeuEcrire(
          key: ValueKey(tour),
          cible: _mot.texte,
          lettresEnPlus: lettresSpeciales,
          couleurs: couleursLettres(_mot),
          couleur: couleur,
          relire: () => voix.dire([_mot.texte]),
          informer: (texte) => setState(() => message = texte),
          gagner: (sansFaute) => gagner(sansFaute: sansFaute, dire: _mot.texte),
        )
      : Reponses([
          for (final son in _choix)
            Tuile(
              son.lettres.toUpperCase(),
              refusee: _refuses.contains(son),
              bonne: trouve && son == _mot.son,
              couleur: couleur,
              action:
                  trouve || _refuses.contains(son) ? null : () => _choisir(son),
            ),
        ]);
}

import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import 'ecran_detail.dart';
import 'jeu_ecrire.dart';
import 'langues.dart';
import 'partie.dart';
import 'progres.dart';
import 'style.dart';
import 'suivi.dart';
import 'voix.dart';

/// Le jeu d'anglais ou d'espagnol, dans ses trois niveaux.
class EcranLangue extends StatefulWidget {
  const EcranLangue(
      {super.key,
      required this.langue,
      required this.niveau,
      required this.progres,
      required this.voix});
  final Langue langue;
  final NiveauLangue niveau;
  final Progres progres;
  final Voix voix;

  @override
  State<EcranLangue> createState() => _EcranLangueState();
}

class _EcranLangueState extends State<EcranLangue> with Partie {
  late MotEtranger _mot;

  /// Les mots proposés.
  List<String> _choix = [];
  final _refuses = <String>{};

  Langue get langue => widget.langue;
  NiveauLangue get niveau => widget.niveau;

  /// Cet appareil peut lire les mots de la langue.
  bool get parlee => voix.parle(langue.parler);
  @override
  Suivi get suivi => widget.progres.langue(langue, niveau);
  @override
  Voix get voix => widget.voix;
  @override
  Color get couleur => couleurLangue(niveau);
  @override
  String get unite => 'mots';
  @override
  String get titreDetail => 'Mes mots';
  @override
  double get largeurDeuxColonnes => niveau == NiveauLangue.ecrire ? 1000 : 600;

  /// Sans voix, on coupe seulement la lecture en cours.
  void _dire(List<String> mots) =>
      voix.dire([], langue: langue.parler, mots: parlee ? mots : const []);
  void _ecouter() => _dire([_mot.texte]);

  @override
  String? poser([String? choisie]) {
    if (choisie != null) suivi.choisir(choisie);
    final texte = choisie ?? suivi.suivant(premiers: 12);
    if (texte == null) return null;
    _mot = langue.mot(texte);
    _refuses.clear();
    final hasard = widget.progres.hasard;
    _choix = switch (niveau) {
      NiveauLangue.ecouter || NiveauLangue.lire => [
          for (final m in langue.propositionsMots(_mot, hasard)) m.texte
        ],
      NiveauLangue.ecrire => [],
    };
    message = switch (niveau) {
      NiveauLangue.ecouter => parlee
          ? 'Écoute le mot. Quel est le bon dessin ?'
          : 'Lis le mot. Quel est le bon dessin ?',
      NiveauLangue.lire => 'Quel est le bon mot ?',
      NiveauLangue.ecrire => 'Écris le mot ${langue.enLangue}.',
    };
    _ecouter();
    return texte;
  }

  void _choisir(String choix) {
    if (choix == _mot.texte) {
      _gagner(_refuses.isEmpty);
      return;
    }
    // L'enfant entend le mot qu'il a choisi, puis celui qu'il cherche.
    _dire([choix, _mot.texte]);
    setState(() {
      _refuses.add(choix);
      message = 'Ça, c\'est ${choix.toUpperCase()}. Essaie encore !';
    });
  }

  void _gagner(bool sansFaute) => gagner(
      sansFaute: sansFaute,
      langue: langue.parler,
      mots: parlee ? [_mot.texte] : const []);

  @override
  Widget detail() => EcranDetail(
        titre: titreDetail,
        nom: niveau.nom(parlee: parlee),
        suivi: suivi,
        dessin: (e) => Dessin(langue.mot(e).image, taille: 38),
        legende: (e) => e.toUpperCase(),
        toutMontrer: true,
        ecouter: parlee ? (e) => _dire([e]) : null,
      );

  @override
  Widget enonce(BuildContext context) {
    final cache = niveau == NiveauLangue.ecouter && !trouve;
    final texte = _mot.texte.toUpperCase();
    return Column(children: [
      Dessin(cache ? niveau.image(parlee: parlee) : _mot.image,
          taille: min(MediaQuery.sizeOf(context).width * 0.28,
                  MediaQuery.sizeOf(context).height * 0.2)
              .clamp(72.0, 190.0)),
      if (parlee)
        Bouton('Écouter',
            icone: Icons.volume_up,
            fondBouton: encre,
            couleur: Colors.white,
            action: _ecouter),
      const SizedBox(height: 12),
      if (niveau == NiveauLangue.ecouter || trouve)
        FittedBox(fit: BoxFit.scaleDown, child: Text(texte, style: Trou.style)),
      // Sans la voix, le mot français lève le doute sur le dessin.
      if (trouve || !parlee && niveau == NiveauLangue.ecrire)
        Text('En français : ${_mot.francais.toUpperCase()}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge),
    ]);
  }

  @override
  Widget reponses(BuildContext context) {
    if (niveau == NiveauLangue.ecrire) {
      return JeuEcrire(
        key: ValueKey(tour),
        cible: _mot.texte,
        couleur: couleur,
        lettresEnPlus: langue.lettresEnPlus,
        relire: parlee ? _ecouter : null,
        informer: (texte) => setState(() => message = texte),
        gagner: _gagner,
      );
    }
    final dessins = niveau == NiveauLangue.ecouter;
    final tuiles = [
      for (final c in _choix)
        Tuile(
          dessins ? langue.mot(c).image : c.toUpperCase(),
          key: ValueKey('reponse-$c'),
          dessin: dessins,
          nom: dessins ? langue.mot(c).francais : null,
          taille: dessins ? 72 : 28,
          refusee: _refuses.contains(c),
          bonne: trouve && c == _mot.texte,
          couleur: couleur,
          action: trouve || _refuses.contains(c) ? null : () => _choisir(c),
        ),
    ];
    // Des mots entiers sur une seule ligne seraient trop petits.
    return dessins
        ? Reponses(tuiles)
        : Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: tuiles);
  }
}

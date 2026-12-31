import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import 'calculs.dart';
import 'ecran_detail.dart';
import 'partie.dart';
import 'progres.dart';
import 'style.dart';
import 'suivi.dart';
import 'voix.dart';

const _fondCompte = Color(0xFF9CCBF0);

/// Le jeu pour compter, reconnaître les nombres, additionner et soustraire.
class EcranCompter extends StatefulWidget {
  const EcranCompter(
      {super.key,
      required this.niveau,
      required this.progres,
      required this.voix});
  final Niveau niveau;
  final Progres progres;
  final Voix voix;

  @override
  State<EcranCompter> createState() => _EcranCompterState();
}

class _EcranCompterState extends State<EcranCompter> with Partie {
  late final _parCle = {for (final c in widget.niveau.liste) c.cle: c};
  late Calcul _calcul;
  List<int> _choix = [];
  final _refuses = <int>{};

  /// Dessins déjà touchés, dans l'ordre où l'enfant les compte.
  /// Un nombre négatif désigne une boîte de 10.
  final _touches = <int>[];

  @override
  Suivi get suivi => widget.progres.compter(widget.niveau);
  @override
  Voix get voix => widget.voix;
  @override
  Color get couleur => couleurNiveau(widget.niveau);
  @override
  String get unite => 'questions';
  @override
  String get titreDetail => 'Mes nombres';

  @override
  String? poser([String? choisie]) {
    if (choisie != null) suivi.choisir(choisie);
    final cle = choisie ?? suivi.suivant(premiers: 6);
    if (cle == null) return null;
    _calcul = _parCle[cle]!;
    _refuses.clear();
    _touches.clear();
    _choix = widget.niveau.propositions(_calcul, widget.progres.hasard);
    message = _calcul.ecouter
        ? 'Écoute bien. Quel est ce nombre ?'
        : _calcul.compter
            ? _calcul.question
            : 'Ça fait combien ?';
    voix.dire([_calcul.question]);
    return cle;
  }

  void _choisir(int n) {
    if (n == _calcul.resultat) {
      gagner(sansFaute: _refuses.isEmpty, dire: _calcul.reponse);
      return;
    }
    // À l'oreille, l'enfant compare son nombre avec celui qu'il cherche.
    voix.dire(['$n', if (_calcul.ecouter) _calcul.question]);
    setState(() {
      _refuses.add(n);
      _touches.clear();
      message = switch (_calcul.operation) {
        Operation.compterParDix =>
          'Pas encore. Touche les boîtes pour compter de 10 en 10.',
        Operation.ecouter => "Ça, c'est $n. Écoute encore !",
        Operation.moins => 'Pas encore. Touche les dessins qui restent.',
        _ => 'Pas encore. Touche les dessins pour les compter.',
      };
    });
  }

  void _toucher(int i) {
    if (trouve || _touches.contains(i)) return;
    setState(() => _touches.add(i));
    voix.dire(['${_compteA(i)}']);
  }

  /// Le nombre atteint en touchant ce dessin, ou 0 s'il n'est pas compté.
  int _compteA(int i) => _touches
      .take(_touches.indexOf(i) + 1)
      .fold(0, (total, x) => total + (x < 0 ? 10 : 1));

  @override
  Widget detail() => EcranDetail(
        titre: titreDetail,
        nom: widget.niveau.nom,
        suivi: suivi,
        dessin: (e) => Dessin(_parCle[e]!.objet.image, taille: 38),
        legende: (e) => _parCle[e]!.compter ? '${_parCle[e]!.a}' : e,
        // Sinon, rien ne distinguerait les nombres à écouter.
        toutMontrer: widget.niveau == Niveau.ecoute,
      );

  @override
  Widget enonce(BuildContext context) {
    final c = _calcul;
    // Au-delà de cette hauteur, il faudrait trop faire défiler la page.
    final hauteur = max(160.0,
        MediaQuery.sizeOf(context).height * (estCouche(context) ? 0.5 : 0.4));
    return Column(children: [
      const SizedBox(height: 8),
      if (c.ecouter)
        Dessin(c.objet.image,
            taille: min(MediaQuery.sizeOf(context).width * 0.28,
                    MediaQuery.sizeOf(context).height * 0.2)
                .clamp(72.0, 190.0))
      else
        LayoutBuilder(
            builder: (_, place) => c.operation == Operation.compterParDix
                ? _boites(place.maxWidth,
                    max(hauteur, estCouche(context) ? 240 : 400))
                : _dessins(place.maxWidth, hauteur)),
      const SizedBox(height: 10),
      // Côte à côte s'il y a la place, pour voir les réponses sans défiler.
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Bouton(c.ecouter ? 'Écouter' : 'La question',
              icone: Icons.volume_up,
              fondBouton: encre,
              couleur: Colors.white,
              action: () => voix.dire([c.question])),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (!c.compter && !c.ecouter)
                Text('${c.ecrit} = ', style: Trou.style),
              Trou('${c.resultat}', plein: trouve, couleur: couleur),
            ]),
          ),
        ],
      ),
    ]);
  }

  /// Les dessins à compter, aussi grands que la place le permet.
  Widget _dessins(double largeur, double hauteur) {
    final c = _calcul;
    final plus = c.operation == Operation.plus;
    final parLigne = plus ? 3 : 5;
    final colonnes = plus ? min(c.a, 3) + min(c.b, 3) : min(c.a, 5);
    final lignes = ((plus ? max(c.a, c.b) : c.a) / parLigne).ceil();
    final cote = min((largeur - (plus ? 70 : 0)) / colonnes,
            (hauteur / lignes - _sousDessin) / 0.85)
        .clamp(44.0, 100.0);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _groupe(0, c.a, parLigne, cote),
        if (plus) ...[
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Text('+', style: Trou.style)),
          _groupe(c.a, c.b, parLigne, cote),
        ],
      ]),
    );
  }

  /// Les dizaines rangées dans des boîtes, puis les dessins qui restent.
  Widget _boites(double largeur, double hauteur) {
    final dizaines = _calcul.a ~/ 10, unites = _calcul.a % 10;
    // On garde le nombre de boîtes par ligne qui donne les plus grands
    // dessins. Une boîte contient 2 lignes de 5 dessins.
    var parLigne = 1;
    var cote = 0.0;
    for (var p = 1; p <= dizaines; p++) {
      final lignes = (dizaines / p).ceil() + (unites > 0 ? 1 : 0);
      final possible = min(
          (largeur / p - _bordBoite) / 5, (hauteur / lignes - _bordBoite) / 2);
      if (possible > cote) (parLigne, cote) = (p, possible);
    }
    cote = min(cote, 64);
    return Column(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var l = 0; l < dizaines; l += parLigne)
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = l; i < l + parLigne && i < dizaines; i++)
              _boite(i, cote),
          ]),
      ]),
      if (unites > 0) ...[
        const SizedBox(height: 6),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: _calcul.boiteIncomplete
                ? _boiteIncomplete(unites, cote.clamp(46.0, 64.0))
                : _groupe(
                    0, unites, largeur < 500 ? 5 : 10, cote.clamp(48.0, 64.0))),
      ],
    ]);
  }

  /// Marge, bordure et espace autour des dessins d'une boîte.
  static const _bordBoite = 18.0;

  Widget _boite(int i, double cote) {
    final compte = _compteA(-1 - i);
    return Semantics(
      button: true,
      label: 'Boîte de 10 ${_calcul.objet.nom}s',
      child: InkWell(
        key: ValueKey('boite$i'),
        onTap: () => _toucher(-1 - i),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              color: compte > 0 ? _fondCompte : const Color(0xFFFFF3D6),
              border: Border.all(color: couleur, width: 3),
              borderRadius: BorderRadius.circular(12)),
          child: Stack(alignment: Alignment.center, children: [
            Column(children: [
              for (var l = 0; l < 2; l++)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var k = 0; k < 5; k++)
                    SizedBox.square(
                        dimension: cote,
                        child: FittedBox(
                            child: Dessin(_calcul.objet.image, taille: 40)))
                ]),
            ]),
            if (compte > 0) _etiquette(compte, (cote * 0.8).clamp(18.0, 36.0)),
          ]),
        ),
      ),
    );
  }

  /// Une boîte pas pleine : ses dessins se comptent un par un.
  Widget _boiteIncomplete(int nombre, double cote) => Container(
        key: const ValueKey('boiteIncomplete'),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            border: Border.all(color: couleur, width: 3),
            borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          for (var l = 0; l < 10; l += 5)
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = l; i < l + 5; i++)
                SizedBox.square(
                    dimension: cote,
                    child: i < nombre ? _dessinEnBoite(i) : _placeVide(cote)),
            ]),
        ]),
      );

  Widget _placeVide(double cote) => Center(
        child: Container(
          width: cote * 0.6,
          height: cote * 0.6,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFFD9BE86), width: 2)),
        ),
      );

  Widget _dessinEnBoite(int i) {
    final compte = _compteA(i);
    return Semantics(
      button: true,
      label: _calcul.objet.nom,
      child: InkWell(
        key: ValueKey('dessin$i'),
        onTap: () => _toucher(i),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
              color: compte > 0 ? _fondCompte : null,
              borderRadius: BorderRadius.circular(10)),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
                child:
                    FittedBox(child: Dessin(_calcul.objet.image, taille: 40))),
            if (compte > 0) _etiquette(compte, 16),
          ]),
        ),
      ),
    );
  }

  /// Le nombre atteint, écrit par-dessus le dessin.
  Widget _etiquette(int compte, double taille) => Container(
        padding: EdgeInsets.symmetric(horizontal: taille / 3),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Text('$compte',
            style: TextStyle(
                fontSize: taille, height: 1.3, fontWeight: FontWeight.bold)),
      );

  /// Des dessins rangés par lignes, numérotés quand l'enfant les touche.
  Widget _groupe(int debut, int nombre, int parLigne, double cote) =>
      Column(children: [
        for (var l = 0; l < nombre; l += parLigne)
          Padding(
            // Un espace sépare les dizaines.
            padding: EdgeInsets.only(top: l > 0 && l % 10 == 0 ? 14 : 0),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = l; i < l + parLigne; i++)
                i < nombre
                    ? _calcul.operation == Operation.moins &&
                            i >= _calcul.resultat
                        ? _enleve(i, cote)
                        : _dessin(debut + i, cote)
                    : nombre > parLigne
                        ? SizedBox(width: cote)
                        : const SizedBox.shrink(),
            ]),
          ),
      ]);

  /// Place du numéro sous un dessin, marges comprises.
  static const _sousDessin = 24.0;

  /// Un dessin enlevé par la soustraction : pâle et barré.
  Widget _enleve(int i, double cote) => SizedBox(
        key: ValueKey('enleve$i'),
        width: cote,
        child: Stack(alignment: Alignment.center, children: [
          Opacity(
              opacity: 0.35,
              child: Dessin(_calcul.objet.image, taille: cote * 0.65)),
          Icon(Icons.close, color: rouge, size: cote * 0.85),
        ]),
      );

  Widget _dessin(int i, double cote) {
    final compte = _compteA(i);
    return Semantics(
      button: true,
      label: _calcul.objet.nom,
      child: InkWell(
        key: ValueKey('dessin$i'),
        onTap: () => _toucher(i),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: cote - 4,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
              color: compte > 0 ? _fondCompte : null,
              borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Dessin(_calcul.objet.image, taille: cote * 0.65),
            Text(compte > 0 ? '$compte' : ' ',
                style: const TextStyle(
                    fontSize: 16, height: 1.2, fontWeight: FontWeight.bold)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget reponses(BuildContext context) => Reponses([
        for (final n in _choix)
          Tuile(
            '$n',
            key: ValueKey('reponse$n'),
            refusee: _refuses.contains(n),
            bonne: trouve && n == _calcul.resultat,
            couleur: couleur,
            action: trouve || _refuses.contains(n) ? null : () => _choisir(n),
          ),
      ]);
}

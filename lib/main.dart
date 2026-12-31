import 'package:flutter/material.dart' hide Page;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calculs.dart';
import 'couleurs.dart';
import 'ecran_compter.dart';
import 'ecran_couleurs.dart';
import 'ecran_detail.dart';
import 'ecran_jeu.dart';
import 'ecran_langue.dart';
import 'ecran_voix.dart';
import 'langues.dart';
import 'progres.dart';
import 'style.dart';
import 'suivi.dart';
import 'voix.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(AppLire(progres: Progres(prefs), voix: Voix(prefs)..charger()));
}

class AppLire extends StatelessWidget {
  const AppLire({super.key, required this.progres, required this.voix});
  final Progres progres;
  final Voix voix;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: "J'apprends à lire et à compter",
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: theme,
        home: Accueil(progres: progres, voix: voix),
      );
}

/// Page d'accueil : le choix de la matière.
class Accueil extends StatelessWidget {
  const Accueil({super.key, required this.progres, required this.voix});
  final Progres progres;
  final Voix voix;

  void _ouvrir(BuildContext context, Widget ecran) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ecran));

  @override
  Widget build(BuildContext context) => Page(children: [
        const SizedBox(height: 16),
        const Titre('Bonjour !'),
        Text('Que veux-tu faire ?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        // Deux rubriques par ligne au plus.
        Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 20,
            children: [
              _Rubrique(
                  "J'apprends à lire",
                  '📖',
                  vert,
                  () =>
                      _ouvrir(context, MenuLire(progres: progres, voix: voix))),
              _Rubrique(
                  "J'apprends à compter",
                  '🧮',
                  couleurNiveau(Niveau.dix),
                  () => _ouvrir(
                      context, MenuCompter(progres: progres, voix: voix))),
              _Rubrique(
                  "J'apprends les couleurs",
                  '🎨',
                  couleurNiveauCouleur(NiveauCouleur.melange),
                  () => _ouvrir(
                      context, MenuCouleurs(progres: progres, voix: voix))),
              for (final l in Langue.values)
                _Rubrique(
                    l.titre,
                    l.image,
                    l == Langue.anglais
                        ? couleurLangue(NiveauLangue.ecrire)
                        : const Color(0xFFB3306B),
                    () => _ouvrir(context,
                        MenuLangue(langue: l, progres: progres, voix: voix))),
            ],
          ),
        )),
        const SizedBox(height: 24),
        Center(
          child: TextButton.icon(
            onPressed: () => _ouvrir(context, EcranVoix(voix: voix)),
            icon: const Icon(Icons.record_voice_over),
            label: const Text('Régler les voix'),
            style: TextButton.styleFrom(
                foregroundColor: encreDouce, minimumSize: const Size(48, 48)),
          ),
        ),
      ]);
}

class _Rubrique extends StatelessWidget {
  const _Rubrique(this.nom, this.image, this.couleur, this.ouvrir);
  final String nom, image;
  final Color couleur;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 360,
        child: _Carte(
          couleur: couleur,
          ouvrir: ouvrir,
          child: Column(children: [
            Dessin(image, taille: 96),
            const SizedBox(height: 8),
            Text(nom,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 27, fontWeight: FontWeight.bold, color: couleur)),
          ]),
        ),
      );
}

class MenuLire extends StatelessWidget {
  const MenuLire({super.key, required this.progres, required this.voix});
  final Progres progres;
  final Voix voix;

  @override
  Widget build(BuildContext context) =>
      _Menu(titre: "J'apprends à lire", voix: voix, jeux: [
        for (final m in Mode.values)
          _Jeu(m.nom, m.aide, m.image, couleurDe(m), progres.lire(m), 'mots',
              () => EcranJeu(mode: m, progres: progres, voix: voix)),
      ]);
}

class MenuCompter extends StatelessWidget {
  const MenuCompter({super.key, required this.progres, required this.voix});
  final Progres progres;
  final Voix voix;

  @override
  Widget build(BuildContext context) =>
      _Menu(titre: "J'apprends à compter", voix: voix, jeux: [
        for (final n in Niveau.values)
          _Jeu(
              n.nom,
              n.aide,
              n.image,
              couleurNiveau(n),
              progres.compter(n),
              'questions',
              () => EcranCompter(niveau: n, progres: progres, voix: voix)),
      ]);
}

class MenuCouleurs extends StatelessWidget {
  const MenuCouleurs({super.key, required this.progres, required this.voix});
  final Progres progres;
  final Voix voix;

  @override
  Widget build(BuildContext context) =>
      _Menu(titre: "J'apprends les couleurs", voix: voix, jeux: [
        for (final n in NiveauCouleur.values)
          _Jeu(
              n.nom,
              n.aide,
              n.image,
              couleurNiveauCouleur(n),
              progres.couleurs(n),
              n.unite,
              () => EcranCouleurs(niveau: n, progres: progres, voix: voix)),
      ]);
}

class MenuLangue extends StatelessWidget {
  const MenuLangue(
      {super.key,
      required this.langue,
      required this.progres,
      required this.voix});
  final Langue langue;
  final Progres progres;
  final Voix voix;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: voix,
      builder: (context, _) {
        final parlee = voix.parle(langue.parler);
        return _Menu(titre: langue.titre, voix: voix, jeux: [
          for (final n in NiveauLangue.values)
            _Jeu(
                n.nom(parlee: parlee),
                n.aide(parlee: parlee),
                n.image(parlee: parlee),
                couleurLangue(n),
                progres.langue(langue, n),
                'mots',
                () => EcranLangue(
                    langue: langue, niveau: n, progres: progres, voix: voix)),
        ]);
      });
}

class _Jeu {
  const _Jeu(this.nom, this.aide, this.image, this.couleur, this.suivi,
      this.unite, this.ecran);
  final String nom, aide, image, unite;
  final Color couleur;
  final Suivi suivi;
  final Widget Function() ecran;
}

class _Menu extends StatefulWidget {
  const _Menu({required this.titre, required this.voix, required this.jeux});
  final String titre;
  final Voix voix;
  final List<_Jeu> jeux;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  Future<void> _ouvrir(_Jeu jeu) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => jeu.ecran()));
    widget.voix.dire([]); // coupe la lecture en cours
    if (mounted) setState(() {}); // la progression a pu changer
  }

  /// Remet à zéro tous les niveaux de cette matière, et d'elle seule.
  Future<void> _recommencer() async {
    final annonce = ScaffoldMessenger.of(context);
    if (!await confirmerEffacement(
        context,
        'Toute la progression de « ${widget.titre} » sera effacée. '
        'Les autres matières ne changent pas.')) {
      return;
    }
    for (final jeu in widget.jeux) {
      jeu.suivi.effacer();
    }
    if (mounted) setState(() {});
    annonce.showSnackBar(
        SnackBar(content: Text('${widget.titre} : remis à zéro.')));
  }

  @override
  Widget build(BuildContext context) {
    final colonnes = MediaQuery.sizeOf(context).width >= 840 ? 2 : 1;
    return Page(children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Bouton('Accueil',
            icone: Icons.home, action: () => Navigator.of(context).pop()),
      ),
      Titre(widget.titre),
      Text('Choisis ton jeu',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 20),
      for (var i = 0; i < widget.jeux.length; i += colonnes)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = i; k < i + colonnes; k++) ...[
                  if (k > i) const SizedBox(width: 16),
                  Expanded(
                    child: k < widget.jeux.length
                        ? _CarteJeu(widget.jeux[k],
                            ouvrir: () => _ouvrir(widget.jeux[k]))
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      const SizedBox(height: 16),
      Center(
        child: TextButton.icon(
          onPressed: _recommencer,
          icon: const Icon(Icons.restart_alt),
          label: const Text('Recommencer cette matière à zéro'),
          style: TextButton.styleFrom(
              foregroundColor: rouge, minimumSize: const Size(48, 48)),
        ),
      ),
    ]);
  }
}

class _Carte extends StatelessWidget {
  const _Carte(
      {required this.couleur, required this.ouvrir, required this.child});
  final Color couleur;
  final VoidCallback ouvrir;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: ouvrir,
          child: Container(
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: couleur, width: 6))),
            padding: const EdgeInsets.all(18),
            child: child,
          ),
        ),
      );
}

class _CarteJeu extends StatelessWidget {
  const _CarteJeu(this.jeu, {required this.ouvrir});
  final _Jeu jeu;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    final total = jeu.suivi.elements.length;
    final acquis = jeu.suivi.acquis.length;
    final reussis = jeu.suivi.reussis.length;
    return _Carte(
      couleur: jeu.couleur,
      ouvrir: ouvrir,
      child: Row(children: [
        Dessin(jeu.image, taille: 52),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(jeu.nom,
                  style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: jeu.couleur)),
              Text(jeu.aide),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  height: 12,
                  color: fond,
                  child: Row(children: [
                    if (acquis > 0)
                      Expanded(
                          flex: acquis, child: Container(color: jeu.couleur)),
                    if (reussis > 0)
                      Expanded(flex: reussis, child: Container(color: jaune)),
                    if (total > acquis + reussis)
                      Spacer(flex: total - acquis - reussis),
                  ]),
                ),
              ),
              const SizedBox(height: 4),
              Text('$acquis acquis, $reussis réussis sur $total ${jeu.unite}',
                  style: const TextStyle(color: encreDouce, fontSize: 15)),
            ],
          ),
        ),
      ]),
    );
  }
}

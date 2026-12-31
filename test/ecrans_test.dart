import 'dart:convert';
import 'dart:math';

import 'package:apprendalire/calculs.dart';
import 'package:apprendalire/couleurs.dart';
import 'package:apprendalire/donnees.dart';
import 'package:apprendalire/ecran_couleurs.dart';
import 'package:apprendalire/langues.dart';
import 'package:apprendalire/main.dart';
import 'package:apprendalire/partie.dart';
import 'package:apprendalire/progres.dart';
import 'package:apprendalire/recompense.dart';
import 'package:apprendalire/style.dart';
import 'package:apprendalire/suivi.dart';
import 'package:apprendalire/textes.dart';
import 'package:apprendalire/voix.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VoixMuette extends Voix {
  VoixMuette(super.prefs, {this.espagnol = false});
  final dits = <String>[];

  /// L'appareil a une voix espagnole.
  final bool espagnol;
  @override
  bool parle(Parler langue) => langue.enregistree || espagnol;
  @override
  Future<void> dire(List<String> textes,
      {Parler langue = Parler.francais, List<String> mots = const []}) async {
    dits.addAll([...mots, ...textes]);
  }
}

void main() {
  // Les tests touchent « Suivant » eux-mêmes, sauf ceux du passage seul.
  setUp(() => delaiSuivant = null);

  late Progres progres;
  late VoixMuette voix;

  Future<void> lancer(WidgetTester t,
      {Size? taille,
      Map<String, Object> debut = const {},
      bool espagnol = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = taille ?? const Size(900, 1300);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(debut);
    final prefs = await SharedPreferences.getInstance();
    progres = Progres(prefs, Random(3));
    voix = VoixMuette(prefs, espagnol: espagnol);
    await t.pumpWidget(AppLire(progres: progres, voix: voix));
    expect(t.takeException(), isNull);
  }

  Future<void> toucher(WidgetTester t, String texte) async {
    // Sur un téléphone, certains boutons sont des icônes.
    final cible = find.text(texte).evaluate().isEmpty
        ? find.byTooltip(texte)
        : find.text(texte).last;
    await t.ensureVisible(cible);
    await t.pumpAndSettle();
    await t.tap(cible);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Future<void> ouvrir(WidgetTester t, Mode mode,
      {Size? taille, int objectif = 10, Map<String, int>? debut}) async {
    await lancer(t, taille: taille, debut: {
      if (debut != null) 'progres_${mode.name}': jsonEncode(debut),
    });
    await toucher(t, "J'apprends à lire");
    await toucher(t, mode.nom);
    await toucher(t, '$objectif');
  }

  /// La question posée, lue à l'écran.
  Mot motAffiche() {
    final trou = find.byType(Trou).evaluate();
    if (trou.isEmpty) return Progres.mot(voix.dits.last);
    final cache = (trou.single.widget as Trou).texte.toLowerCase();
    final [avant, apres] = [
      for (final e in find.byType(Text).evaluate())
        if ((e.widget as Text).style == Trou.style)
          (e.widget as Text).textSpan!.toPlainText().toLowerCase()
    ];
    expect('$avant$cache$apres', voix.dits.last);
    return Mot('$avant[$cache]$apres', Progres.mot(voix.dits.last).image);
  }

  testWidgets('la bonne lettre envoie le mot dans Réussi', (t) async {
    await ouvrir(t, Mode.facile);
    final m = motAffiche();
    await toucher(t, m.lettres.toUpperCase());
    expect(progres.lire(Mode.facile).niveau(m.texte), 1);
    expect(find.text('Réussi 1'), findsOneWidget);
    await toucher(t, 'Suivant');
    expect(find.text('Quelle lettre manque ?'), findsOneWidget);
  });

  testWidgets('niveau 1 : trouver la première lettre, en majuscules',
      (t) async {
    await ouvrir(t, Mode.debut);
    expect(find.text('Par quelle lettre commence le mot ?'), findsOneWidget);
    final m = Progres.mot(voix.dits.last).debut!;
    expect(find.byType(Tuile), findsNWidgets(3));
    expect(find.text(m.apres.toUpperCase()), findsOneWidget);
    await toucher(t, m.lettres.toUpperCase());
    expect(progres.lire(Mode.debut).niveau(m.texte), 1);
    expect(progres.lire(Mode.facile).niveau(m.texte), 0);
  });

  testWidgets('une erreur ne fait pas avancer le mot', (t) async {
    await ouvrir(t, Mode.moyen);
    final m = motAffiche();
    // Retrouve une mauvaise lettre parmi celles affichées.
    final faux = sons.values.firstWhere((s) =>
        s.famille != m.son.famille &&
        s.lettres != m.lettres &&
        s.lettres != m.avant &&
        s.lettres != m.apres &&
        find.text(s.lettres.toUpperCase()).evaluate().isNotEmpty);
    await toucher(t, faux.lettres.toUpperCase());
    expect(find.text('Pas celle-là. Essaie encore !'), findsOneWidget);
    await toucher(t, m.lettres.toUpperCase());
    expect(progres.lire(Mode.moyen).niveau(m.texte), 0);
    expect(find.text('Suivant'), findsOneWidget);
  });

  testWidgets('la récompense change, et fait la fête quand le mot est acquis',
      (t) async {
    await ouvrir(t, Mode.facile, objectif: 30, debut: {
      for (final (i, m) in Mode.facile.liste.indexed) m.texte: i % 3,
    });
    final fetes = <int>[];
    var precedente = '';
    for (var i = 0; i < 12; i++) {
      final m = motAffiche();
      await toucher(t, m.lettres.toUpperCase());
      final r = t.widget<Recompense>(find.byType(Recompense));
      expect(felicitations, contains(r.texte));
      expect(r.texte, isNot(precedente));
      precedente = r.texte;
      final acquis =
          progres.lire(Mode.facile).niveau(m.texte) == Suivi.seuilAcquis;
      expect(find.byType(Confettis), acquis ? findsOneWidget : findsNothing);
      if (acquis) fetes.add(i);
      await toucher(t, 'Suivant');
    }
    expect(fetes.length, inExclusiveRange(0, 12));
  });

  testWidgets('à 10 mots réussis, on félicite et on peut continuer', (t) async {
    await ouvrir(t, Mode.facile);
    final reussis = <String>{};
    while (reussis.length < 10) {
      expect(find.text('${reussis.length} sur 10'), findsOneWidget);
      final m = motAffiche();
      reussis.add(m.texte);
      await toucher(t, m.lettres.toUpperCase());
      await toucher(t, 'Suivant');
    }
    expect(find.text('Tu as réussi tes 10 mots !'), findsOneWidget);
    await toucher(t, 'Continuer');
    expect(find.text('Quelle lettre manque ?'), findsOneWidget);
    expect(find.textContaining('sur 10'), findsNothing);
  });

  testWidgets('avec 2 mots restants, on finit par tout acquérir', (t) async {
    final liste = Mode.facile.liste;
    await ouvrir(t, Mode.facile, objectif: 2, debut: {
      for (final (i, m) in liste.indexed) m.texte: i < 2 ? 2 : 3,
    });
    for (var i = 0; i < 2; i++) {
      await toucher(t, motAffiche().lettres.toUpperCase());
      await toucher(t, 'Suivant');
    }
    expect(find.text('Tout est acquis !'), findsOneWidget);
  });

  testWidgets('écrire le mot juste au clavier de l\'écran', (t) async {
    await ouvrir(t, Mode.ecrire);
    final m = motAffiche();
    for (final c in m.texte.split('')) {
      await toucher(t, c.toUpperCase());
    }
    await toucher(t, 'Valider');
    expect(progres.lire(Mode.ecrire).niveau(m.texte), 1);
  });

  testWidgets('écrire faux, puis corriger au clavier physique', (t) async {
    await ouvrir(t, Mode.ecrire);
    final m = motAffiche();
    await t.enterText(find.byType(TextField), 'w' * m.texte.length);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(find.text('Pas tout à fait. Écoute bien le mot.'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.enterText(find.byType(TextField), m.texte);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('Trouvé ! On le reverra plus tard.'), findsOneWidget);
    expect(progres.lire(Mode.ecrire).niveau(m.texte), 0);
  });

  for (final mode in Mode.values) {
    testWidgets('${mode.name} tient sur un petit téléphone', (t) async {
      await ouvrir(t, mode, taille: const Size(340, 640));
      expect(t.takeException(), isNull);
      await toucher(t, 'Mes mots');
      expect(t.takeException(), isNull);
      expect(find.textContaining('À découvrir ('), findsOneWidget);
    });
  }

  for (final taille in const [
    Size(320, 568),
    Size(667, 375),
    Size(1280, 800)
  ]) {
    testWidgets('écouter un nombre et le trouver ($taille)', (t) async {
      await lancer(t, taille: taille);
      await toucher(t, "J'apprends à compter");
      await toucher(t, Niveau.ecoute.nom);
      await toucher(t, '10');
      Future<void> repondre(int n) async {
        await t.tap(find.byKey(ValueKey('reponse$n')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      final n = int.parse(voix.dits.last);
      // Le nombre n'est écrit que dans les réponses.
      expect(find.text('$n'), findsOneWidget);
      final faux = [
        for (final e in find.byType(Tuile).evaluate())
          int.parse((e.widget as Tuile).texte)
      ].firstWhere((x) => x != n);
      voix.dits.clear();
      await repondre(faux);
      expect(voix.dits, ['$faux', '$n']);
      expect(find.text("Ça, c'est $faux. Écoute encore !"), findsOneWidget);
      await repondre(n);
      expect(progres.compter(Niveau.ecoute).reussis, isEmpty);
      expect(t.getBottomLeft(find.text('Suivant')).dy,
          lessThanOrEqualTo(taille.height));
      await toucher(t, 'Mes nombres');
      await toucher(t, '84');
      expect(voix.dits.last, '84');
      await repondre(84);
      expect(progres.compter(Niveau.ecoute).reussis, ['84']);
    });
  }

  for (final niveau in Niveau.values.where((n) => n != Niveau.ecoute)) {
    testWidgets('${niveau.name} : compter, se tromper, réussir (téléphone)',
        (t) async {
      await lancer(t, taille: const Size(340, 640));
      await toucher(t, "J'apprends à compter");
      await toucher(t, niveau.nom);
      await toucher(t, '10');
      int dessins(String nom) => find
          .byWidgetPredicate((w) =>
              w.key is ValueKey<String> &&
              RegExp('^$nom[0-9]+\$')
                  .hasMatch((w.key! as ValueKey<String>).value))
          .evaluate()
          .length;
      // Deux nombres peuvent avoir la même question : on compte les dessins.
      Calcul affiche() => niveau.liste.firstWhere((c) =>
          c.question == voix.dits.last &&
          (!c.compter || c.a == dessins('boite') * 10 + dessins('dessin')));
      Future<void> repondre(int n) async {
        await t.ensureVisible(find.byKey(ValueKey('reponse$n')));
        await t.tap(find.byKey(ValueKey('reponse$n')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      final c = affiche();
      final n = c.resultat;
      final parDix = c.operation == Operation.compterParDix;
      final premier = ValueKey(parDix ? 'boite0' : 'dessin0');
      final nom = parDix ? 'boite' : 'dessin';
      final nb = parDix ? n ~/ 10 : n;
      expect(find.byKey(ValueKey('$nom${nb - 1}')), findsOneWidget);
      expect(find.byKey(ValueKey('$nom$nb')), findsNothing);
      await t.ensureVisible(find.byKey(premier));
      await t.tap(find.byKey(premier));
      await t.pumpAndSettle();
      expect(voix.dits.last, parDix ? '10' : '1');

      final faux = [for (var x = 1; x <= 100; x++) x].firstWhere((x) =>
          x != n && find.byKey(ValueKey('reponse$x')).evaluate().isNotEmpty);
      await repondre(faux);
      await repondre(n);
      expect(progres.compter(niveau).reussis, isEmpty);
      await toucher(t, 'Suivant');
      await repondre(affiche().resultat);
      expect(progres.compter(niveau).reussis.length, 1);
      await toucher(t, 'Mes nombres');
      expect(find.text('Réussi (1)'), findsOneWidget);
    });
  }

  for (final taille in [
    const Size(340, 640),
    const Size(1280, 800),
    const Size(900, 1300)
  ]) {
    for (final incomplete in [true, false]) {
      testWidgets('grands nombres, boîte incomplète $incomplete ($taille)',
          (t) async {
        final liste = Niveau.cent.liste;
        final c = liste.lastWhere((c) => c.boiteIncomplete == incomplete);
        expect(c.a, greaterThan(90));
        await lancer(t, taille: taille, debut: {
          'compter_cent': jsonEncode({
            for (final x in liste)
              if (x != c) x.cle: 3
          }),
        });
        await toucher(t, "J'apprends à compter");
        await toucher(t, Niveau.cent.nom);
        await toucher(t, '1');
        for (final (cle, dit) in [
          ('boite0', '10'),
          ('boite8', '20'),
          ('dessin0', '21'),
          ('boite1', '31'),
        ]) {
          await t.ensureVisible(find.byKey(ValueKey(cle)));
          await t.tap(find.byKey(ValueKey(cle)));
          await t.pumpAndSettle();
          expect(voix.dits.last, dit);
        }
        expect(find.byKey(const ValueKey('boite9')), findsNothing);
        expect(find.byKey(const ValueKey('boiteIncomplete')),
            incomplete ? findsOneWidget : findsNothing);
        expect(find.byKey(ValueKey('dessin${c.a % 10 - 1}')), findsOneWidget);
        expect(find.byKey(ValueKey('dessin${c.a % 10}')), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final taille in const [
    Size(320, 568), // petit téléphone
    Size(667, 375), // téléphone couché
    Size(768, 1024), // tablette debout
    Size(1280, 800), // tablette couchée
    Size(1920, 1080), // ordinateur
  ]) {
    testWidgets('chaque jeu se joue en ${taille.width}x${taille.height}',
        (t) async {
      for (final mode in Mode.values) {
        await t.pumpWidget(const SizedBox());
        await ouvrir(t, mode, taille: taille);
        final m = motAffiche();
        if (mode == Mode.ecrire) {
          await t.enterText(find.byType(TextField), m.texte);
          await toucher(t, 'Valider');
        } else {
          await toucher(t, m.lettres.toUpperCase());
        }
        // « Suivant » est visible sans que l'enfant fasse défiler la page.
        final bas = t.getBottomLeft(find.text('Suivant')).dy;
        expect(bas, lessThanOrEqualTo(taille.height), reason: mode.name);
        await toucher(t, 'Suivant');
      }
      for (final niveau in Niveau.values) {
        await t.pumpWidget(const SizedBox());
        await lancer(t, taille: taille);
        await toucher(t, "J'apprends à compter");
        await toucher(t, niveau.nom);
        await toucher(t, '10');
        expect(find.byType(Tuile), findsNWidgets(4), reason: niveau.name);
        final hauts = {
          for (final e in find.byType(Tuile).evaluate())
            t.getTopLeft(find.byWidget(e.widget)).dy
        };
        expect(hauts.length, 1, reason: 'une seule ligne');
      }
    });
  }

  for (final taille in const [
    Size(320, 568),
    Size(667, 375),
    Size(768, 1024),
    Size(1280, 800),
    Size(1920, 1080),
  ]) {
    for (final langue in Langue.values) {
      testWidgets('${langue.name} : chaque jeu se joue en $taille', (t) async {
        for (final niveau in NiveauLangue.values) {
          await t.pumpWidget(const SizedBox());
          await lancer(t, taille: taille);
          await toucher(t, langue.titre);
          await toucher(t, niveau.nom(parlee: voix.parle(langue.parler)));
          await toucher(t, '10');
          // Le mot demandé, lu sur l'écran du jeu car l'espagnol n'est pas dit.
          String demande() => progres.langue(langue, niveau).dernier!;
          Future<void> repondre({required bool juste}) async {
            final mot = langue.mot(demande());
            final bonne = mot.texte;
            if (niveau == NiveauLangue.ecrire) {
              await t.enterText(
                  find.byType(TextField), juste ? bonne : 'q' * bonne.length);
              await toucher(t, 'Valider');
              if (!juste) await t.pump(const Duration(seconds: 2));
              return;
            }
            final cible = find.byWidgetPredicate((w) =>
                w is Tuile &&
                w.action != null &&
                (w.key == ValueKey('reponse-$bonne')) == juste);
            await t.ensureVisible(cible.first);
            await t.tap(cible.first);
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: niveau.name);
          }

          final premier = demande();
          await repondre(juste: false);
          if (voix.parle(langue.parler)) expect(voix.dits.last, premier);
          await repondre(juste: true);
          expect(progres.langue(langue, niveau).niveau(premier), 0);
          expect(
              find.text(
                  'En français : ${langue.mot(premier).francais.toUpperCase()}'),
              findsOneWidget);
          expect(t.getBottomLeft(find.text('Suivant')).dy,
              lessThanOrEqualTo(taille.height),
              reason: niveau.name);
          await toucher(t, 'Suivant');
          final second = demande();
          await repondre(juste: true);
          expect(progres.langue(langue, niveau).niveau(second), 1);
          await toucher(t, 'Mes mots');
          if (voix.parle(langue.parler)) {
            final son = find.byTooltip('Écouter BEAR');
            await t.ensureVisible(son);
            await t.pumpAndSettle();
            await t.tap(son);
            await t.pumpAndSettle();
            expect(voix.dits.last, 'bear');
          } else {
            expect(find.text('NIÑO'), findsOneWidget);
            // Aucun mot espagnol n'est lu.
            final dits = voix.dits.toSet();
            expect(langue.liste.where((m) => dits.contains(m.texte)), isEmpty);
            expect(find.textContaining("l'écouter"), findsNothing);
          }
        }
      });
    }
  }

  for (final niveau in NiveauLangue.values) {
    testWidgets('anglais ${niveau.name} : le mot le plus long, au téléphone',
        (t) async {
      await lancer(t, taille: const Size(320, 568), debut: {
        'anglais_${niveau.name}': jsonEncode({
          for (final m in Langue.anglais.liste)
            if (m.texte != 'christmas tree') m.texte: 3
        }),
      });
      await toucher(t, Langue.anglais.titre);
      await toucher(t, niveau.nom(parlee: true));
      await toucher(t, '1');
      if (niveau == NiveauLangue.ecrire) {
        // L'espace se place tout seul, et s'efface aussi.
        for (final c in 'christmast'.split('')) {
          await toucher(t, c.toUpperCase());
        }
        String ecrit() =>
            t.widget<TextField>(find.byType(TextField)).controller!.text;
        expect(ecrit(), 'christmas t');
        for (final reste in ['christmas', 'christma']) {
          await t.tap(find.byIcon(Icons.backspace_outlined));
          await t.pumpAndSettle();
          expect(ecrit(), reste);
        }
        for (final c in 'stree'.split('')) {
          await toucher(t, c.toUpperCase());
        }
        await toucher(t, 'Valider');
        expect(progres.langue(Langue.anglais, niveau).acquis.length, 239);
        expect(
            progres.langue(Langue.anglais, niveau).niveau('christmas tree'), 1);
      }
    });
  }

  testWidgets('espagnol : écrire avec les touches accentuées', (t) async {
    await lancer(t, taille: const Size(320, 568), debut: {
      'espagnol_ecrire': jsonEncode({
        for (final m in Langue.espagnol.liste)
          if (m.texte != 'niño') m.texte: 3
      }),
    });
    await toucher(t, Langue.espagnol.titre);
    await toucher(t, "Niveau 3 : J'écris");
    await toucher(t, '1');
    expect(find.text('En français : GARÇON'), findsOneWidget);
    expect(find.text('Écouter'), findsNothing);
    await t.enterText(find.byType(TextField), 'nino');
    await toucher(t, 'Valider');
    expect(find.text('Presque ! Regarde bien les accents.'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    for (final c in 'ño'.split('')) {
      await toucher(t, c.toUpperCase());
    }
    await toucher(t, 'Valider');
    expect(
        progres.langue(Langue.espagnol, NiveauLangue.ecrire).niveau('niño'), 1);
  });

  testWidgets('espagnol : lu quand l\'appareil a une voix espagnole',
      (t) async {
    await lancer(t, espagnol: true);
    await toucher(t, Langue.espagnol.titre);
    await toucher(t, "Niveau 1 : J'écoute");
    await toucher(t, '10');
    final mot = Langue.espagnol.mot(voix.dits.last);
    expect(find.text('Écouter'), findsOneWidget);
    await toucher(t, 'Mes mots');
    final son = find.byTooltip('Écouter OSO');
    await t.ensureVisible(son);
    await t.pumpAndSettle();
    await t.tap(son);
    await t.pumpAndSettle();
    expect(voix.dits.last, 'oso');
    expect(find.text('Mes mots'), findsOneWidget);
    expect(mot.francais, isNotEmpty);
  });

  for (final taille in const [Size(320, 568), Size(1280, 800)]) {
    testWidgets('réglage des voix en $taille', (t) async {
      await lancer(t, taille: taille);
      await toucher(t, 'Régler les voix');
      expect(find.textContaining("n'a pas de voix"), findsOneWidget);
      final liste = find.byKey(const ValueKey('voix-anglais'));
      await t.ensureVisible(liste);
      await t.tap(liste);
      await t.pumpAndSettle();
      await toucher(t, 'Voix enregistrée');
      expect(voix.choix(Parler.anglais), Voix.enregistree);
      expect(voix.choix(Parler.francais), Voix.automatique);
      expect(voix.dits.last, 'butterfly');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('deux secondes après la réponse, le mot suivant est lu',
      (t) async {
    await ouvrir(t, Mode.facile);
    delaiSuivant = const Duration(seconds: 2);
    expect(find.text('Le son à trouver'), findsNothing);
    final m = motAffiche();
    await t.tap(find.text(m.lettres.toUpperCase()).last);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1900));
    expect(find.text('Suivant'), findsOneWidget);
    voix.dits.clear();
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    expect(find.text('Suivant'), findsNothing);
    expect(voix.dits.length, 1);
    expect(voix.dits.single, isNot(m.texte));
    expect(progres.lire(Mode.facile).reussis, [m.texte]);
  });

  testWidgets('on ne passe pas à la suite pendant « Mes mots »', (t) async {
    await ouvrir(t, Mode.facile);
    delaiSuivant = const Duration(seconds: 2);
    await t.tap(find.text(motAffiche().lettres.toUpperCase()).last);
    await t.pump();
    voix.dits.clear();
    await t.tap(find.text('Mes mots'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 5));
    expect(voix.dits, isEmpty);
    await t.tap(find.text('Retour au jeu'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    expect(voix.dits.length, 1);
    expect(find.text('Suivant'), findsNothing);
  });

  testWidgets('une mauvaise lettre fait relire le mot', (t) async {
    await ouvrir(t, Mode.facile);
    final m = motAffiche();
    final faux = t
        .widgetList<Tuile>(find.byType(Tuile))
        .firstWhere((w) => w.texte != m.lettres.toUpperCase());
    voix.dits.clear();
    await t.tap(find.byWidget(faux));
    await t.pumpAndSettle();
    expect(voix.dits, [m.texte]);
  });

  testWidgets('niveau 2 : jamais la première lettre', (t) async {
    await ouvrir(t, Mode.facile, objectif: 30);
    for (var i = 0; i < 15; i++) {
      final m = motAffiche();
      expect(m.avant, isNotEmpty);
      await toucher(t, m.lettres.toUpperCase());
      await toucher(t, 'Suivant');
    }
  });

  testWidgets('Mes mots : toucher un mot pour le deviner', (t) async {
    await lancer(t);
    await toucher(t, "J'apprends à lire");
    for (final mode in Mode.values) {
      await toucher(t, mode.nom);
      // Même avant d'avoir choisi un objectif.
      await toucher(t, 'Mes mots');
      await toucher(t, Progres.mot('tomate').image);
      expect(voix.dits.last, 'tomate', reason: mode.name);
      if (mode == Mode.ecrire) {
        await t.enterText(find.byType(TextField), 'tomate');
        await toucher(t, 'Valider');
      } else {
        await toucher(t, motAffiche().lettres.toUpperCase());
      }
      expect(progres.lire(mode).reussis, ['tomate'], reason: mode.name);
      await toucher(t, 'Suivant');
      expect(voix.dits.last, isNot('tomate'));
      await toucher(t, 'Retour');
    }
  });

  testWidgets('écrire : les couleurs arrivent quand le mot est juste',
      (t) async {
    await ouvrir(t, Mode.ecrire);
    await toucher(t, 'Mes mots');
    await toucher(t, Progres.mot('chat').image);
    Color? couleur(String lettre) =>
        t.widget<Text>(find.text(lettre).first).style!.color;
    await t.enterText(find.byType(TextField), 'chat');
    await t.pump();
    expect(couleur('T'), encre);
    await toucher(t, 'Valider');
    expect(couleur('C'), couleursSons[0]);
    expect(couleur('A'), encre);
    expect(couleur('T'), grisMuet);
  });

  testWidgets('deviner un mot compte dans la partie en cours', (t) async {
    await ouvrir(t, Mode.debut);
    await toucher(t, 'Mes mots');
    await toucher(t, Progres.mot('lama').image);
    await toucher(t, 'L');
    expect(find.text('1 sur 10'), findsOneWidget);
  });

  testWidgets('revoir un mot quand tout est acquis', (t) async {
    await lancer(t, debut: {
      'anglais_lire':
          jsonEncode({for (final m in Langue.anglais.liste) m.texte: 3}),
      'compter_dix': jsonEncode({for (final c in Niveau.dix.liste) c.cle: 3}),
    });
    await toucher(t, Langue.anglais.titre);
    await toucher(t, 'Niveau 2 : Je lis');
    expect(find.text('Tout est acquis !'), findsOneWidget);
    await toucher(t, 'Mes mots');
    await toucher(t, Langue.anglais.mot('cat').image);
    expect(voix.dits.last, 'cat');
    await toucher(t, 'CAT');
    await toucher(t, 'Suivant');
    expect(find.text('Tout est acquis !'), findsOneWidget);
    await toucher(t, 'Retour');
    await toucher(t, 'Accueil');

    await toucher(t, "J'apprends à compter");
    await toucher(t, Niveau.dix.nom);
    await toucher(t, 'Mes nombres');
    await toucher(t, '7');
    expect(find.byKey(const ValueKey('dessin6')), findsOneWidget);
    expect(find.byKey(const ValueKey('dessin7')), findsNothing);
  });

  for (final taille in const [
    Size(320, 568),
    Size(667, 375),
    Size(768, 1024),
    Size(1280, 800)
  ]) {
    testWidgets('couleurs : se tromper puis trouver ($taille)', (t) async {
      for (final niveau in NiveauCouleur.values) {
        await t.pumpWidget(const SizedBox());
        await lancer(t, taille: taille);
        await toucher(t, "J'apprends les couleurs");
        await toucher(t, niveau.nom);
        expect(voix.dits.last, combienReussir(niveau.unite));
        await toucher(t, '10');

        Future<void> choisir(String nom) async {
          await t.tap(find.byKey(ValueKey('couleur-$nom')));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }

        // La question lue : une couleur, ou les deux à mélanger.
        final cle = niveau == NiveauCouleur.melange
            ? voix.dits.sublist(voix.dits.length - 2).join(' + ')
            : voix.dits.last;
        final bonne = niveau.reponse(cle);
        final proposees = [
          for (final e in find.byType(Tuile).evaluate())
            (e.widget as Tuile).nom!
        ];
        expect(proposees.length, 4);
        final fausse = proposees.firstWhere((n) => n != bonne.nom);
        voix.dits.clear();
        await choisir(fausse);
        expect(voix.dits.first, fausse);
        expect(find.textContaining(fausse.toUpperCase()), findsWidgets);
        await choisir(bonne.nom);
        expect(voix.dits, contains(bonne.nom));
        expect(progres.couleurs(niveau).niveau(cle), 0);
        expect(find.byWidgetPredicate((w) => w is Tache && w.couleur == bonne),
            findsNWidgets(2));
        expect(t.getBottomLeft(find.text('Suivant')).dy,
            lessThanOrEqualTo(taille.height),
            reason: niveau.name);
        await toucher(t, 'Suivant');

        // Deviner une couleur choisie dans la liste.
        final choisie = niveau.cles[1];
        await toucher(t,
            niveau == NiveauCouleur.melange ? 'Mes mélanges' : 'Mes couleurs');
        await toucher(t, choisie.toUpperCase());
        await choisir(niveau.reponse(choisie).nom);
        expect(progres.couleurs(niveau).niveau(choisie), 1);
      }
    });
  }

  testWidgets('tourner la tablette garde les lettres déjà écrites', (t) async {
    await ouvrir(t, Mode.ecrire, taille: const Size(1280, 800));
    await t.enterText(find.byType(TextField), 'a');
    t.view.physicalSize = const Size(800, 1280);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'a');
  });

  testWidgets('soustraction : les dessins enlevés sont barrés', (t) async {
    await lancer(t);
    await toucher(t, "J'apprends à compter");
    await toucher(t, Niveau.soustraction.nom);
    await toucher(t, '10');
    final c = Niveau.soustraction.liste
        .firstWhere((c) => c.question == voix.dits.last);
    expect(find.byIcon(Icons.close), findsNWidgets(c.b));
    expect(find.text('${c.a} - ${c.b} = '), findsOneWidget);
    await t.tap(find.byKey(ValueKey('reponse${c.a - c.b}')));
    await t.pumpAndSettle();
    expect(voix.dits, contains('${c.a} moins ${c.b} égale ${c.a - c.b}'));
  });

  final matieres = {
    "J'apprends à lire": ['progres_facile', 'progres_ecrire'],
    "J'apprends à compter": ['compter_dix', 'compter_cent'],
    "J'apprends les couleurs": ['couleurs_simple', 'couleurs_melange'],
    "J'apprends l'anglais": ['anglais_lire', 'anglais_ecrire'],
    "J'apprends l'espagnol": ['espagnol_lire', 'espagnol_ecrire'],
  };
  for (final MapEntry(key: titre, value: cles) in matieres.entries) {
    testWidgets('$titre : on remet à zéro cette matière seulement', (t) async {
      final toutes = matieres.values.expand((c) => c).toSet();
      await lancer(t, debut: {for (final c in toutes) c: '{"x":2}'});
      final prefs = await SharedPreferences.getInstance();
      expect(find.textContaining('zéro'), findsNothing);
      await toucher(t, titre);
      await toucher(t, 'Recommencer cette matière à zéro');
      await toucher(t, 'Garder');
      expect(prefs.getKeys(), toutes);
      await toucher(t, 'Recommencer cette matière à zéro');
      await toucher(t, 'Effacer');
      expect(prefs.getKeys(), toutes.difference(cles.toSet()));
      expect(find.text('$titre : remis à zéro.'), findsOneWidget);
    });
  }

  testWidgets('après la remise à zéro, les compteurs du menu repartent à 0',
      (t) async {
    await lancer(t, debut: {'progres_facile': '{"bus":2}'});
    await toucher(t, "J'apprends à lire");
    expect(
        find.text('0 acquis, 1 réussis sur ${Mode.facile.liste.length} mots'),
        findsOneWidget);
    await toucher(t, 'Recommencer cette matière à zéro');
    await toucher(t, 'Effacer');
    expect(
        find.text('0 acquis, 0 réussis sur ${Mode.facile.liste.length} mots'),
        findsOneWidget);
    expect(progres.lire(Mode.facile).niveau('bus'), 0);
  });
}

import 'dart:io';
import 'dart:math';

import 'package:apprendalire/calculs.dart';
import 'package:apprendalire/couleurs.dart';
import 'package:apprendalire/donnees.dart';
import 'package:apprendalire/langues.dart';
import 'package:apprendalire/progres.dart';
import 'package:apprendalire/style.dart';
import 'package:apprendalire/textes.dart';
import 'package:apprendalire/verbes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Progres> nouveau([int graine = 1]) async =>
    Progres(await SharedPreferences.getInstance(), Random(graine));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('il y a 200 mots, sans doublon de mot ni de dessin', () {
    expect(mots.length, 200);
    expect(mots.map((m) => m.texte).toSet().length, 200);
    expect(mots.map((m) => m.image).toSet().length, 200);
    for (final m in mots) {
      expect(m.son.lettres, m.lettres, reason: m.texte);
    }
  });

  test('chaque son a au moins un mot, et le mode facile est simple', () {
    for (final s in sons.values) {
      expect(mots.any((m) => m.son == s), isTrue, reason: s.lettres);
    }
    final questions = Mode.facile.questions;
    expect(questions.any((m) => m.son.compose || m.avant.isEmpty), isFalse);
    expect(questions.map((m) => m.lettres).toSet(),
        'abcdefgijklmnopqrstuvwxyz'.split('').toSet());
    for (final q in questions) {
      expect(mots.any((m) => m.texte == q.texte), isTrue, reason: q.texte);
    }
  });

  test('niveau 1 : la première lettre, facile à entendre', () async {
    final p = await nouveau();
    final liste = Mode.debut.liste;
    printOnFailure('${liste.length} mots');
    expect(liste.length, greaterThanOrEqualTo(100));
    final textes = liste.map((m) => m.texte).toSet();
    for (final non in [
      'chat',
      'phoque',
      'citron',
      'girafe',
      'guitare',
      'ours',
      'oiseau',
      'ampoule',
      'hibou',
      'œuf',
      'école'
    ]) {
      expect(textes, isNot(contains(non)));
    }
    for (final m in liste) {
      expect(m.avant, isEmpty);
      expect(m.lettres.length, 1);
      expect(m.son.compose, isFalse);
      for (var i = 0; i < 20; i++) {
        final choix = p.propositions(Mode.debut, m);
        expect(choix.length, 3);
        expect(choix.where((s) => s.famille == m.son.famille), [m.son]);
        expect(choix.map((s) => s.famille).toSet().length, 3);
      }
    }
  });

  test('les propositions contiennent une seule bonne réponse', () async {
    final p = await nouveau();
    for (final mode in [Mode.facile, Mode.moyen]) {
      for (final m in mode.questions) {
        final choix = p.propositions(mode, m);
        expect(choix.length, mode == Mode.facile ? 4 : 5);
        expect(choix.map((s) => s.lettres).toSet().length, choix.length);
        expect(choix.where((s) => s.famille == m.son.famille), [m.son]);
        if (mode == Mode.facile) {
          expect(choix.any((s) => s.compose), isFalse);
        }
      }
    }
  });

  for (final mode in Mode.values) {
    test('${mode.name} : chaque mot est proposé 3 fois puis plus jamais',
        () async {
      final p = await nouveau(7);
      final vus = <String, int>{};
      String? dernier;
      Mot? m;
      while ((m = p.suivant(mode)) != null) {
        final restants = p.lire(mode).restants;
        if (restants > 1) expect(m!.texte, isNot(dernier));
        dernier = m!.texte;
        vus[dernier] = (vus[dernier] ?? 0) + 1;
        expect(p.lire(mode).reussir(m.texte), vus[dernier]);
      }
      expect(vus.length, mode.liste.length);
      expect(vus.values.toSet(), {3});
    });
  }

  for (final mode in [Mode.debut, Mode.facile]) {
    test('${mode.name} : toutes les lettres reviennent aussi souvent',
        () async {
      final p = await nouveau(5);
      final cherchees = <String, int>{}, proposees = <String, int>{};
      const tours = 460;
      for (var i = 0; i < tours; i++) {
        final m = p.suivant(mode)!;
        cherchees[m.lettres] = (cherchees[m.lettres] ?? 0) + 1;
        for (final s in p.propositions(mode, m)) {
          proposees[s.lettres] = (proposees[s.lettres] ?? 0) + 1;
        }
      }
      final lettres = mode.questions.map((m) => m.lettres).toSet();
      printOnFailure('$cherchees\n$proposees');
      expect(lettres.length, greaterThanOrEqualTo(21));
      expect(cherchees.keys.toSet(), lettres);
      final ecart = cherchees.values.reduce(max) - cherchees.values.reduce(min);
      expect(ecart, lessThanOrEqualTo(2));
      final moyenne = proposees.values.reduce((a, b) => a + b) / lettres.length;
      for (final MapEntry(key: lettre, value: n) in proposees.entries) {
        expect(n, inInclusiveRange(moyenne * 0.6, moyenne * 1.4),
            reason: lettre);
      }
    });
  }

  test('un enfant qui réussit tout voit d\'abord toutes les lettres', () async {
    final p = await nouveau(5);
    for (final mode in [Mode.debut, Mode.facile]) {
      final lettres = mode.questions.map((m) => m.lettres).toSet();
      final vues = <String>{};
      for (var i = 0; i < lettres.length + 4; i++) {
        final m = p.suivant(mode)!;
        vues.add(m.lettres);
        p.lire(mode).reussir(m.texte);
      }
      expect(vues, lettres);
    }
  });

  test('lettres muettes en gris, sons composés en couleur', () {
    final [un, deux] = couleursSons;
    const gris = grisMuet;
    expect(couleursLettres(Progres.mot('chat')), [un, un, null, gris]);
    expect(couleursLettres(Progres.mot('mouche')),
        [null, un, un, deux, deux, gris]);
    expect(couleursLettres(Progres.mot('sept')), [null, null, gris, null]);
    for (final m in mots) {
      for (final g in m.groupes) {
        expect(g.fin, inInclusiveRange(g.debut + 1, m.texte.length));
      }
    }
  });

  test('les couleurs ne donnent pas la réponse', () {
    for (final q in [...mots, for (final m in Mode.values) ...m.questions]) {
      final couleurs = couleursLettres(q, cacher: true);
      final debut = q.avant.length, fin = debut + q.lettres.length;
      expect(couleurs.sublist(debut, fin), everyElement(isNull),
          reason: q.texte);
      // Au niveau 2, ni lettre muette ni son composé (sauf le q de « qu »).
      if (Mode.facile.questions.contains(q) && q.lettres != 'q') {
        expect(couleursLettres(q)[debut], isNull,
            reason: '${q.avant}[${q.lettres}]');
      }
    }
  });

  test('ou, on, an, ai sont toujours proposés ensemble', () async {
    final p = await nouveau();
    for (final m in mots.expand((m) => [m, ...m.variantes])) {
      if (!m.son.aDistinguer) continue;
      final choix = p.propositions(Mode.moyen, m);
      expect(
          choix.map((s) => s.famille).toSet(), containsAll(famillesADistinguer),
          reason: m.texte);
      expect(choix.any((s) => s.famille == 'é'), isFalse);
      final lettres = choix.map((s) => s.lettres).toSet();
      expect(lettres, containsAll(['ou', 'ai']));
      expect(lettres.contains('om') || lettres.contains('am'),
          m.lettres.endsWith('m'));
      expect(choix.length, 5);
    }
  });

  test('les variantes sont le même mot, et ces sons dominent en moyen',
      () async {
    for (final m in mots) {
      for (final v in m.variantes) {
        expect(v.texte, m.texte);
        expect(v.son.aDistinguer, isTrue);
      }
    }
    final p = await nouveau();
    var n = 0;
    for (var i = 0; i < 1000; i++) {
      if (p.suivant(Mode.moyen)!.son.aDistinguer) n++;
    }
    expect(n, greaterThan(500));
    expect(n, lessThan(850));
  });

  test('les questions pour compter sont justes et uniques', () {
    for (final n in Niveau.values) {
      final liste = n.liste;
      expect(liste.map((c) => c.cle).toSet().length, liste.length);
      final resultats = liste.map((c) => c.resultat).toSet();
      expect(resultats.reduce(max), [10, 20, 100, 99, 100, 10, 9][n.index]);
      expect(resultats.reduce(min), [1, 11, 10, 11, 10, 2, 1][n.index]);
      for (final c in liste) {
        final choix = n.propositions(c, Random(c.resultat));
        expect(choix.toSet().length, 4, reason: c.cle);
        expect(choix, contains(c.resultat));
        expect(c.resultat, greaterThan(0));
        expect(choix.every((x) => x >= n.minimum && x <= n.maximum), isTrue);
      }
    }
    expect(const Calcul(1, Objet('pomme', '', feminin: true)).reponse,
        'une pomme');
  });

  test('nombres à écouter : une trentaine, dans toutes les dizaines', () {
    final nombres = Niveau.ecoute.liste.map((c) => c.a).toList();
    expect(nombres.length, 30);
    expect(nombres, containsAll([for (var n = 10; n <= 20; n++) n]));
    expect(nombres, containsAll([for (var d = 2; d <= 10; d++) d * 10]));
    for (final n in nombres) {
      expect(Parler.francais.estEnregistre('$n'), isTrue, reason: '$n');
    }
  });

  test('dizaines entières, puis nombres avec des unités', () {
    expect(Niveau.dizaines.liste.map((c) => c.a).toSet(),
        {for (var d = 1; d <= 10; d++) d * 10});
    final liste = Niveau.cent.liste;
    expect(liste.any((c) => c.a % 10 == 0), isFalse);
    expect(liste.map((c) => c.a ~/ 10).toSet().length, 9);
    expect(
        liste.where((c) => c.boiteIncomplete).length, inInclusiveRange(20, 25));
  });

  test('langues : chaque mot et chaque verbe est traduit', () {
    expect(verbes.length, 40);
    final francais = {...mots.map((m) => m.texte), ...verbes.keys};
    expect(francais.length, 240);
    expect({...mots.map((m) => m.image), ...verbes.values}.length, 240);
    for (final l in Langue.values) {
      expect(l.traductions.keys.toSet(), francais, reason: l.name);
      expect(l.liste.map((m) => m.texte).toSet().length, 240, reason: l.name);
    }
    expect(Langue.anglais.lettresEnPlus, isEmpty);
    expect(Langue.espagnol.lettresEnPlus, ['á', 'é', 'í', 'ñ', 'ó', 'ú', 'ü']);
  });

  test('chaque texte lu a son enregistrement, et un seul', () {
    for (final langue in Parler.values) {
      final attendus = [for (final t in langue.textes) langue.fichier(t)];
      expect(attendus.toSet().length, attendus.length, reason: langue.name);
      final dossier = Directory('assets/voix/${langue.name}');
      expect(dossier.existsSync(), langue.enregistree, reason: langue.name);
      if (!langue.enregistree) continue;
      final fichiers = {
        for (final f in dossier.listSync().cast<File>())
          'voix/${langue.name}/${f.uri.pathSegments.last}': f.lengthSync()
      };
      expect(fichiers.keys.toSet(), attendus.toSet(), reason: langue.name);
      expect(fichiers.values.reduce(min), greaterThan(1500));
    }
  });

  test('couleurs : quatre réponses que l\'on distingue bien', () {
    final hasard = Random(4);
    for (final niveau in NiveauCouleur.values) {
      expect(niveau.cles.toSet().length, niveau.cles.length);
      for (final cle in niveau.cles) {
        for (var i = 0; i < 40; i++) {
          final choix = niveau.propositions(cle, hasard);
          expect(choix.toSet().length, 4, reason: cle);
          expect(choix, contains(niveau.reponse(cle)));
          for (final a in choix) {
            for (final b in choix.where((b) => b != a)) {
              expect(a.distance(b), greaterThanOrEqualTo(150),
                  reason: '${a.nom} et ${b.nom}');
            }
          }
        }
      }
    }
    final proposees = {
      for (final cle in NiveauCouleur.avance.cles)
        for (var i = 0; i < 40; i++)
          for (final c in NiveauCouleur.avance.propositions(cle, hasard)) c.nom
    };
    expect(proposees, containsAll(NiveauCouleur.simple.cles));
    expect(NiveauCouleur.melange.reponse('jaune + rouge').nom, 'orange');
    expect(
        NiveauCouleur.simple.cles
            .toSet()
            .intersection(NiveauCouleur.avance.cles.toSet()),
        isEmpty);
  });

  test('langues : une seule bonne réponse parmi quatre', () {
    final hasard = Random(4);
    for (final l in Langue.values) {
      for (final m in l.liste) {
        final choix = l.propositionsMots(m, hasard);
        expect(choix.toSet().length, 4);
        expect(choix, contains(m));
      }
    }
  });

  test('la progression est gardée, et séparée par mode', () async {
    final p = await nouveau();
    p.lire(Mode.facile).reussir(mots.first.texte);
    final relu = await nouveau();
    expect(relu.lire(Mode.facile).niveau(mots.first.texte), 1);
    expect(relu.lire(Mode.moyen).niveau(mots.first.texte), 0);
    relu.lire(Mode.facile).effacer();
    expect((await nouveau()).lire(Mode.facile).niveau(mots.first.texte), 0);
  });
}

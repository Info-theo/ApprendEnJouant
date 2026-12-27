import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'donnees.dart';

/// Les mots sont lus par la voix française de l'appareil. Les sons seuls
/// (« je », « se », « gue », « ou »...) et les mots anglais
/// sont des enregistrements : assets/sons et assets/anglais.
class Voix {
  final _tts = FlutterTts();
  late final _lecteur = AudioPlayer();
  late final Future<void> _pret = _preparer();
  int _demande = 0;

  /// Faux si l'appareil n'a pas de voix française.
  final disponible = ValueNotifier<bool>(true);

  Future<void> _preparer() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('fr-FR');
      // 0.5 est la vitesse normale sur Android et iOS, 1 sur le web.
      await _tts.setSpeechRate(kIsWeb ? 0.8 : 0.4);
      unawaited(_verifier());
    } catch (e) {
      debugPrint('Voix indisponible : $e');
      disponible.value = false;
    }
  }

  /// Les navigateurs chargent leurs voix en retard : on réessaie avant de
  /// conclure qu'il n'y en a pas.
  Future<void> _verifier() async {
    for (var essai = 0; essai < 6; essai++) {
      if (await _tts.isLanguageAvailable('fr-FR') == true) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    disponible.value = false;
  }

  /// Joue le son et les mots anglais, puis prononce les textes. Coupe la
  /// lecture en cours.
  Future<void> dire(List<String> textes,
      {Son? son, List<String> anglais = const []}) async {
    final demande = ++_demande;
    await _pret;
    try {
      await _tts.stop();
      if (demande != _demande) return;
      final fichiers = [
        if (son != null) 'sons/${son.audio}.wav',
        for (final mot in anglais) 'anglais/${mot.replaceAll(' ', '_')}.wav',
      ];
      if (fichiers.isEmpty) await _taire();
      for (final fichier in fichiers) {
        if (demande != _demande) return;
        await _jouer(fichier);
      }
      for (final texte in textes) {
        if (demande != _demande) return;
        await _tts.speak(texte);
      }
    } catch (e) {
      debugPrint('Lecture impossible : $e');
    }
  }

  Future<void> _taire() async {
    try {
      await _lecteur.stop();
    } catch (e) {
      debugPrint('Arrêt impossible : $e');
    }
  }

  /// Un son qui ne marche pas ne doit pas empêcher de lire le mot.
  Future<void> _jouer(String fichier) async {
    try {
      await _lecteur.stop();
      final fini = _lecteur.onPlayerComplete.first
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      await _lecteur.play(AssetSource(fichier));
      await fini;
    } catch (e) {
      debugPrint('Son impossible : $e');
    }
  }
}

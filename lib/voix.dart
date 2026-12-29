import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Les textes français sont lus par la voix de l'appareil, les mots anglais
/// par des enregistrements : assets/anglais.
class Voix {
  final _tts = FlutterTts();
  AudioPlayer? _lecteur;
  late final Future<void> _pret = _preparer();
  int _demande = 0;

  /// Terminé quand la voix a fini le texte en cours, ou a été coupée.
  Completer<void>? _parole;

  /// Faux si l'appareil n'a pas de voix française.
  final disponible = ValueNotifier<bool>(true);

  Future<void> _preparer() async {
    try {
      _tts
        ..setCompletionHandler(_finir)
        ..setCancelHandler(_finir)
        ..setErrorHandler((_) => _finir());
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
      if (await _tts.isLanguageAvailable('fr-FR') == true) {
        if (essai > 0) await _tts.setLanguage('fr-FR');
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    disponible.value = false;
  }

  /// Joue les mots anglais, puis prononce les textes. Coupe la lecture en
  /// cours. Se termine à la fin de la lecture.
  Future<void> dire(List<String> textes,
      {List<String> anglais = const []}) async {
    final demande = ++_demande;
    await _pret;
    try {
      await _taire();
      for (final mot in anglais) {
        if (demande != _demande) return;
        await _jouer('anglais/${mot.replaceAll(' ', '_')}.wav');
      }
      for (final texte in textes) {
        if (demande != _demande) return;
        await _parler(texte);
      }
    } catch (e) {
      debugPrint('Lecture impossible : $e');
    }
  }

  void _finir() {
    final parole = _parole;
    _parole = null;
    if (parole != null && !parole.isCompleted) parole.complete();
  }

  Future<void> _parler(String texte) async {
    final parole = _parole = Completer<void>();
    await _tts.speak(texte);
    await parole.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  /// Coupe la lecture, et attend qu'elle soit vraiment coupée : un navigateur
  /// ignore un texte demandé pendant que le précédent s'arrête.
  Future<void> _taire() async {
    for (var essai = 0; _parole != null && essai < 20; essai++) {
      await _tts.stop();
      await _parole?.future
          .timeout(const Duration(milliseconds: 50), onTimeout: () {});
    }
    _finir();
    try {
      await _lecteur?.stop();
    } catch (e) {
      debugPrint('Arrêt impossible : $e');
    }
  }

  /// Un mot qui ne marche pas ne doit pas empêcher de lire la suite.
  Future<void> _jouer(String fichier) async {
    try {
      final lecteur = _lecteur ??= AudioPlayer();
      final fini = lecteur.onPlayerComplete.first
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      await lecteur.play(AssetSource(fichier));
      await fini;
    } catch (e) {
      debugPrint('Son impossible : $e');
    }
  }
}

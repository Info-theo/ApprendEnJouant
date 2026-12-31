import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'textes.dart';

/// Une voix installée sur l'appareil.
class VoixAppareil {
  const VoixAppareil(this.nom, this.code);
  final String nom, code;
}

/// Lit les textes avec la voix de l'appareil. S'il n'y en a pas, ou si elle ne
/// répond pas, joue l'enregistrement de assets/voix. Le parent peut changer ce
/// choix pour chaque langue.
class Voix extends ChangeNotifier {
  Voix(this._prefs);

  /// Les choix possibles, en plus du nom d'une voix de l'appareil.
  static const automatique = '', enregistree = '*enregistree';

  final SharedPreferences _prefs;
  final _tts = FlutterTts();
  AudioPlayer? _lecteur;
  late final Future<void> _pret = _preparer();
  final _voix = <Parler, List<VoixAppareil>>{};
  VoixAppareil? _active;

  /// Lectures ratées de suite : après deux, on passe à l'enregistrement.
  final _echecs = <Parler, int>{};
  int _demande = 0;

  /// Terminé quand la voix a fini le texte en cours, ou a été coupée.
  Completer<void>? _parole;
  bool _commencee = false;

  /// Cherche les voix de l'appareil, dès le démarrage.
  Future<void> charger() => _pret;

  /// Les voix de l'appareil pour cette langue, la préférée d'abord.
  List<VoixAppareil> voixAppareil(Parler langue) => _voix[langue] ?? const [];

  String choix(Parler langue) {
    final choix = _prefs.getString('voix_${langue.name}') ?? automatique;
    final possible = choix == enregistree
        ? langue.enregistree
        : voixAppareil(langue).any((v) => v.nom == choix);
    return possible ? choix : automatique;
  }

  void choisir(Parler langue, String choix) {
    _prefs.setString('voix_${langue.name}', choix);
    _echecs.remove(langue);
    notifyListeners();
  }

  /// La voix de l'appareil à utiliser, ou null pour l'enregistrement.
  VoixAppareil? voixUtilisee(Parler langue) {
    final voix = voixAppareil(langue);
    final nom = choix(langue);
    if (voix.isEmpty || nom == enregistree) return null;
    if (langue.enregistree && (_echecs[langue] ?? 0) >= 2) return null;
    return voix.firstWhere((v) => v.nom == nom, orElse: () => voix.first);
  }

  /// Faux si cette langue ne peut pas être lue sur cet appareil.
  bool parle(Parler langue) =>
      langue.enregistree || voixUtilisee(langue) != null;

  Future<void> _preparer() async {
    try {
      _tts
        ..setStartHandler(() => _commencee = true)
        ..setCompletionHandler(_finir)
        ..setCancelHandler(_finir)
        ..setErrorHandler((_) => _finir());
      // 0.5 est la vitesse normale sur Android et iOS, 1 sur le web.
      await _tts.setSpeechRate(kIsWeb ? 0.8 : 0.4);
      // Les navigateurs donnent leurs voix en retard.
      for (var essai = 0; essai < 8; essai++) {
        if (await _chercher()) return;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } catch (e) {
      debugPrint('Voix indisponible : $e');
    }
  }

  /// Relit la liste des voix. Renvoie faux si l'appareil n'en donne aucune.
  Future<bool> _chercher() async {
    final toutes = await _tts.getVoices;
    if (toutes is! List || toutes.isEmpty) return false;
    for (final langue in Parler.values) {
      final trouvees = <(int, VoixAppareil)>[];
      for (final (i, v) in toutes.whereType<Map<Object?, Object?>>().indexed) {
        final nom = '${v['name']}', code = '${v['locale']}';
        final normal = code.toLowerCase().replaceAll('_', '-');
        final rang = langue.codes.indexWhere((c) =>
            normal == c.toLowerCase() ||
            normal.startsWith('${c.toLowerCase()}-'));
        if (rang < 0 ||
            '${v['features']}'.contains('notInstalled') ||
            trouvees.any((t) => t.$2.nom == nom)) {
          continue;
        }
        // Une voix qui marche sans Internet passe avant les autres.
        final reseau = '${v['network_required']}' == '1' ? 1 : 0;
        trouvees
            .add(((rang * 2 + reseau) * 10000 + i, VoixAppareil(nom, code)));
      }
      trouvees.sort((a, b) => a.$1.compareTo(b.$1));
      _voix[langue] = [for (final t in trouvees) t.$2];
    }
    notifyListeners();
    return true;
  }

  /// Lit les [mots] étrangers, puis les [textes] français. Coupe la lecture en
  /// cours. Se termine à la fin de la lecture.
  Future<void> dire(List<String> textes,
      {Parler langue = Parler.francais, List<String> mots = const []}) async {
    final demande = ++_demande;
    await _pret;
    try {
      await _taire();
      if (_voix.isEmpty) await _chercher();
      for (final (l, texte) in [
        for (final mot in mots) (langue, mot),
        for (final texte in textes) (Parler.francais, texte),
      ]) {
        if (demande != _demande) return;
        final enregistre = l.estEnregistre(texte);
        // Sans enregistrement, seule la voix de l'appareil peut le lire.
        final voix = voixUtilisee(l) ??
            (enregistre ? null : voixAppareil(l).firstOrNull);
        if (voix != null) {
          final lu = await _parler(voix, texte);
          if (demande != _demande) return;
          _echecs[l] = lu ? 0 : (_echecs[l] ?? 0) + 1;
          if (lu) continue;
        }
        if (enregistre) await jouer(l.fichier(texte));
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

  /// Renvoie faux si la voix de l'appareil n'a rien dit.
  Future<bool> _parler(VoixAppareil voix, String texte) async {
    if (_active != voix) {
      await _tts.setLanguage(voix.code);
      await _tts.setVoice({'name': voix.nom, 'locale': voix.code});
      _active = voix;
    }
    final parole = _parole = Completer<void>();
    _commencee = false;
    final temps = Stopwatch()..start();
    unawaited(_tts.speak(texte).then<void>((_) {}, onError: (_) => _finir()));
    await parole.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    if (!_commencee) {
      // Muette : soit rien n'est venu, soit c'est fini sans avoir commencé.
      if (!parole.isCompleted) await _couper();
      return parole.isCompleted &&
          temps.elapsedMilliseconds > 250 &&
          temps.elapsedMilliseconds < 3000;
    }
    await parole.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    return true;
  }

  /// Coupe la voix, et attend qu'elle soit vraiment coupée : un navigateur
  /// ignore un texte demandé pendant que le précédent s'arrête.
  Future<void> _couper() async {
    for (var essai = 0; _parole != null && essai < 20; essai++) {
      await _tts.stop();
      await _parole?.future
          .timeout(const Duration(milliseconds: 50), onTimeout: () {});
    }
    _finir();
  }

  Future<void> _taire() async {
    await _couper();
    try {
      await _lecteur?.stop();
    } catch (e) {
      debugPrint('Arrêt impossible : $e');
    }
  }

  /// Joue un enregistrement. Un fichier qui ne marche pas ne doit pas empêcher
  /// de lire la suite.
  @protected
  Future<void> jouer(String fichier) async {
    try {
      final lecteur = _lecteur ??= AudioPlayer();
      final fini = lecteur.onPlayerComplete.first
          .timeout(const Duration(seconds: 8), onTimeout: () {});
      await lecteur.play(AssetSource(fichier));
      await Future.any([
        fini,
        lecteur.onPlayerStateChanged.firstWhere((e) => e == PlayerState.stopped)
      ]);
    } catch (e) {
      debugPrint('Son impossible : $e');
    }
  }
}

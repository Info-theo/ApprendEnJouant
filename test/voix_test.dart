import 'package:apprendalire/textes.dart';
import 'package:apprendalire/voix.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Imite la voix d'un navigateur : elle met un moment à démarrer et à
/// s'arrêter, et ignore un texte demandé pendant qu'elle parle encore.
class FauxNavigateur {
  FauxNavigateur({this.voix = francaises, this.muet = false}) {
    _messager.setMockMethodCallHandler(_canal, _repondre);
  }
  static const francaises = [
    ('Québec', 'fr-CA'),
    ('Hortense', 'fr-FR'),
    ('Paul', 'fr-FR')
  ];
  static const _canal = MethodChannel('flutter_tts');
  final _messager =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final List<(String, String)> voix;

  /// La voix existe mais ne dit rien.
  final bool muet;
  final commences = <String>[], finis = <String>[];
  String? voixActive;
  bool _parle = false;
  int _numero = 0;

  Future<void> _signaler(String evenement, [Object? detail]) =>
      _messager.handlePlatformMessage(_canal.name,
          _canal.codec.encodeMethodCall(MethodCall(evenement, detail)), (_) {});

  Future<Object?> _repondre(MethodCall appel) async {
    switch (appel.method) {
      case 'getVoices':
        return [
          for (final (nom, code) in voix) {'name': nom, 'locale': code}
        ];
      case 'setVoice':
        voixActive = (appel.arguments as Map)['name'] as String;
      case 'speak':
        if (_parle) return 1; // ignoré, comme dans flutter_tts sur le web
        final arguments = appel.arguments;
        final texte =
            (arguments is Map ? arguments['text'] : arguments) as String;
        final numero = ++_numero;
        if (muet) {
          Future<void>.delayed(const Duration(milliseconds: 5),
              () => _signaler('speak.onComplete'));
          return 1;
        }
        Future<void>.delayed(const Duration(milliseconds: 20), () {
          _parle = true;
          commences.add(texte);
          _signaler('speak.onStart');
        });
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (numero != _numero) return;
          _parle = false;
          finis.add(texte);
          _signaler('speak.onComplete');
        });
      case 'stop':
        if (!_parle) return 1; // sans effet tant que rien n'a démarré
        _numero++;
        Future<void>.delayed(const Duration(milliseconds: 30), () {
          _parle = false;
          _signaler('speak.onError', 'interrupted');
        });
    }
    return 1;
  }
}

class VoixTestee extends Voix {
  VoixTestee(super.prefs);
  final joues = <String>[];
  @override
  Future<void> jouer(String fichier) async => joues.add(fichier);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late VoixTestee voix;

  Future<FauxNavigateur> preparer(
      {List<(String, String)> voixInstallees = FauxNavigateur.francaises,
      bool muet = false,
      Map<String, Object> reglages = const {}}) async {
    SharedPreferences.setMockInitialValues(reglages);
    final navigateur = FauxNavigateur(voix: voixInstallees, muet: muet);
    voix = VoixTestee(await SharedPreferences.getInstance());
    await voix.charger();
    return navigateur;
  }

  for (final pause in [0, 10, 100, 290]) {
    test('un mot demandé $pause ms après le précédent est toujours lu',
        () async {
      final navigateur = await preparer();
      final avant = voix.dire(['Bravo', 'encore']);
      await Future<void>.delayed(Duration(milliseconds: pause));
      await voix.dire(['chat']);
      expect(navigateur.commences.last, 'chat');
      expect(navigateur.finis.last, 'chat');
      expect(navigateur.commences, isNot(contains('encore')));
      expect(voix.joues, isEmpty);
      await avant.timeout(const Duration(seconds: 1));
    });
  }

  test('la voix de l\'appareil d\'abord, l\'enregistrement sinon', () async {
    final navigateur = await preparer();
    await voix.dire(['BRAVO'], langue: Parler.anglais, mots: ['ice cream']);
    expect(voix.joues, ['voix/anglais/ice_cream.mp3']);
    expect(navigateur.finis, ['BRAVO']);
    expect(navigateur.voixActive, 'Hortense', reason: 'fr-FR avant fr-CA');
  });

  test('l\'espagnol n\'est lu que si l\'appareil a une voix', () async {
    await preparer();
    expect(voix.parle(Parler.espagnol), isFalse);
    await voix.dire([], langue: Parler.espagnol, mots: ['oso']);
    expect(voix.joues, isEmpty);

    final navigateur = await preparer(voixInstallees: [('Elena', 'es_ES')]);
    expect(voix.parle(Parler.espagnol), isTrue);
    await voix.dire([], langue: Parler.espagnol, mots: ['oso']);
    expect(navigateur.finis, ['oso']);
  });

  test('une voix qui ne dit rien est remplacée', () async {
    await preparer(muet: true);
    await voix.dire(['chat', 'BRAVO', 'pain']);
    expect(voix.joues, [
      'voix/francais/chat.mp3',
      'voix/francais/bravo.mp3',
      'voix/francais/pain.mp3'
    ]);
    expect(voix.voixUtilisee(Parler.francais), isNull);
  });

  test('sans aucune voix, on joue l\'enregistrement, sauf pour les calculs',
      () async {
    await preparer(voixInstallees: []);
    await voix.dire(['3 plus 2, ça fait combien ?', 'Combien de chats ?']);
    expect(voix.joues, ['voix/francais/combien_de_chats.mp3']);
  });

  test('les calculs sont lus par l\'appareil, même en voix enregistrée',
      () async {
    final navigateur =
        await preparer(reglages: {'voix_francais': Voix.enregistree});
    await voix.dire(['5 moins 2 égale 3', 'BRAVO']);
    expect(navigateur.finis, ['5 moins 2 égale 3']);
    expect(voix.joues, ['voix/francais/bravo.mp3']);
  });

  test('le choix du parent est suivi et gardé', () async {
    var navigateur = await preparer();
    voix.choisir(Parler.francais, 'Paul');
    await voix.dire(['chat']);
    expect(navigateur.voixActive, 'Paul');
    voix.choisir(Parler.francais, Voix.enregistree);
    await voix.dire(['chat']);
    expect(voix.joues, ['voix/francais/chat.mp3']);
    expect((await SharedPreferences.getInstance()).getString('voix_francais'),
        Voix.enregistree);

    // Une voix désinstallée : retour au choix automatique.
    navigateur = await preparer(reglages: {'voix_francais': 'Disparue'});
    expect(voix.choix(Parler.francais), Voix.automatique);
    await voix.dire(['chat']);
    expect(navigateur.voixActive, 'Hortense');
  });
}

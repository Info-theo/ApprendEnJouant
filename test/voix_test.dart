import 'package:apprendalire/voix.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Imite la voix d'un navigateur : elle met un moment à démarrer et à
/// s'arrêter, et ignore un texte demandé pendant qu'elle parle encore.
class FauxNavigateur {
  FauxNavigateur() {
    _messager.setMockMethodCallHandler(_canal, _repondre);
  }
  static const _canal = MethodChannel('flutter_tts');
  final _messager =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final commences = <String>[], finis = <String>[];
  bool _parle = false;
  int _numero = 0;

  Future<void> _signaler(String evenement, [Object? detail]) =>
      _messager.handlePlatformMessage(_canal.name,
          _canal.codec.encodeMethodCall(MethodCall(evenement, detail)), (_) {});

  Future<Object?> _repondre(MethodCall appel) async {
    switch (appel.method) {
      case 'speak':
        if (_parle) return 1; // ignoré, comme dans flutter_tts sur le web
        final arguments = appel.arguments;
        final texte =
            (arguments is Map ? arguments['text'] : arguments) as String;
        final numero = ++_numero;
        Future<void>.delayed(const Duration(milliseconds: 20), () {
          _parle = true;
          commences.add(texte);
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
      case 'isLanguageAvailable':
        return true;
    }
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final pause in [0, 10, 100, 290]) {
    test('un mot demandé $pause ms après le précédent est toujours lu',
        () async {
      final navigateur = FauxNavigateur();
      final voix = Voix();
      final avant = voix.dire(['Bravo', 'encore']);
      await Future<void>.delayed(Duration(milliseconds: pause));
      await voix.dire(['chat']);
      expect(navigateur.commences.last, 'chat');
      expect(navigateur.finis.last, 'chat');
      expect(navigateur.commences, isNot(contains('encore')));
      await avant.timeout(const Duration(seconds: 1));
    });
  }

  test('les textes sont lus en entier, dans l\'ordre', () async {
    final navigateur = FauxNavigateur();
    await Voix().dire(['chat', 'BRAVO']);
    expect(navigateur.finis, ['chat', 'BRAVO']);
  });
}

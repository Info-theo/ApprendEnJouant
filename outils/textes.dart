import 'dart:io';

import 'package:apprendalire/textes.dart';

/// Liste les textes d'une langue et leur fichier, pour enregistrer_voix.ps1 :
/// dart run outils/textes.dart francais
void main(List<String> arguments) {
  final parler = Parler.values.byName(arguments.single);
  File('build/textes_${parler.name}.tsv')
    ..createSync(recursive: true)
    ..writeAsStringSync([
      for (final t in parler.textes) '${parler.fichier(t)}\t$t\n',
    ].join());
}

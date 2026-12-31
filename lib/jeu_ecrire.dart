import 'dart:async';

import 'package:flutter/material.dart';

import 'donnees.dart';
import 'style.dart';

const _accents = 'àâäáéèêëîïíôöóùûüúçñ';
const _simples = 'aaaaeeeeiiiooouuuucn';

String sansAccent(String texte) => texte.split('').map((c) {
      final i = _accents.indexOf(c);
      return i < 0 ? c : _simples[i];
    }).join();

/// Lettres accentuées utiles pour écrire les mots de l'application.
final lettresSpeciales = ({for (final m in mots) ...m.texte.split('')}
    .where((c) => !RegExp('[a-z]').hasMatch(c))
    .toList()
  ..sort());

/// L'enfant écrit le mot entier, au clavier de l'écran ou de l'ordinateur.
class JeuEcrire extends StatefulWidget {
  const JeuEcrire(
      {super.key,
      required this.cible,
      this.lettresEnPlus = const [],
      this.couleurs,
      required this.couleur,
      this.relire,
      required this.informer,
      required this.gagner});

  /// Le mot à écrire, en minuscules. Les espaces se placent tout seuls.
  final String cible;

  /// Rangée de lettres accentuées, s'il en faut.
  final List<String> lettresEnPlus;

  /// Couleur de chaque lettre, montrée quand le mot est juste.
  final List<Color?>? couleurs;
  final Color couleur;

  /// Redit le mot après une erreur, si la langue est lue.
  final VoidCallback? relire;
  final void Function(String) informer;
  final void Function(bool sansFaute) gagner;

  @override
  State<JeuEcrire> createState() => _JeuEcrireState();
}

class _JeuEcrireState extends State<JeuEcrire> {
  final _saisie = TextEditingController();
  final _focus = FocusNode();
  Timer? _reprise;
  int _fautes = 0;
  bool _corrige = false; // les cases vertes et rouges sont affichées
  bool _gagne = false;

  String get _cible => widget.cible;

  @override
  void dispose() {
    _reprise?.cancel();
    _saisie.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _ecrire(String texte) {
    if (_corrige) return;
    var t = texte.toLowerCase().replaceAll(RegExp('[^a-zà-öø-ÿœ]'), '');
    if (_cible.contains('œ')) t = t.replaceFirst('oe', 'œ');
    for (var i = _cible.indexOf(' '); i >= 0; i = _cible.indexOf(' ', i + 1)) {
      if (t.length > i) t = '${t.substring(0, i)} ${t.substring(i)}';
    }
    if (t.length > _cible.length) t = t.substring(0, _cible.length);
    setState(() => _saisie.value = TextEditingValue(
        text: t, selection: TextSelection.collapsed(offset: t.length)));
  }

  void _valider() {
    if (_corrige) return;
    _focus.requestFocus();
    final t = _saisie.text;
    if (t.length < _cible.length) {
      widget.informer('Il manque encore des lettres.');
      return;
    }
    setState(() => _corrige = true);
    if (t == _cible) {
      _gagne = true;
      widget.gagner(_fautes == 0);
      return;
    }
    if (sansAccent(t) == sansAccent(_cible)) {
      widget.informer('Presque ! Regarde bien les accents.');
    } else {
      _fautes++;
      widget.informer(_fautes == 1
          ? (widget.relire == null
              ? 'Pas tout à fait. Essaie encore !'
              : 'Pas tout à fait. Écoute bien le mot.')
          : 'Regarde et recopie : ${_cible.toUpperCase()}');
      widget.relire?.call();
    }
    // On garde le début juste : l'enfant reprend à la première erreur.
    _reprise = Timer(const Duration(milliseconds: 1600), () {
      var juste = 0;
      while (t[juste] == _cible[juste]) {
        juste++;
      }
      _corrige = false;
      _ecrire(t.substring(0, juste));
    });
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Stack(children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (var i = 0; i < _cible.length; i++) _case(i)],
          ),
          // Champ invisible : il reçoit le clavier de l'ordinateur sans
          // ouvrir celui de la tablette.
          if (!_gagne)
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: _saisie,
                  focusNode: _focus,
                  autofocus: true,
                  readOnly: _corrige,
                  keyboardType: TextInputType.none,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableInteractiveSelection: false,
                  decoration: const InputDecoration(labelText: 'Écris le mot'),
                  onChanged: (t) {
                    // Accent en cours de frappe (touche ^) : on attend.
                    if (!_saisie.value.isComposingRangeValid) _ecrire(t);
                  },
                  onEditingComplete: _valider,
                ),
              ),
            ),
        ]),
        if (!_gagne) ...[
          const SizedBox(height: 16),
          for (final rangee in [
            'azertyuiop'.split(''),
            'qsdfghjklm'.split(''),
            [...'wxcvbn'.split(''), '⌫'],
            if (widget.lettresEnPlus.isNotEmpty) widget.lettresEnPlus,
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final c in rangee) _touche(c)],
            ),
          const SizedBox(height: 12),
          Bouton('Valider',
              fondBouton: widget.couleur,
              couleur: Colors.white,
              taille: 24,
              action: _valider),
        ],
      ]);

  Widget _case(int i) {
    if (_cible[i] == ' ') return const SizedBox(width: 14);
    final t = _saisie.text;
    // La case à remplir, après l'espace s'il y en a un.
    var curseur = t.length;
    if (curseur < _cible.length && _cible[curseur] == ' ') curseur++;
    final lettre = i < t.length ? t[i] : '';
    final juste = lettre == _cible[i];
    final couleur = _corrige
        ? (juste ? vert : rouge)
        : (i == curseur ? widget.couleur : encreDouce);
    return Flexible(
      child: Container(
        height: 62,
        constraints: const BoxConstraints(maxWidth: 58),
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _corrige ? (juste ? vertClair : rougeClair) : Colors.white,
          border: Border.all(
              color: couleur, width: !_corrige && i == curseur ? 4 : 2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: FittedBox(
          child: Text(lettre.isEmpty ? ' ' : lettre.toUpperCase(),
              style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: _gagne && widget.couleurs != null
                      ? widget.couleurs![i] ?? encre
                      : _corrige
                          ? couleur
                          : encre)),
        ),
      ),
    );
  }

  Widget _touche(String c) => Flexible(
        child: Container(
          height: 52,
          constraints: const BoxConstraints(maxWidth: 62),
          margin: const EdgeInsets.all(2.5),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              canRequestFocus: false,
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                final t = _saisie.text;
                _ecrire(c != '⌫'
                    ? t + c
                    : t.isEmpty
                        ? t
                        : t.substring(0, t.length - 1));
              },
              child: Center(
                child: c == '⌫'
                    ? const Icon(Icons.backspace_outlined,
                        color: encre, semanticLabel: 'Effacer')
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c.toUpperCase(),
                            style: const TextStyle(fontSize: 25))),
              ),
            ),
          ),
        ),
      );
}

import 'dart:math';

import 'package:flutter/material.dart';

import 'style.dart';

const felicitations = ['BRAVO', 'SUPER', 'GÉNIAL', 'CHAMPION'];
const encouragements = ['TROUVÉ', 'BIEN JOUÉ'];

/// Épelle le mot lettre par lettre (B R A V O), puis l'assemble : BRAVO !
class Recompense extends StatefulWidget {
  const Recompense(this.texte,
      {super.key, required this.couleur, this.fete = false});
  final String texte;
  final Color couleur;
  final bool fete;

  @override
  State<Recompense> createState() => _RecompenseState();
}

class _RecompenseState extends State<Recompense>
    with SingleTickerProviderStateMixin {
  // Le tout tient dans les deux secondes avant le mot suivant.
  static const _epelle = 1100;
  static const _assemblage = 700;

  late final double _parLettre = _epelle / widget.texte.length;
  late final _temps = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _epelle + _assemblage));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _temps.value = 1;
    } else if (_temps.isDismissed) {
      _temps.forward();
    }
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${widget.texte} !',
        excludeSemantics: true,
        child: SizedBox(
          height: 76,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedBuilder(
              animation: _temps,
              builder: (_, __) {
                final ms = _temps.value * (_epelle + _assemblage);
                final fin = ((ms - _epelle) / _assemblage).clamp(0.0, 1.0);
                final assemble = fin > 0;
                return Transform.scale(
                  // Le mot entier rebondit quand il s'assemble.
                  scale: 1 + 0.25 * sin(fin * pi),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (assemble) Dessin(widget.fete ? '🏆' : '⭐', taille: 40),
                    const SizedBox(width: 10),
                    for (final (i, c) in widget.texte.split('').indexed)
                      _lettre(c, i,
                          ((ms - i * _parLettre) / 320).clamp(0.0, 1.0), fin),
                    if (assemble) _texte(' !', widget.couleur),
                    const SizedBox(width: 10),
                    if (assemble) Dessin(widget.fete ? '🎉' : '⭐', taille: 40),
                  ]),
                );
              },
            ),
          ),
        ),
      );

  Widget _lettre(String c, int i, double arrivee, double fin) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 9 * (1 - fin) + 1),
        child: Transform.scale(
          scale: Curves.easeOutBack.transform(arrivee),
          child: _texte(c, [widget.couleur, encre, marge][i % 3]),
        ),
      );

  Widget _texte(String t, Color couleur) => Text(t,
      style: TextStyle(
          fontSize: 48,
          height: 1.2,
          fontWeight: FontWeight.bold,
          color: couleur));
}

/// Pluie de confettis quand un mot est acquis.
class Confettis extends StatefulWidget {
  const Confettis({super.key});

  @override
  State<Confettis> createState() => _ConfettisState();
}

class _ConfettisState extends State<Confettis>
    with SingleTickerProviderStateMixin {
  late final _temps =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _temps.isDismissed) {
      _temps.forward();
    }
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: CustomPaint(painter: _Pluie(_temps)));
}

class _Pluie extends CustomPainter {
  _Pluie(this.temps) : super(repaint: temps);
  final Animation<double> temps;
  static const _couleurs = [jaune, marge, vert, Color(0xFF7A3AA8), encre];

  @override
  void paint(Canvas canvas, Size size) {
    if (temps.value == 0 || temps.value == 1) return;
    final hasard = Random(5);
    for (var i = 0; i < 90; i++) {
      final x = hasard.nextDouble() * size.width;
      final depart = hasard.nextDouble() * 0.45;
      final tour = hasard.nextDouble() * 6 + 3;
      final t = (temps.value - depart) / 0.55;
      if (t <= 0 || t >= 1) continue;
      canvas
        ..save()
        ..translate(x + 24 * sin(t * tour), t * (size.height + 40) - 20)
        ..rotate(t * tour)
        ..drawRect(const Rect.fromLTWH(-6, -4, 12, 8),
            Paint()..color = _couleurs[i % _couleurs.length])
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Pluie ancien) => false;
}

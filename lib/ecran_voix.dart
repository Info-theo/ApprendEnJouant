import 'package:flutter/material.dart' hide Page;

import 'style.dart';
import 'textes.dart';
import 'voix.dart';

/// Réglage de la voix de chaque langue.
class EcranVoix extends StatelessWidget {
  const EcranVoix({super.key, required this.voix});
  final Voix voix;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: voix,
        builder: (context, _) => Page(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Bouton('Accueil',
                icone: Icons.home, action: () => Navigator.of(context).pop()),
          ),
          const Titre('Les voix'),
          Text(
              "L'application lit avec la voix de l'appareil. S'il n'en a pas, "
              'elle joue des mots enregistrés.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          for (final langue in Parler.values) ...[
            _ReglageVoix(langue, voix),
            const SizedBox(height: 16),
          ],
        ]),
      );
}

class _ReglageVoix extends StatelessWidget {
  const _ReglageVoix(this.langue, this.voix);
  final Parler langue;
  final Voix voix;

  @override
  Widget build(BuildContext context) {
    final utilisee = voix.voixUtilisee(langue);
    final parle = voix.parle(langue);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Dessin(langue.image, taille: 36),
          const SizedBox(width: 12),
          Expanded(
              child: Text(langue.nom,
                  style: Theme.of(context).textTheme.titleLarge)),
        ]),
        const SizedBox(height: 8),
        if (parle) ...[
          DropdownButton<String>(
            key: ValueKey('voix-${langue.name}'),
            value: voix.choix(langue),
            isExpanded: true,
            // Une voix peut avoir un nom long.
            itemHeight: null,
            items: [
              const DropdownMenuItem(
                  value: Voix.automatique, child: Text('Automatique')),
              for (final v in voix.voixAppareil(langue))
                DropdownMenuItem(
                    value: v.nom, child: Text('${v.nom} (appareil)')),
              if (langue.enregistree)
                const DropdownMenuItem(
                    value: Voix.enregistree, child: Text('Voix enregistrée')),
            ],
            onChanged: (choix) {
              voix.choisir(langue, choix!);
              _ecouter();
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Bouton('Écouter',
                  key: ValueKey('ecouter-${langue.name}'),
                  icone: Icons.volume_up,
                  fondBouton: encre,
                  couleur: Colors.white,
                  action: _ecouter),
              Text(
                  utilisee == null
                      ? 'En ce moment : voix enregistrée'
                      : 'En ce moment : ${utilisee.nom}',
                  style: const TextStyle(color: encreDouce, fontSize: 15)),
            ],
          ),
        ] else
          const Text("Cet appareil n'a pas de voix pour cette langue : "
              'les mots ne sont pas lus.'),
      ]),
    );
  }

  void _ecouter() => voix.dire([], langue: langue, mots: [langue.exemple]);
}

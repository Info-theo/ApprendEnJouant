# J'apprends à lire et à compter

Application Flutter pour enfants. La page d'accueil mène à la lecture, au calcul, aux couleurs, à l'anglais ou à l'espagnol. Le menu de chaque matière permet de la remettre à zéro, sans toucher aux autres.

## Lire (200 mots illustrés)

Toutes les lettres sont affichées en majuscules (dans `lib/donnees.dart`, les mots restent en minuscules).

- **Niveau 1 : Je débute** : trouver la première lettre du mot, parmi 3. Seuls les mots dont la première lettre s'entend bien sont proposés.
- **Niveau 2 : Je maîtrise** : 167 mots, une lettre à trouver parmi 4, jamais la première.

  Aux niveaux 1 et 2, on choisit d'abord la lettre, puis un mot qui la contient : toutes les lettres reviennent aussi souvent. Les lettres à trouver au niveau 2 sont en majuscules dans `lib/donnees.dart`.
- **Niveau 3 : Je sais presque lire** : les 200 mots, avec aussi ch, on, ou, an, ill... Les sons ou, on, an/en et ai reviennent le plus souvent et sont proposés ensemble.
- **Niveau 4 : Je sais lire** : les 200 mots à écrire en entier.

## Compter

- **Jusqu'à 10** et **Jusqu'à 20** : compter des dessins (on peut les toucher pour les numéroter).
- **J'apprends les dizaines** : 10, 20, 30... 100, avec des boîtes de 10 dessins.
- **Jusqu'à 100** : des nombres comme 53 ou 22. En plus des boîtes de 10, les autres dessins sont sans boîte ou dans une boîte incomplète. On touche une boîte pour avancer de 10, un dessin seul pour avancer de 1.
- **J'écoute les nombres** : on entend « douze », on trouve 12 parmi 4. Une sélection de 30 nombres : tous ceux de 10 à 20, puis deux ou trois par dizaine jusqu'à 100.
- **J'additionne** : 45 additions en dessins, avec un résultat jusqu'à 10.
- **Je soustrais** : 45 soustractions, les dessins enlevés sont barrés.

Les questions sont dans `lib/calculs.dart`.

## Couleurs

- **Niveau 1 : Les couleurs** : 11 couleurs courantes. On entend le nom, on touche la bonne tache parmi 4.
- **Niveau 2 : Plus de couleurs** : 23 couleurs comme magenta, cyan ou turquoise. Les couleurs du niveau 1 font aussi partie des réponses proposées.
- **Niveau 3 : Je mélange** : 18 mélanges de peinture, comme jaune + rouge = orange.

Les couleurs et les mélanges sont dans `lib/couleurs.dart`. Deux couleurs trop proches ne sont jamais proposées ensemble.

## Anglais et espagnol

Les 200 mots de la lecture et 40 verbes (`lib/verbes.dart`), des plus courts aux plus longs.

- **Niveau 1 : J'écoute** (anglais) ou **Je découvre** (espagnol) : trouver le bon dessin parmi 4.
- **Niveau 2 : Je lis** : voir le dessin et trouver le bon mot parmi 4.
- **Niveau 3 : J'écris** : écrire le mot en entier.

Dans *Mes mots*, le haut-parleur fait entendre le mot.
Les traductions sont dans `lib/anglais.dart` et `lib/espagnol.dart`.

## Voix

L'application lit avec la voix de l'appareil. S'il n'en a pas, ou si elle ne répond pas, elle joue les enregistrements de `assets/voix`. **Régler les voix**, sur l'accueil, permet de choisir une autre voix de l'appareil ou la voix enregistrée, langue par langue.

Le français et l'anglais sont enregistrés, sauf les additions et les soustractions, lues seulement par la voix de l'appareil. L'espagnol ne l'est pas encore : sans voix espagnole sur l'appareil, il reste muet. Pour l'enregistrer :

1. ajouter la voix « Espagnol (Espagne) » dans Windows ;
2. `dart run outils/textes.dart espagnol` ;
3. `powershell -ExecutionPolicy Bypass -File outils/enregistrer_voix.ps1 espagnol` ;
4. mettre `enregistree: true` pour l'espagnol dans `lib/textes.dart`, et ajouter `assets/voix/espagnol/` dans `pubspec.yaml`.

Relancer les étapes 2 et 3 après avoir changé un mot ou une phrase. Le français est lu par la voix Julie : ajouter `-Voix Julie`. Les enregistrements viennent des voix de Windows : vérifier leur licence avant de diffuser l'application plus largement.

## Règles du jeu

En lecture, les lettres muettes sont en gris et les sons composés (ch, ou, on, gn...) en couleur. Les lettres à trouver ne se colorent qu'après la réponse. Le découpage des mots est dans `lib/donnees.dart`.

Dans *Mes mots* (ou *Mes nombres*), on touche un dessin pour le deviner.

Avant de jouer, l'enfant choisit 10, 30, 50 ou 100 réussites. Il peut ensuite continuer jusqu'à ce que tout soit acquis.

Chaque mot proposé est lu à voix haute. Deux secondes après une bonne réponse, on passe seul à la suite (`delaiSuivant` dans `lib/partie.dart`).

Un mot ou un calcul trouvé sans faute passe dans *Réussi*. Il est proposé encore deux fois, puis passe dans *Acquis* et n'est plus proposé.

## Lancer

    flutter run -d chrome     (navigateur)
    flutter run -d windows    (nécessite le mode développeur de Windows et nuget.exe)
    flutter test

Après l'ajout d'un module, si la version web dit « MissingPluginException », supprimer `.dart_tool/flutter_build`.

## Changer les mots

Tout est dans `lib/donnees.dart`. Un mot s'écrit `Mot('[b]ateau', '⛵')`, avec le son à trouver entre crochets.
`autres:` donne d'autres sons à trouver dans le même mot, au niveau 3.
Les dessins sont les emojis de l'appareil : aucun fichier image n'est embarqué.

## Site en ligne

À chaque envoi sur la branche `main`, `.github/workflows/site.yml` lance les tests puis publie la version web sur GitHub Pages.

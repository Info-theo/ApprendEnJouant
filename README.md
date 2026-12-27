# J'apprends à lire et à compter

Application Flutter pour enfants. La page d'accueil mène à la lecture, au calcul, à l'anglais ou à l'espagnol. Le menu de chaque matière permet de la remettre à zéro, sans toucher aux autres.

## Lire (200 mots illustrés)

Toutes les lettres sont affichées en majuscules (dans `lib/donnees.dart`, les mots restent en minuscules).

- **Niveau 1 : Je débute** : trouver la première lettre du mot, parmi 3. Seuls les mots dont la première lettre s'entend bien sont proposés.
- **Niveau 2 : Je maîtrise** : 100 mots, une lettre à trouver parmi 4.
- **Niveau 3 : Je sais presque lire** : les 200 mots, avec aussi ch, on, ou, an, ill... Les sons ou, on, an/en et ai reviennent le plus souvent et sont proposés ensemble.
- **Niveau 4 : Je sais lire** : les 200 mots à écrire en entier.

## Compter

- **Jusqu'à 10** et **Jusqu'à 20** : compter des dessins (on peut les toucher pour les numéroter).
- **J'apprends les dizaines** : 10, 20, 30... 100, avec des boîtes de 10 dessins.
- **Jusqu'à 100** : des nombres comme 53 ou 22. En plus des boîtes de 10, les autres dessins sont sans boîte ou dans une boîte incomplète. On touche une boîte pour avancer de 10, un dessin seul pour avancer de 1.
- **J'additionne** : 45 additions en dessins, avec un résultat jusqu'à 10.
- **Je soustrais** : 45 soustractions, les dessins enlevés sont barrés.

Les questions sont dans `lib/calculs.dart`.

## Anglais et espagnol

Les 200 mots de la lecture et 40 verbes (`lib/verbes.dart`), des plus courts aux plus longs.

- **Niveau 1 : J'écoute** (anglais) ou **Je découvre** (espagnol) : trouver le bon dessin parmi 4.
- **Niveau 2 : Je lis** : voir le dessin et trouver le bon mot parmi 4.
- **Niveau 3 : J'écris** : écrire le mot en entier.

L'anglais est prononcé, l'espagnol ne l'est pas. Dans *Mes mots*, on touche un dessin pour entendre le mot anglais.
Les traductions sont dans `lib/anglais.dart` et `lib/espagnol.dart`. Les mots anglais sont lus par des enregistrements (`assets/anglais`), fabriqués par `outils/fabriquer_anglais.ps1` avec la voix anglaise (américaine) de Windows : même remarque sur la licence que pour les sons.

## Règles du jeu

Avant de jouer, l'enfant choisit 10, 30, 50 ou 100 réussites. Il peut ensuite continuer jusqu'à ce que tout soit acquis.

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

## Changer les sons

Les sons seuls sont dans `assets/sons` (un fichier .wav par son). On peut en remplacer un par un enregistrement de sa propre voix, avec le même nom.
Les consonnes se prononcent avec un petit « e » : je, se, le, me, ne, gue...
Ils sont fabriqués par `outils/fabriquer_sons.py` avec la voix française de Windows : vérifier la licence de cette voix avant de publier l'application.

## Site en ligne

À chaque envoi sur la branche `main`, `.github/workflows/site.yml` lance les tests puis publie la version web sur GitHub Pages.

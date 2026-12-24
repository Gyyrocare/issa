# Leerpret pour iPhone

Application autonome pour la maternelle et la 2e à la 4e primaire. Interface SwiftUI, synthèse vocale AVFoundation en nl-BE et exercices JavaScriptCore embarqués. Aucun service en ligne, compte, dépendance de compilation externe ou photo scolaire. Les progrès sont séparés par parcours. La 2e primaire conserve la sauvegarde initiale.

## Ouvrir sur Mac

Ouvrir Leerpret.xcodeproj avec Xcode 16 ou plus récent. Sélectionner la cible Leerpret et un simulateur iPhone sous iOS 17 ou plus récent. Lancer avec ⌘R. Pour un iPhone physique, choisir une équipe de signature dans Signing & Capabilities et personnaliser l’identifiant be.leerpret.oefenen si nécessaire. L’archive fournie contient les sources.

Pour compiler sans signature depuis la racine du dépôt sur Mac avec le SDK du simulateur installé, exécuter

```sh
xcodebuild -project Leerpret.xcodeproj -target Leerpret -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build
```

## Utilisation

- **Start mijn dag** lance une séance de dix minutes au premier plan. Terminer l’exercice en cours puis toucher **Klaar** pour valider la séance. Sortir par la maison conserve les réponses mais ne valide pas une séance écourtée.
- **Vrij spelen** ouvre une série libre de dix exercices. **Nog eens oefenen** apparaît quand des rappels sont dus. Les exercices ratés reviennent à J+1, 3, 7 et 14. Après une nouvelle erreur, le calendrier repart de ce jour. Les retards laissent au moins une journée entre deux rappels.
- Dans l’horloge, faire glisser la petite aiguille depuis le centre ou la grande depuis le bord. Les boutons règlent chaque aiguille séparément. Pour les cartes de mots et de nombres, toucher les éléments dans l’ordre.
- La dictée nécessite une voix néerlandaise de Belgique installée sur l’iPhone. Sans cette voix, le mot est visible et la réponse est comptée comme aidée. Le minuteur de lecture est facultatif. Il mesure le temps déclaré et la question vérifie la compréhension. Le parent évalue la prononciation.
- Le cadenas ouvre le bilan parental en français. Le code fixe est un simple contrôle d’accès familial. Les références comme H7 identifient les supports pédagogiques privés. « complément » indique une extension. Les exemples sont originaux.

## Modifier le contenu

Les fichiers App/words.json et App/sentences.json indexent le contenu par règle, niveau et origine pédagogique. Dans App/course.json, ajouter à themes un objet de la forme suivante puis recompiler. Le menu de découverte apparaît à partir de deux thèmes.

```json
{
  "title": "In de tuin",
  "source": "extra",
  "cards": [
    ["🐌", "Welk dier zie je?", "slak", "spin", "worm", "Het draagt een huisje."]
  ]
}
```

Chaque carte contient dans l’ordre une image Unicode, une question, la bonne réponse, deux distracteurs et un indice. Les choix sont mélangés. Conserver l’ordre des vingt jeux car les statistiques utilisent leur position. Les nouvelles mécaniques nécessitent une adaptation du moteur.

## Vérifier

Avec Node 20 ou plus récent, lancer `node Tests/test.cjs` depuis la racine du dépôt. Pour les contrôles statiques facultatifs installer tree-sitter, tree-sitter-swift, openstep-parser et Pillow, puis lancer `python Tests/check_project.py`.

Sur iPhone, vérifier le son nl-BE en mode avion, la saisie avec le clavier néerlandais, le glissement des aiguilles, le défilement sur petit écran, la suspension du minuteur en arrière-plan et le retour des progrès après fermeture. Vérifier également une séance de dix minutes complète et le bilan parental. Ces essais matériels restent à réaliser.

## Compréhension orale

Luister goed utilise 102 enregistrements synthétisés localement avec [Piper, Nathalie medium nl_BE](https://huggingface.co/rhasspy/piper-voices/blob/main/nl/nl_BE/nathalie/medium/MODEL_CARD). La fiche indique CC0 pour le corpus source. Seuls les extraits AAC générés sont inclus. Le modèle et le moteur Piper ne sont pas distribués avec le jeu.

Les exercices par niveau vont du repérage de détails à la compréhension de petites histoires. Le bouton tortue rejoue le son à 80 %. La question écrite est disponible comme indice et la transcription complète après réussite. La dictée et les jeux de langue initiaux gardent la synthèse vocale iOS.

## Parcours famille

Le lapin propose six questions par séance. Les 80 cartes portent sur 20 mots illustrés, leur initiale, leurs rimes et leur forme écrite. Le modèle écrit disparaît après le premier niveau et revient avec l’aide. Les consignes et les retours parlés sont inclus. Le hibou propose en 2e les 30 écoutes initiales et 24 nouvelles questions. La 3e et la 4e ajoutent chacune 24 questions sur huit récits et des calculs générés, dont des problèmes en deux étapes et des fractions en 4e. Ces extensions ne couvrent pas tout le programme scolaire.

Le sélecteur parental active le parcours et son historique. L’application garde localement les 3 000 dernières questions tentées par parcours, avec les réponses saisies. Le taux de réussite sans aide exclut les corrections et les indices. Les réécoutes sont comptées séparément. Le temps cumulé est mesuré au premier plan jusqu’au dernier essai de chaque question. Une séance débute à chaque lancement de série. Les erreurs anciennes ne sont pas reconstituées. Le retour en arrière-plan verrouille le bilan.

Pour produire une démonstration autonome des activités audio, lancer `node Tests/demo.cjs Leerpret-Famille.html`. La démo utilise le même moteur et les mêmes enregistrements. Ses séries de six questions et ses résultats restent dans le navigateur, sans synchronisation avec l’iPhone.

## Atelier pour iPad et iPhone

Dans le profil lapin, les trois grandes touches ouvrent le coloriage, le dessin libre et les puzzles. Le pot de peinture remplit une zone. Le crayon, la gomme et les tampons agissent sur le dessin par-dessus les zones. La corbeille demande une deuxième touche et la flèche annule tant que la feuille reste ouverte. Les six coloriages et les trois feuilles libres sont enregistrés localement.

Pour le puzzle, choisir 4, 6, 9, 12, 25, 49 ou 100 pièces puis une illustration. Toucher deux pièces pour les échanger ou faire glisser la première sur la seconde. Les pièces bien placées restent fixes. La loupe (+) permet de zoomer et de faire défiler le plateau. Dans ce mode, toucher les deux pièces séparément. L’œil affiche le modèle, l’ampoule suggère deux pièces à échanger et le bouton 123 affiche les numéros. Chaque couple illustration et taille a sa propre sauvegarde. Les progrès de l’atelier ne modifient pas les résultats scolaires.

Le fichier App/Atelier/index.html et les 22 pistes Nathalie sont embarqués dans le dossier Atelier. Pas de service distant. Les données restent sur chaque appareil. Vérifier les gestes, l’audio et la rotation sur tablette. Pour reproduire les contrôles du navigateur avec Edge et Playwright Python, exécuter `python Tests/studio.py`. Pour contrôler le paquet compilé, lancer `python Tests/check_ipa.py chemin.ipa` depuis la révision utilisée pour la compilation.

## Version 1.3 · Leesclub et galerie

Dans le profil hibou, toucher **Leesclub** puis **Lezen** pour la lecture libre ou **Hardop** pour lire à voix haute. Le titre reste visible, le texte apparaît au départ et disparaît quand les quatre questions commencent. Le chronomètre mesure le texte entier, avec pause manuelle et automatique quand l’application devient inactive. Aa agrandit le texte. La règle met en évidence la phrase touchée. Un retour au texte pendant le questionnaire est indiqué dans le bilan. Après les questions, écouter le modèle belge et raconter l’histoire avec ses propres mots.

Les 18 textes originaux et leurs 72 questions sont dans App/Atelier/books.json. Un niveau de départ est proposé suivant l’année scolaire. Deux histoires différentes du même niveau avec au moins trois bonnes réponses sur quatre sans aide conduisent à proposer le niveau suivant. Moins de deux bonnes réponses conduisent à proposer le niveau précédent. Le niveau reste libre. Le score de compréhension sert à suggérer une difficulté et ne constitue pas un diagnostic.

Dans le menu parents, le club a son propre historique (400 lectures par année). Le temps est mesuré sans enregistrement du microphone. La vitesse brute divise le nombre de mots par la durée en minutes. Si un adulte a écouté et renseigné les mots manqués, la vitesse corrigée soustrait ces mots avant la division. Le pourcentage indique la proportion de mots corrects. La comparaison porte sur la précédente lecture chronométrée du même texte avec le même type de mesure. Une série interrompue après lecture conserve les réponses déjà données.

Dans le profil lapin, les dix thèmes regroupent 100 scènes à colorier ou assembler. Choisir la double flèche pour échanger les pièces ou la flèche circulaire pour les tourner. Le triangle doit pointer vers le haut. Les quatorze tailles vont de 4 à 225 pièces. Les sauvegardes des deux modes sont distinctes et les identifiants des six premières illustrations et des trois feuilles libres sont conservés.

Les 94 scènes ajoutées incorporent des motifs [Twemoji 14.0.2](https://github.com/twitter/twemoji/tree/v14.0.2/assets/svg), © Twitter, Inc. et contributeurs, sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Les formes sont redimensionnées, intégrées à des décors, munies de contours et transformées en zones de coloriage. La licence concerne ces motifs. Les nouvelles pistes de lecture et les consignes utilisent la même voix Piper Nathalie que la version précédente.

Pour préparer les démos, exécuter `python Tests/demos.py DOSSIER` avec imageio-ffmpeg. Les démos utilisent les données locales. La démo de lecture montre les exercices, le suivi parental est réservé à l’application. Utiliser Edge pour les démos autonomes.

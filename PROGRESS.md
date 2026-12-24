# Leerpret 1.1 · Parcours famille

Branche locale `feature/parcours-famille`. Les profils sont représentés par un lapin et un hibou. Aucun prénom ni aucune photo de famille dans le projet. En 2e, réutilisation de la clé de sauvegarde existante. Les autres parcours ont chacun leur progression, leurs rappels et leur historique local. Le code parental est fixe comme demandé. La limite de 3 000 questions par parcours borne la taille du journal.

La voix choisie par le parent est Nathalie avec Piper en néerlandais de Belgique. Les 207 enregistrements AAC comprennent 102 questions de compréhension, 80 cartes de prélecture et 25 consignes ou retours. La prélecture se fait en six interactions, avec un modèle pour les premières lettres. Les années suivantes sont des extensions, sans prétention de couverture complète du programme.

Tests locaux du moteur, du projet Xcode, de la syntaxe Swift et du décodage des pistes. Démo audio testée dans Edge à 375 pixels, avec erreurs et corrections, refus du mauvais code, accès au bilan et persistance après rechargement. Pas de compilation Xcode, d’écoute humaine exhaustive ni de test matériel iPhone pour cette version. Aucune publication en ligne.

## Compilation iPhone 1.1

Branche feature/parcours-famille publiée sur accord du parent, commit 4fdfa20. La branche main reste inchangée. Après trois fermetures de Brave avant le lancement Codemagic, deux demandes GitHub Actions sont parties sur Mac ARM et Intel (51555401636 et 51555510953). En attente de machine. Garder l’IPA 1.0 séparé de la version famille. Le paquet produit doit être signé pour l’iPhone avant installation.
Les deux tâches ont expiré après 15 minutes sans attribution de Mac, selon les annotations GitHub. Xcode n’a pas démarré. Reprise via Codemagic dès que Brave pourra rester ouvert sur le projet issa.
Codemagic 6b2cf27a2ec2fb6a1d443591 terminé sur Mac M2 en 1 min 8 s, source 4fdfa20. IPA 1.1 build 2 vérifié (ZIP, ARM64, 207 AAC, moteur et JSON identiques aux objets Git publiés). Copies identiques dans Téléchargements et build sous Leerpret-Famille-1.1.ipa. iOS 17 minimum, signature pour l’appareil nécessaire, installation non testée.

## Version universelle 1.2

Branche feature/ipad-atelier, base Famille conservée. Portrait iPhone et quatre orientations iPad. Atelier local dans une vue WebKit limitée aux ressources embarquées, sauvegarde native sur l’appareil, six scènes vectorielles et trois feuilles. Ajout demandé de la grille 10 × 10, avec zoom, indices et numéros facultatifs. Séparation des résultats ludiques et scolaires. 22 nouvelles pistes Piper Nathalie vérifiées au décodage. Tests du moteur, de la structure Xcode, de la syntaxe Swift et des gestes simulés dans Edge réussis sur cinq dimensions. Les sept puzzles testés ont été résolus et la sauvegarde relue. Démo navigateur autonome testée séparément. Pas de test physique.
Codemagic 6b2cfa952ec2fb6a1d4439ab sur 4ccf009 terminé en 1 min 39 s. IPA universel 1.2 build 3, 15 642 776 octets, iOS et iPadOS 17 minimum. Familles 1 et 2, quatre orientations iPad, ARM64 et 234 ressources contrôlées avec les octets Git sans conversion Windows. Les deux copies sont identiques. La signature personnelle reste nécessaire.

## Version 1.3 • feature/leesclub

100 images utilisables en coloriage et puzzle. Les 94 ajouts intègrent des formes Twemoji 14.0.2 CC BY 4.0 avec mention dans la galerie et le guide. 14 formats, mode échange ou rotation, sauvegardes séparées. Vérification de la compatibilité des anciens identifiants. Atelier testé sous Edge et WebKit Windows, y compris le passage du puzzle 225 pièces à la rotation.

18 lectures en trois niveaux, 72 questions, indice de relecture, phrase justificative, vocabulaire, restitution orale et modèle vocal. Chronomètre sur le texte seul. Aucun diagnostic ou reconnaissance vocale. Une évaluation manuelle facultative permet de calculer la précision. Historique par année dans la partie protégée. 29 ajouts audio, les 51 fichiers audio de l’atelier ont été décodés.

Les contrôles locaux couvrent le moteur, le contenu des livres, la syntaxe Swift et les références du projet. Les 18 questionnaires de démonstration ont été testés dans les deux moteurs. Le son intégré des démos HTML fonctionne dans Edge. Le moteur WebKit Windows n’a pas lu les pistes en URL de données et ne dispose pas d’AudioContext. Les fichiers séparés de l’atelier ont fonctionné. Ni compilation 1.3 ni essai sur iPhone/iPad pour le moment. Branche en attente d’autorisation de publication.

# À tester

> Recette à faire par l'utilisateur : ce que l'agent n'a pas pu vérifier lui-même (appareil, rendu,
> compte réel, service externe). Suivi par git : rien de sensible. Une entrée `##` par recette,
> ajoutée en fin de fichier sans toucher aux autres. Identifiant `T-NN` jamais réutilisé.
> **Quand** : `▶ maintenant` · `📅 AAAA-MM-JJ` · `⏳ après : <condition>` (livraison, mise en
> production…) · `💤 sans échéance`. Le démarrage de session affiche les `▶`, les `📅` échus et
> les `⏳`. Validée : entrée retirée ; échouée : l'utilisateur note le résultat dessous.

## T-01 · 2026-12-09 · Plugin Manager se met à jour lui-même (1.8.0 → 1.9.0)

- **Quand** : ▶ maintenant
- **Version** : Plugin Manager 1.9.0 (monorepo `978a587`)
- **Étapes** : 1. Sur la Kobo, ouvrir Plugin Manager et lancer « Mettre à jour ». 2. Redémarrer
  KOReader. 3. Rouvrir Plugin Manager, parcourir la liste, ouvrir Discover et Patches.
- **Attendu** : la mise à jour passe sans message de certificat (sinon vérifier la date et l'heure
  de la liseuse) ; après redémarrage, toutes les entrées s'ouvrent.
- **Déjà vérifié par l'agent** : 172 specs ; installation réelle depuis GitHub dans l'émulateur
  (manifeste, zip, Discover) et mise à jour de la version découpée vers 1.8.0, sur les deux
  versions de LuaSec.

## T-02 · 2026-12-09 · Chronomètres arrêtés pendant la veille

- **Quand** : ▶ maintenant
- **Version** : game-common 1.24.0
- **Étapes** : 1. Ouvrir un puzzle chronométré (ex. Nurikabe), noter le temps. 2. Mettre la
  liseuse en veille quelques minutes. 3. La réveiller. 4. Idem pendant une manche de Taboo ou Quiz.
- **Attendu** : le temps reprend où il était ; la manche de groupe n'est pas terminée au réveil.
- **Déjà vérifié par l'agent** : specs Timer / ScreenBase onSuspend-onResume ; l'ordre réel des
  événements Suspend/Resume de la Kobo n'a pas été observé.

## T-03 · 2026-12-09 · Chronomètres sans flash ni fantôme

- **Quand** : ▶ maintenant
- **Version** : game-common 1.24.0, Échecs 1.5.0, Taboo, Quiz, Pictionary…
- **Étapes** : 1. Lancer une manche de Taboo ou Quiz et regarder le chronomètre une minute.
  2. Lancer une partie d'Échecs avec pendule.
- **Attendu** : seul le chronomètre change, sans flash plein écran ni traces de l'ancien texte.
- **Déjà vérifié par l'agent** : rendus headless, repeint partiel identique au repeint complet ;
  le comportement réel de l'encre n'a pas pu être vu.

## T-04 · 2026-12-09 · Défi du jour coché à la résolution

- **Quand** : ▶ maintenant
- **Version** : Dashboard 1.10.0, game-common 1.24.0
- **Étapes** : 1. Ouvrir le Dashboard et lancer le Défi du jour. 2. Revenir sans le finir.
  3. Le relancer et le résoudre. 4. Revenir au Dashboard.
- **Attendu** : « En cours » après l'étape 2, « ✓ Résolu aujourd'hui » et la série après l'étape 4 ;
  le menu Records du jeu compte la partie.
- **Déjà vérifié par l'agent** : specs, rendus de la tuile et de l'écran Records (FR, EN).

## T-05 · 2026-12-09 · Réglage « Affichage »

- **Quand** : ▶ maintenant
- **Version** : game-common 1.24.0, sudoku-common 1.15.0
- **Étapes** : 1. Dans un jeu (ex. Sudoku), menu → Affichage → grand texte, traits épais.
  2. Ouvrir un autre jeu. 3. En paysage, choisir « commandes à gauche ».
- **Attendu** : le jeu se redessine aussitôt ; le réglage s'applique aux autres jeux ; les taps en
  paysage tombent juste avec les commandes à gauche.
- **Déjà vérifié par l'agent** : rendus par défaut identiques à l'octet (22/22), rendus agrandis.

## T-06 · 2026-12-09 · Loupe sur les grandes grilles

- **Quand** : ▶ maintenant
- **Version** : game-common 1.24.0 ; Go, Slitherlink, Démineur…
- **Étapes** : 1. Go 19×19 (ou Démineur Expert) : menu → « Agrandir le plateau ». 2. Faire glisser
  le plateau pour changer de zone. 3. Jouer des coups (et un drapeau au Démineur, une arête en
  Slitherlink).
- **Attendu** : cases d'environ 8 mm ; le glissement déplace la vue sans jouer ; chaque tap agit
  sur la case visée.
- **Déjà vérifié par l'agent** : 9 233 taps simulés, aucun à côté ; le geste au doigt réel
  (glisser contre taper) n'a pas pu être essayé.

## T-07 · 2026-12-09 · Synchro OPDS depuis l'appui long

- **Quand** : ⏳ après : mise à jour de KOReader vers une version postérieure à v2026.07.2
- **Version** : OPDS dir 1.3.0
- **Étapes** : 1. Appui long sur un catalogue → « Sync ». 2. Ouvrir deux fois le même catalogue.
- **Attendu** : pas de plantage ; la deuxième ouverture est plus rapide (cache) ; le bouton de clé
  de chiffrement est dans le menu.
- **Déjà vérifié par l'agent** : plantage reproduit puis corrigé sur le vrai code OPDS de
  l'émulateur, ancienne et nouvelle version.

## T-08 · 2026-12-09 · Synchro BookDrop

- **Quand** : ▶ maintenant
- **Version** : BookDrop 1.0.4
- **Étapes** : 1. « Tester la connexion » sur votre serveur. 2. « Vérifier maintenant » avec un
  livre déposé. 3. Si votre serveur a un certificat auto-signé ou une adresse IP : accepter
  « Faire confiance à ce serveur… » après comparaison de l'empreinte.
- **Attendu** : connexion OK et livre téléchargé ; avec un serveur auto-signé, refus puis
  acceptation après confiance.
- **Déjà vérifié par l'agent** : badssl.com (auto-signé, mauvais nom, expiré) refusé puis
  accepté une fois épinglé, sur les deux versions de LuaSec ; aucun vrai serveur WebDAV essayé.

## T-09 · 2026-12-09 · Zoom en paysage et sur les Sudoku 16×16

- **Quand** : ▶ maintenant
- **Version** : game-common 1.25.0, sudoku-common 1.16.0 (monorepo `8ed2938`)
- **Étapes** : 1. Tracks, Bridges ou Battleship en paysage : menu → « Agrandir le plateau ».
  2. Un Sudoku 16×16 (portrait) : même entrée, puis Astuce. 3. Tents ou Magnets zoomé : faire
  glisser jusqu'aux bords.
- **Attendu** : cases d'environ 9 mm ; les indices de Tents (droite, bas) et Magnets (4 côtés)
  restent visibles ; l'Astuce amène sa case dans la vue ; chaque tap agit sur la case visée.
- **Déjà vérifié par l'agent** : specs, taps simulés sur le coin opposé, rendus FR regardés
  (Tracks paysage, Tents, Magnets, Sudoku 16×16), rendus par défaut identiques à l'octet.

## T-10 · 2026-12-09 · Traits épais sur les plateaux dessinés à la main

- **Quand** : ▶ maintenant
- **Version** : 128 plugins du 2026-12-09 (monorepo `8ed2938`)
- **Étapes** : 1. Menu → Affichage → traits épais. 2. Ouvrir Échecs, Go, Othello, 2048,
  Slitherlink, Puissance 4.
- **Attendu** : lignes et contours plus épais et lisibles, sans chevauchement des pièces ni des
  chiffres ; en traits normaux, aucun changement.
- **Déjà vérifié par l'agent** : 54 rendus par défaut identiques à l'octet, rendus en traits
  épais regardés pour 6 jeux. Aux Échecs, les lignes intérieures restent peu visibles.

## T-11 · 2026-12-09 · Nouvelle IA de Y et Havannah

- **Quand** : ▶ maintenant
- **Version** : Y 1.1.1, Havannah 1.1.1
- **Étapes** : 1. Jouer une partie en Difficile sur le plus grand plateau de chaque jeu.
  2. Quitter le jeu, en relancer un autre.
- **Attendu** : chaque coup de l'ordinateur en moins de 3 s ; jeu sensiblement plus fort
  qu'avant ; pas de lenteur après la sortie du jeu (arbre libéré).
- **Déjà vérifié par l'agent** : matchs contre l'ancien moteur (Difficile 0,81 Y / 0,70
  Havannah), pire coup estimé ×25 : 1,56 s (Y 13 rangs) et 2,53 s (Havannah côté 8).

## T-12 · 2026-12-09 · Five Dice (ex-Yahtzee) et paquets de Who Am I

- **Quand** : ▶ maintenant
- **Version** : yahtzee 1.0.15 (Five Dice), whoami 1.1.13
- **Étapes** : 1. Ouvrir Cinq dés : nom dans le menu Jeux et le Dashboard, une partie en cours
  reprise. 2. Who Am I : liste des paquets.
- **Attendu** : « Cinq dés » partout, partie et scores conservés ; paquets « Personnages de
  livres », « Héros et méchants de fiction », « Fables et contes pour enfants », « Grandes
  histoires ».
- **Déjà vérifié par l'agent** : specs, capture du README refaite en anglais.

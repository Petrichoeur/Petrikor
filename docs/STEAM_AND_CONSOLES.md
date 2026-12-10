# PETRIKOR - Portage Steam et consoles

## 1. La règle du projet : open source d'abord

| Brique | Choix | Licence |
|---|---|---|
| Moteur | Godot 4.7.2 | MIT |
| Langage | GDScript | MIT (runtime Godot) |
| Données | JSON | ouvert |
| Code du jeu | Ce dépôt | MIT |
| Contenu (textes, specs d'art) | Ce dépôt | CC BY-SA 4.0 |
| Intégration Steam | Steamworks SDK | Propriétaire, mais optionnelle |
| SDK console | Switch/PlayStation/Xbox | Propriétaire, sous NDA |

Le jeu tourne sans aucune dépendance propriétaire. Steamworks et les SDK consoles ne sont nécessaires que pour les services de plateforme (succès, cloud, manettes, certification).

## 2. Steam (première cible)

### Export
1. Ouvrir le projet dans Godot 4.7.2.
2. `Project > Export` : ajouter les préréglages **Windows Desktop**, **Linux**, **macOS**.
3. Activer la scène principale `res://scenes/Main.tscn`.
4. Exporter en un dossier `export/` (ignoré par Git).

### Steamworks
- Créer l'app sur Steamworks (app ID, depots).
- Utiliser **GodotSteam** (MIT, addon GDExtension) : `https://godotsteam.com/`.
- Fonctions visées : succès, cloud saves, overlay, manettes, statistiques de fin.
- Sans Steamworks, le jeu reste 100 % jouable : l'intégration est un service, pas un prérequis.
- `steam_appid.txt` pour le développement local ; ne jamais le livrer avec un mauvais ID.

### Build et upload
```bash
godot --headless --path . --export-release "Linux" export/linux/petrikor.x86_64
godot --headless --path . --export-release "Windows Desktop" export/windows/petrikor.exe
steamcmd +login <compte> +run_app_build ../steam/app_build.vdf +quit
```

### Steam Deck et manettes
- Build Linux natif : idéal sur Steam Deck.
- L'UI actuelle est pensée souris/clavier. Avant la sortie : navigation manette complète, zones de focus, texte à taille suffisante en 1280×800.
- Cibles de performance : 60 FPS en 2D, chargement < 3 s, moins de 300 Mo de RAM.

## 3. Consoles

Les plateformes consoles exigent :
- un compte développeur agréé et le SDK officiel de la plateforme ;
- une certification (TRC/TCR/XR) ;
- des exporteurs Godot fournis sous licence, pas dans le dépôt public.

Godot propose des exporteurs consoles via des partenaires licenciés (W4 Games, forks agréés). **Ce sont les seules briques non open source du projet.** Le code du jeu reste portable : aucune API propriétaire n'est utilisée hors d'une couche `platform/` isolée.

Ordre conseillé : **Steam Deck / PC d'abord**, puis **Switch** (la plus accessible des consoles), puis PlayStation/Xbox si le jeu trouve son public.

## 4. Web (option)

Godot exporte en HTML5. Utile pour un proto jouable sur itch.io ou pour les tests. Limites : taille du wasm, pas de Steamworks, sauvegarde locale différente. Garder `SaveManager` abstrait pour changer de stockage.

## 5. Pipeline de release

```
main
 ├── builds de dev      (headless tests + smoke UI)
 ├── builds de test     (Steam beta branch)
 └── builds de release  (tag vX.Y.Z, export signé, notes, depot)
```

- Tests obligatoires avant export : `godot --headless --path . -s tests/run_tests.gd` et `res://tests/UiSmoke.tscn`.
- Versionner les tags, pas les binaires.
- Les assets d'art sont licenciés sous CC BY-SA 4.0 par défaut et suivis dans `docs/ILLUSTRATIONS.md`.

## 6. Check-list avant Steam

- [ ] Priorité de résolution et redimensionnement testés en 1280×720, 1280×800, 1920×1080.
- [ ] Navigation souris ET manette.
- [ ] Sauvegarde/chargement de run, suppression propre.
- [ ] Réglage du volume, plein écran, langue (FR/EN).
- [ ] Menu pause et confirmation d'abandon.
- [ ] 3 fins atteignables et testées.
- [ ] Pas de crash en 10 000 actions fuzzées.
- [ ] Crédits (art, code, musique) et licence visibles.
- [ ] Capsule Steam, screenshots, trailer, page store.

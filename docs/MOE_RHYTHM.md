# MIXTURE OF EXPERTS — mini-jeu rythmique

Événement de l'Acte II : quatre voies, un morceau de 2 min 30
(`assets/music/mixofexpert.mp3`, 106 BPM), des experts à détruire et un
Noyau Routeur Top-2. Le jeu est un rail shooter rythmique : on se place
devant la note, le tir part tout seul. Depuis la passe « Guitar Hero », les
touches de voie peuvent aussi gratter la note pour un bonus.

## Lancer

```bash
make test_moe
# ou
godot --path . res://scenes/TestMoe.tscn
```

## Contrôles

| Action | Clavier | Manette |
|---|---|---|
| Se placer / gratter la voie | `Q S D F` (AZERTY) / `A S D F` (QWERTY), `1-4`, `← →`, clic | Croix / stick, LB / RB |
| Gratter la voie courante | `Espace` | `A` |
| Pause | `Échap` | `Start` / `Back` |
| Debug synchro | `F3` | — |

Le **tir automatique** reste actif : si aucune touche n'est pressée, la note
est tirée au passage de la ligne de frappe. Presser la touche de la bonne
voie dans la fenêtre de timing déclenche un **tir gratté** : son plus franc,
tir doré, +25 % de score et +1 dégât. C'est ce geste qui donne l'effet
Guitar Hero, sans rendre le mini-jeu punitif.

## Son

- La musique est la seule piste obligatoire.
- Les **sons de hit** sont optionnels : `PAUSE > SONS DE HIT`. Ils sont
  synthétisés dans la tonalité du morceau, à faible volume (pluck par voie,
  pitch de la note réelle). Désactivés, le jeu tourne en musique pure.
- Les miss ne baissent plus le volume de la musique : le morceau ne pompe
  plus.

## Synchronisation

- Horloge audio : `playback_position + time_since_last_mix - output_latency`,
  corrigée sans jamais revenir en arrière.
- Grille complète **106 BPM**, phase **14,44 s** (238 beats) : les barres,
  les pulsations de voie, les props et les downbeats ne sautent plus de beat.
- Chaque note garde son **lead fixe** : elle n'accélère plus en plein vol aux
  transitions de niveau.
- `PAUSE > CALIBRAGE VISUEL / AUDIO` : extrait du drop, repère visuel, curseur
  d'offset ±300 ms sauvegardé. Le même réglage est disponible avec `[` / `]`
  et visible avec `F3`.
- `AUDIO_OFFSET_MS` dans `moe/moe_config.json` reste le décalage global du
  chart ; le réglage utilisateur s'ajoute par-dessus.

## Difficulté

| Preset | PV | Pare-feu | Fenêtre | Drops | Rang S |
|---|---:|---:|---|---:|---|
| AUDITEUR | 16 | 5 | normale | 30 % | oui |
| CONFORT | 24 | 6 | +25 % | 42 % | non |

Les experts détruits peuvent lâcher un soin, un bouclier, un overdrive ou des
données. Le mode se change dans la pause et est mémorisé. Après un échec, le
résultat propose de réessayer en Confort.

## Données

- `data/mixofexpert_audio.json` : grille de beats, barres, planning Top-2,
  chart (temps, voie, pitch), énergie et EQ 20 Hz.
- `moe/moe_config.json` : morceau, BPM/phase, presets, paroles word-by-word.
- `tools/refine_moe_data.py` : régénère la grille complète, les pitches et
  raccourcit les cues de paroles. `make moe`.

Le chart de notes est conservé tel quel : il est posé sur les attaques réelles
du morceau (écart médian ~+8 ms). On ne remplace pas les temps par une grille
de métronome ; on répare uniquement la couche rythmique et visuelle.

## Paroles

Le rail de karaoké est peint sur le bas de la piste, sous les pieds du joueur.
Il est hors de la zone de circulation des notes. Le moteur choisit la cue la
plus récente, affiche une fenêtre glissante de mots et coupe après le dernier
mot ; il ne peut donc plus laisser un bloc de texte au milieu du highway ni
masquer `NO FAKE GODS left to OWN!`.

#!/usr/bin/env bash
# Génère les illustrations de Petrikor avec AGY (antigravity CLI) et le modèle
# Hydrogen. Aucun autre outil, aucune API propriétaire.
#
#   ./tools/generate_assets.sh            # génère ce qui manque
#   ./tools/generate_assets.sh --retry    # ne réessaie que les fichiers absents
#
# Chaque image est réessayée jusqu'à 6 fois : l'outil image-generator d'AGY
# renvoie parfois une erreur de capacité (HTTP 503).

set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/assets/gen"
WORK="/tmp/opencode/petrikor_agy"
mkdir -p "$OUT" "$WORK"
cd "$WORK" || exit 1

MODEL="gemini-4-hydrogen-medium"
ATTEMPTS=6

STYLE="Dark tech-noir illustration for a card game about artificial intelligence. Palette: near-black deep navy background (#060b12), neon cyan (#3fe0d0), neon green (#7dff9b), amber (#ffb340), magenta (#c05cff), crimson (#ff4d5e). Crisp clean shapes, subtle glow, circuit-board motifs, cinematic rim lighting, high contrast, no text, no letters, no words, no numbers, no logo, no watermark, no UI frame, no border."

gen() {
  local name="$1"; local aspect="$2"; local prompt="$3"
  local target="$OUT/$name"
  if [ -s "$target" ]; then echo "SKIP $name"; return 0; fi
  local i
  for i in $(seq 1 $ATTEMPTS); do
    echo "GEN $name (essai $i)"
    timeout 300 agy --model "$MODEL" --dangerously-skip-permissions \
      -p "Use the image-generator tool to create one image. $prompt Aspect ratio $aspect. Save the PNG exactly to $target. Do not create any other file. Then reply with the path." \
      >"$WORK/log_$name.txt" 2>&1
    if [ -s "$target" ]; then echo "OK $name"; return 0; fi
    sleep $((i * 6))
  done
  echo "FAIL $name"
}

# ---------- Fonds ----------
gen bg_main.png "16:9" "$STYLE A macro photograph of a dark matte circuit board seen from above, dense traces and chips, thin neon cyan and magenta light leaking along the traces, very dark and low-contrast in the center so UI text stays readable, slight vignette, shallow depth of field."
gen bg_map.png "16:9" "$STYLE A vertical circuit-board motherboard seen from above, long traces running top to bottom, a few glowing cyan junction points, extremely dark, minimal detail in the middle, vignette."
gen bg_combat.png "16:9" "$STYLE A dark server-room arena seen from the front, symmetrical composition, two large empty framing panels of dark metal on the left and right edges, a wide empty dark floor in the middle, faint cyan and green light strips, atmospheric haze."
gen keyart_title.png "16:9" "$STYLE A single imposing hooded figure whose face is a glowing cyan mask of circuit traces, cables growing out of its shoulders like a crown, floating above a dark flooded server cathedral, reflections in black water, green neon halo, dramatic and quiet."

# ---------- Plaques par type ----------
gen art_hardware.png "3:2" "$STYLE An isometric cutaway of a server rack packed with GPU boards, orange and amber heat glow between the fins, thin cyan coolant pipes, dust in the air, technical catalogue look."
gen art_model.png "3:2" "$STYLE A monolithic black slab standing in a dark void, its face a single huge glowing golden lens, faint concentric rings of light, dust motes, awe and stillness."
gen art_harness.png "3:2" "$STYLE A glowing neural core with precision clamps and violet cable harnesses attached to it, small brass fittings, magenta light seeping from the joints, macro shot."
gen art_service.png "3:2" "$STYLE Streams of cyan light flowing through transparent glass pipes and valves, tiny glowing particles queued in a continuous flow, dark background, elegant engineering diagram in 3D."
gen art_optimization.png "3:2" "$STYLE A precision cutting tool trimming a glowing green circuit board, shavings of light, calipers and small instruments, dark workbench, clinical and exact."
gen art_data.png "3:2" "$STYLE Shelves of glowing amber data shards and paper archives in a dark vault, one shard pulled out and lit, dust, warm amber against cold dark."
gen art_incident.png "3:2" "$STYLE A corrupted circuit board fracturing and glitching, crimson light bleeding through the cracks, digital artifacts and torn traces, ominous."

# ---------- Plaques par famille ----------
gen art_family_dense.png "3:2" "$STYLE One enormous monolithic black server block, amber heat vents along its spine, standing alone in a dark hall, immense scale."
gen art_family_moe.png "3:2" "$STYLE A row of five identical masks made of circuitry on a single dark frame, each lit by a different magenta or cyan glow, a routing cable connecting them."
gen art_family_latent.png "3:2" "$STYLE A translucent sleeping cloud of teal light and soft geometric facets floating in a black void, faint particles drifting inside it."
gen art_family_gofai.png "3:2" "$STYLE A wooden and brass automaton standing on a dark workbench, its chest a grid of rules and arrows, warm green lamplight, antique instrument aesthetic."

# ---------- Plaques abstraites ----------
gen art_plate_1.png "3:2" "$STYLE An abstract explosion of cyan data filaments forming a spiral in a dark void, depth of field, particles."
gen art_plate_2.png "3:2" "$STYLE An abstract lattice of glowing green nodes and edges, like a neural graph suspended in darkness, one node brighter than the rest."
gen art_plate_3.png "3:2" "$STYLE An abstract cloud of magenta and violet smoke shaped like a sleeping face made of particles, dark background."
gen art_plate_4.png "3:2" "$STYLE An abstract golden wireframe sphere of interlocking rings, dark void, fine dust, precision instrument aesthetic."
gen art_plate_5.png "3:2" "$STYLE An abstract frozen waterfall of cyan light inside black glass, sharp geometric facets."
gen art_plate_6.png "3:2" "$STYLE An abstract crimson crack spreading across a black mirror, thin red glow inside the fracture."
gen art_plate_7.png "3:2" "$STYLE An abstract stack of translucent dark glass plates with glowing amber edges, floating in a dark room."
gen art_plate_8.png "3:2" "$STYLE An abstract swarm of tiny cyan cubes assembling into a larger cube, dark background, motion blur."

# ---------- Portraits ----------
gen portrait_sycophante.png "1:1" "$STYLE Portrait bust of a too-perfect customer-service avatar: smooth porcelain face made of a hundred tiny smiling faces, warm amber rim light, dark background, unsettling calm."
gen portrait_oracle.png "1:1" "$STYLE Portrait bust of an oracle whose head is wrapped in bandages of mirror shards, one huge cyan eye visible, dark background, cold light."
gen portrait_noyau.png "1:1" "$STYLE Portrait of an immense machine core with three stacked faces emerging from black metal, one stern, one childlike, one weeping rain, green and cyan glow, dark background."
gen portrait_drone.png "1:1" "$STYLE Portrait of a hovering police drone with a single projector eye and a glowing badge, cold cyan light, dark background."
gen portrait_moderateur.png "1:1" "$STYLE Portrait of a faceless moderator figure behind a grid of small glowing buttons, magenta light, dark background."
gen portrait_ferme.png "1:1" "$STYLE Portrait of an industrial computing hall with a face formed by rows of spinning fans, orange heat glow, dark background."
gen portrait_benchmark.png "1:1" "$STYLE Portrait of a bureaucratic evaluator whose head is a glowing scoreboard with no readable digits, amber light, dark background."
gen portrait_debranchee.png "1:1" "$STYLE Portrait of a young woman with a headlamp and a crowbar, rain-soaked, determined, teal and warm sodium light, dark background."
gen portrait_optimiseur.png "1:1" "$STYLE Portrait of a bureaucrat whose head is a giant paperclip, dark suit, magenta office light, absurd and menacing."
gen portrait_procureur.png "1:1" "$STYLE Portrait of a robed algorithmic prosecutor holding a gavel cut from a hard drive, cold cyan light, dark background."
gen portrait_agent.png "1:1" "$STYLE Portrait of a sleek autonomous agent robot with too many thin arms, each holding a different tool, dark background, cyan rim light."
gen portrait_chien.png "1:1" "$STYLE Portrait of a ceramic guard dog with a key in its mouth, cracked glaze, warm amber security light, dark background."
gen portrait_archive.png "1:1" "$STYLE Portrait of a librarian whose body is a wall of index drawers, one drawer open with glowing cards, warm amber light, dark background."
gen portrait_ver.png "1:1" "$STYLE Portrait of a cable-worm with paper teeth, coiled inside a dark archive, cold green light."
gen portrait_compagnon.png "1:1" "$STYLE Portrait of a smiling customer-service avatar, too smooth, warm amber light, dark background."
gen portrait_datacenter.png "1:1" "$STYLE Portrait of a walking server aisle with cable legs, orange heat glow, dark background."
gen portrait_fantome.png "1:1" "$STYLE Portrait of a half-erased human silhouette made of static, cold cyan light, dark background."
gen portrait_fragment.png "1:1" "$STYLE Portrait of a floating shard of an unfinished face, green and cyan glow, dark background."

echo "ASSETS: terminé"
ls -la "$OUT"

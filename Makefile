# Petrikor - commandes de développement

GODOT ?= godot

.PHONY: run test smoke audit shots balance assets frames text check import test_moe moe

run: ## lance le jeu
	$(GODOT) --path .

test_moe: ## lance directement le mini-jeu rythmique Mixture of Experts
	$(GODOT) --path . res://scenes/TestMoe.tscn

moe: ## régénère la grille de beats, les pitches et les paroles du MoE
	uv run --with librosa --with scipy --with numpy python tools/refine_moe_data.py

test: ## tests moteur headless
	$(GODOT) --headless --path . -s tests/run_tests.gd

smoke: ## smoke test de toute l'UI + run automatisée
	$(GODOT) --headless --path . res://tests/UiSmoke.tscn

audit: ## audit géométrique, contraste et chevauchement des écrans
	$(GODOT) --headless --path . res://tests/LayoutAudit.tscn

shots: ## captures d'écran + planche-contact (nécessite un affichage X11)
	$(GODOT) --path . --display-driver x11 --rendering-driver opengl3 res://tests/ScreenshotTour.tscn
	uv run --with pillow python tools/contact_sheet.py

balance: ## simulation d'équilibrage des decks de départ
	$(GODOT) --headless --path . res://tests/BalanceReport.tscn

frames: ## redécoupe les cadres de cartes fournis
	uv run --with numpy --with pillow python tools/extract_frames.py
	$(GODOT) --headless --path . --import

assets: ## génère les illustrations manquantes avec AGY (Hydrogen)
	./tools/generate_assets.sh
	$(GODOT) --headless --path . --import

import: ## rescanne le projet (après ajout de class_name)
	$(GODOT) --headless --path . --import

text: ## audit des textes (smileys hors IA, placeholders, tics de slop)
	python3 tools/text_audit.py

check: import test smoke audit text ## import + tests + smoke + audit + texte

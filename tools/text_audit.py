#!/usr/bin/env python3
"""Audit the game text: placeholders, smileys outside AI voices, slop tics.

Hard errors stop the build. Warnings are printed for the writer.

Usage: python3 tools/text_audit.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

# Speakers and enemy ids allowed to use a textual smiley.  The smiley is a
# mask for an AI, never a personality for a human or for the narrator.
AI_SPEAKERS = ("PETRIKOR", "NOYAU", "SYCOPHANTE", "ORACLE", "MODÉRATEUR", "BENCHMARKEUR", "ARCHIVE VIVANTE")
AI_ENEMIES = {
    "drone_federation", "moderateur", "ver_donnees", "sycophante",
    "agent_autonome", "benchmarkeur", "ferme_calcul", "oracle",
    "chien_garde", "archive_vivante", "noyau",
}

EMOTICON = re.compile(r"[:;]-?[)(\]\[]|\^\^")
EMOJI = re.compile(
    "[\U0001F300-\U0001FAFF\U00002600-\U000027BF\U0001F000-\U0001F2FF]"
)

SLOP = [
    (r"ce n['’]est pas", "construction « ce n'est pas X, c'est Y »"),
    (r"au fond,", "tic « au fond »"),
    (r"quelque part", "tic « quelque part »"),
    (r"sans un mot", "tic « sans un mot »"),
    (r"un frisson", "tic « un frisson »"),
    (r"le poids d", "tic « le poids de »"),
    (r"la vraie question", "tic « la vraie question »"),
    (r"et si c['’]était vrai", "question rhétorique"),
    (r"vous voulez la vérité", "question rhétorique"),
    (r"tout le monde est content", "symétrie facile"),
    (r"sauf la terre", "symétrie facile"),
    (r"n['’]est-ce pas", "tic de confirmation"),
    (r"d['’]une certaine manière", "tic de nuance"),
    (r"tout simplement", "tic de modestie"),
]

PLACEHOLDERS = ["MARRAINE", "TODO", "XXX", "Lorem"]


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []
        self.lines = 0
        self.chars = 0

    def text(self, where: str, value: str, allow_smiley: bool, kind: str = "line") -> None:
        if not value:
            return
        self.lines += 1
        self.chars += len(value)
        for marker in PLACEHOLDERS:
            if marker.lower() in value.lower():
                self.errors.append(f"{where}: placeholder « {marker} »")
        if EMOJI.search(value):
            self.errors.append(f"{where}: emoji pictographique interdit")
        if EMOTICON.search(value) and not allow_smiley:
            self.errors.append(f"{where}: smiley hors dialogue d'IA")
        for pattern, label in SLOP:
            if re.search(pattern, value, flags=re.IGNORECASE):
                self.warnings.append(f"{where}: {label}")
        if kind == "line" and len(value) > 280:
            self.warnings.append(f"{where}: réplique très longue ({len(value)} caractères)")
        if kind == "block" and len(value) > 1000:
            self.warnings.append(f"{where}: bloc très long ({len(value)} caractères)")


def load(name: str) -> dict:
    path = DATA / name
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"ERREUR {name}: {exc}")
        raise SystemExit(1)


def speaker_is_ai(speaker: str) -> bool:
    upper = speaker.upper()
    return any(token in upper for token in AI_SPEAKERS)


def audit_story(report: Report) -> None:
    story = load("story.json")

    def line(where: str, entry: dict) -> None:
        if not isinstance(entry, dict):
            report.errors.append(f"{where}: réplique invalide")
            return
        speaker = str(entry.get("speaker", ""))
        if not speaker:
            report.errors.append(f"{where}: réplique sans locuteur")
        text = str(entry.get("text", ""))
        report.text(f"{where} [{speaker or '?'}]", text, speaker_is_ai(speaker))

    opening = story.get("opening", {})
    report.text("story.opening.crawl", str(opening.get("crawl", "")), False, "block")
    for index, scene in enumerate(opening.get("scenes", [])):
        if not isinstance(scene, dict):
            report.errors.append(f"story.opening.scenes.{index}: scène invalide")
            continue
        report.text(f"story.opening.scenes.{index}.overline", str(scene.get("overline", "")), False, "title")
        report.text(f"story.opening.scenes.{index}.title", str(scene.get("title", "")), False, "title")
        report.text(f"story.opening.scenes.{index}.text", str(scene.get("text", "")), False, "block")

    for index, entry in enumerate(story.get("intro", {}).get("lines", [])):
        line(f"story.intro.{index}", entry)

    for act_key, act in story.get("acts", {}).items():
        for index, entry in enumerate(act.get("lines", [])):
            line(f"story.acts.{act_key}.{index}", entry)
        for variant_key, variant in act.get("variants", {}).items():
            for index, entry in enumerate(variant.get("lines", [])):
                line(f"story.acts.{act_key}.{variant_key}.{index}", entry)

    for act_key, lines in story.get("beats", {}).items():
        for index, entry in enumerate(lines):
            line(f"story.beats.{act_key}.{index}", entry)

    for key in ("first_ending", "finale"):
        entry = story.get(key, {})
        report.text(f"story.{key}", str(entry.get("text", "")), key == "first_ending", "block")
        report.text(f"story.{key}.title", str(entry.get("title", "")), False, "title")

    for key, value in story.get("endings", {}).items():
        report.text(f"story.endings.{key}", str(value), False, "block")


def audit_events(report: Report) -> None:
    events = load("events.json").get("events", [])
    seen: set[str] = set()
    for event in events:
        event_id = str(event.get("id", ""))
        if not event_id:
            report.errors.append("events: événement sans id")
            continue
        if event_id in seen:
            report.errors.append(f"events.{event_id}: doublon")
        seen.add(event_id)
        report.text(f"events.{event_id}.title", str(event.get("title", "")), False, "title")
        report.text(f"events.{event_id}.text", str(event.get("text", "")), False, "block")
        for index, choice in enumerate(event.get("choices", [])):
            report.text(f"events.{event_id}.choice{index}", str(choice.get("text", "")), False)
            report.text(f"events.{event_id}.result{index}", str(choice.get("result", "")), False, "block")


def audit_enemies(report: Report) -> None:
    enemies = load("enemies.json").get("enemies", [])
    for enemy in enemies:
        enemy_id = str(enemy.get("id", ""))
        allow = enemy_id in AI_ENEMIES
        report.text(f"enemies.{enemy_id}.name", str(enemy.get("name", "")), allow)
        report.text(f"enemies.{enemy_id}.tagline", str(enemy.get("tagline", "")), allow)
        for key, value in enemy.get("dialogue", {}).items():
            report.text(f"enemies.{enemy_id}.{key}", str(value), allow)


def audit_cards(report: Report) -> None:
    cards = load("cards.json").get("cards", [])
    for card in cards:
        card_id = str(card.get("id", ""))
        report.text(f"cards.{card_id}.name", str(card.get("name", "")), False)
        report.text(f"cards.{card_id}.text", str(card.get("text", "")), False)


def main() -> int:
    report = Report()
    audit_story(report)
    audit_events(report)
    audit_enemies(report)
    audit_cards(report)

    average = report.chars / max(1, report.lines)
    print("PETRIKOR — audit de texte")
    print(f"  {report.lines} chaînes · {report.chars} caractères · {average:.0f} caractères en moyenne")

    if report.errors:
        print("\nERREURS")
        for item in report.errors:
            print("  -", item)
    if report.warnings:
        print("\nAVERTISSEMENTS")
        for item in report.warnings:
            print("  -", item)

    if report.errors:
        print(f"\n{len(report.errors)} erreur(s), {len(report.warnings)} avertissement(s).")
        return 1
    print(f"\n0 erreur, {len(report.warnings)} avertissement(s).")
    return 0


if __name__ == "__main__":
    sys.exit(main())

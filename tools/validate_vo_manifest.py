"""Validate the VO handoff offline. Never reads credentials or calls a service."""
import json
import re
import sys
import unicodedata
from collections import Counter
from pathlib import Path


def validate(path: Path) -> list[str]:
    errors: list[str] = []
    try:
        manifest = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return ["Manifest must be readable UTF-8 JSON."]
    if not isinstance(manifest, dict):
        return ["Manifest root must be an object."]
    if manifest.get("schema_version") != 1:
        errors.append("Expected authoring schema_version 1.")
    lines = manifest.get("lines")
    # Original 48 gameplay cues plus the campaign opening and faction introductions.
    if not isinstance(lines, list) or not 35 <= len(lines) <= 80:
        return errors + ["Expected 35 to 80 bilingual gameplay and narrative lines."]
    speakers = {"station_narrator", "watch_captain", "tunnel_scout", "medic", "engineer"}
    seen_ids, seen_triggers, seen_paths = set(), set(), set()
    groups = Counter()
    required = {"id", "trigger_event", "speaker_archetype", "voice_settings", "text_en", "text_ru", "output_path_en", "output_path_ru"}
    for index, row in enumerate(lines):
        label = f"Line {index + 1}"
        if not isinstance(row, dict) or not required.issubset(row):
            errors.append(f"{label}: missing required fields.")
            continue
        ident, trigger = row["id"], row["trigger_event"]
        if not isinstance(ident, str) or not re.fullmatch(r"fun_[a-z0-9_]+", ident):
            errors.append(f"{label}: invalid ID.")
            continue
        if ident in seen_ids:
            errors.append(f"{label}: duplicate ID.")
        seen_ids.add(ident)
        if not isinstance(trigger, str) or not re.fullmatch(r"[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)+", trigger):
            errors.append(f"{label}: invalid trigger.")
        elif trigger in seen_triggers:
            errors.append(f"{label}: duplicate trigger.")
        else:
            seen_triggers.add(trigger)
            groups[trigger.split(".")[0]] += 1
        if row["speaker_archetype"] not in speakers:
            errors.append(f"{label}: unknown speaker archetype.")
        settings = row["voice_settings"]
        if not isinstance(settings, dict):
            errors.append(f"{label}: voice_settings must be an object.")
        else:
            for key in ("stability", "similarity_boost", "style"):
                value = settings.get(key)
                if type(value) not in (int, float) or not 0 <= value <= 1:
                    errors.append(f"{label}: invalid {key}.")
            speed = settings.get("speed")
            if type(speed) not in (int, float) or not 0.8 <= speed <= 1.2:
                errors.append(f"{label}: speed outside audition range.")
            if type(settings.get("use_speaker_boost")) is not bool:
                errors.append(f"{label}: use_speaker_boost must be boolean.")
        for lang in ("en", "ru"):
            text = row[f"text_{lang}"]
            if not isinstance(text, str) or not text.strip() or len(text.split()) > 24:
                errors.append(f"{label}: {lang} text must be nonempty and <=24 words.")
                continue
            if any(unicodedata.category(char) == "Pd" or char in "\u2212\u00ad" for char in text):
                errors.append(f"{label}: {lang} text contains a dash or hyphen.")
            if any(ord(char) < 32 for char in text) or "TODO" in text or "{" in text or "}" in text:
                errors.append(f"{label}: {lang} text contains controls or unfinished substitutions.")
            cyrillic = bool(re.search(r"[\u0400-\u04ff]", text))
            if cyrillic != (lang == "ru"):
                errors.append(f"{label}: unexpected {lang} writing system.")
            output = row[f"output_path_{lang}"]
            if output != f"res://audio/vo/{lang}/{ident}.ogg" or output in seen_paths:
                errors.append(f"{label}: invalid or duplicate {lang} output path.")
            if isinstance(output, str):
                seen_paths.add(output)
    for group in ("dawn", "raid", "breach", "pressure", "shortage", "ending", "emergency", "expedition"):
        if not groups[group]:
            errors.append(f"Missing trigger group: {group}.")
    pressure = {row.get("trigger_event", "") for row in lines if isinstance(row, dict)}
    if not any(trigger.startswith("pressure.surge.") for trigger in pressure):
        errors.append("Missing Second Wind cues.")
    if not any(trigger.startswith("pressure.breakdown.") for trigger in pressure):
        errors.append("Missing breakdown cues.")
    return errors


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[1] / "audio" / "vo_manifest.json"
    problems = validate(target)
    for problem in problems:
        print("FAIL " + problem)
    if problems:
        sys.exit(1)
    count = len(json.loads(target.read_text(encoding="utf-8"))["lines"])
    print(f"VO MANIFEST OK: {count} bilingual cues; unique IDs, triggers and paths; no dash punctuation.")

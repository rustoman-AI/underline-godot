"""Offline narrative contracts: references, causality, localization and authored prose."""
import json
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ["events.json", "events_story.json", "events_leaders.json", "events_pool.json",
         "station_life_events.json", "tunnel_life_events.json", "deep_life_events.json", "fun_opening.json", "events_checks.json"]


def read(name):
    return json.loads((ROOT / "data" / name).read_text(encoding="utf-8-sig"))


def validate():
    errors, events = [], {}
    ru = read("ru.json")
    campaign = read("narrative_campaign.json")
    rules = campaign["rules"]

    def prose(value, label):
        if not isinstance(value, str) or not value.strip():
            errors.append(label + ": blank prose")
            return
        if any(unicodedata.category(c) == "Pd" or c in "\u2212\u00ad" for c in value):
            errors.append(label + ": dash punctuation")

    def bilingual(node, key, local, label):
        value = node[key]
        pair = value if isinstance(value, dict) else {"en": value, "ru": local.get(value, ru.get(value, ""))}
        for lang in ("en", "ru"):
            prose(pair.get(lang), label + "." + lang)

    for filename in FILES:
        data = read(filename)
        local = ru if isinstance(data, list) else data.get("ru", ru)
        for ev in data if isinstance(data, list) else data["events"]:
            ident = ev["id"]
            if ident in events:
                errors.append("duplicate event " + ident)
            events[ident] = ev
            bilingual(ev, "text" if "text" in ev else "intro", local, ident)
            for branch, value in ev.get("by", {}).items():
                prose(value, ident + ".by." + branch + ".en")
                prose(local.get(value, ru.get(value, "")), ident + ".by." + branch + ".ru")
    for ev in campaign["events"]:
        events[ev["id"]] = ev
        if ev.get("major", False) or not ev.get("chain_only", False):
            errors.append(ev["id"] + ": would disturb classic pool RNG")
        bilingual(ev, "text", ru, ev["id"])
    for ident, ev in events.items():
        follow = ev.get("follow")
        if follow and ident not in rules.get(follow, {}).get("completed", []):
            errors.append(f"{follow}: missing completed parent {ident}")
    rooms = {r["id"] for r in read("rooms.json")}
    residents = {r["id"] for r in read("residents.json")}
    factions = {r["id"] for r in read("faction_leaders.json")["factions"]}
    for ident, rule in rules.items():
        if ident not in events:
            errors.append("rule for unknown event " + ident)
        for dep in rule.get("completed", []):
            if dep not in events:
                errors.append(ident + ": unknown dependency " + dep)
        for key, known in [("rooms", rooms), ("residents", residents), ("audiences", factions)]:
            for value in rule.get(key, []):
                if value not in known:
                    errors.append(f"{ident}: unknown {key} {value}")
        if ident.startswith("lc2_") and ident.replace("lc2_", "lc_", 1) not in rule.get("completed", []):
            errors.append(ident + ": second consequence without first")
    active, done = set(), set()

    def visit(ident):
        if ident in active:
            errors.append("dependency cycle at " + ident)
            return
        if ident in done:
            return
        active.add(ident)
        for dep in rules.get(ident, {}).get("completed", []):
            visit(dep)
        active.remove(ident)
        done.add(ident)

    for ident in rules:
        visit(ident)
    for fid, row in read("leader_lines.json")["factions"].items():
        pairs = {k: row[k] for k in ["first_contact", "pitch", "territory", "trade", "accepted", "declined"]}
        pairs.update(row["bands"])
        pairs.update(row["help"])
        for key, pair in pairs.items():
            for lang in ("en", "ru"):
                prose(pair.get(lang), fid + "." + key + "." + lang)
    for filename in ["vo/cable_radio.json", "vo/underline_vo.json"]:
        for row in read(filename)["lines"]:
            if row.get("type") in ("radio", "story"):
                for lang in ("en", "ru"):
                    prose(row[lang], row["id"] + "." + lang)
                if not row.get("recording_stale") and not row.get("recording_synced"):
                    errors.append(row["id"] + ": changed transcript without stale recording guard")
    for ident, plate in campaign["art"].items():
        if ident not in events or not (ROOT / "assets/events" / (plate + ".webp")).is_file():
            errors.append(ident + ": unknown event or missing authored plate " + plate)
    return errors, len(events), len(rules)


if __name__ == "__main__":
    errors, count, rules = validate()
    for error in errors:
        print("FAIL " + error)
    if errors:
        raise SystemExit(1)
    print(f"NARRATIVE DATA OK: {count} events, {rules} rules, acyclic dependencies, bilingual prose, explicit art.")

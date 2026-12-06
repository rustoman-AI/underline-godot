"""Inspect the Godot 4.7 PCK directory without extracting any file or reading secrets."""
import hashlib
import json
import struct
from pathlib import Path


def verify(directory: Path) -> dict:
    exe, pack = directory / "Underline.exe", directory / "Underline.pck"
    if not exe.is_file() or not pack.is_file():
        raise ValueError("Windows executable and separate resource pack are required")
    with exe.open("rb") as stream:
        stream.seek(-4, 2)
        if stream.read(4) == b"GDPC":
            raise ValueError("Executable embeds a pack instead of using the separate pack")
    entries = {}
    with pack.open("rb") as stream:
        magic, version = struct.unpack("<II", stream.read(8))
        if magic != 0x43504447 or version != 4:
            raise ValueError("Expected Godot 4.7 PCK format 4")
        stream.seek(32)
        offset = struct.unpack("<Q", stream.read(8))[0]
        if offset >= pack.stat().st_size:
            raise ValueError("Invalid pack directory offset")
        stream.seek(offset)
        count = struct.unpack("<I", stream.read(4))[0]
        if not 1 <= count <= 100000:
            raise ValueError("Invalid pack directory count")
        for _ in range(count):
            length = struct.unpack("<I", stream.read(4))[0]
            if not 0 < length < 4096:
                raise ValueError("Invalid pack path length")
            name = stream.read(length).rstrip(b"\0").decode("utf-8")
            data_offset, size = struct.unpack("<QQ", stream.read(16))
            stream.read(20)  # MD5 and entry flags, never file contents.
            if name in entries:
                raise ValueError("Duplicate pack entry")
            entries[name] = {"offset": data_offset, "size": size}

    def forbidden(name: str) -> bool:
        parts = name.replace("\\", "/").lower().split("/")
        return any(part in ("tools", ".tools", ".env", ".vo_cache.json", "export_credentials.cfg")
                   or part.startswith(".env.") for part in parts)

    if any(forbidden(name) for name in entries):
        raise ValueError("Forbidden secret/cache/tool path found in pack directory")
    if any(forbidden(path.relative_to(directory).as_posix()) for path in directory.rglob("*") if path.is_file()):
        raise ValueError("Forbidden secret/cache/tool path found beside executable")
    project = Path(__file__).resolve().parents[1]
    runtime = json.loads((project / "data/vo/fun_upgrade.json").read_text(encoding="utf-8"))
    voices = [row[f"audio_{lang}"].removeprefix("res://") for row in runtime["lines"] for lang in ("en", "ru")]
    if len(voices) != 96 or len(set(voices)) != 96:
        raise ValueError("Expected exactly 96 distinct EN/RU voiceovers")
    for voice in voices:
        if not any(voice + suffix in entries for suffix in ("", ".import", ".remap")):
            raise ValueError("Missing voice resource mapping: " + voice)
        with (project / voice).open("rb") as stream:
            if stream.read(4) != b"OggS":
                raise ValueError("Voice file is not an Ogg container: " + voice)
    art_count = sum(name.startswith("assets/ui/") for name in entries)
    if not art_count:
        raise ValueError("UI art missing from pack")
    custom_icons = ["assets/icons/actions/lever_overtime.png", "assets/icons/actions/lever_rations.png",
                    "assets/icons/actions/lever_salvage.png", "assets/icons/status/badge_second_wind.png",
                    "assets/icons/status/badge_breakdown.png"]
    if any(not any(path + suffix in entries for suffix in ("", ".import", ".remap")) for path in custom_icons):
        raise ValueError("Custom emergency/pressure icons missing from pack")
    def digest(path: Path) -> str:
        with path.open("rb") as stream:
            return hashlib.file_digest(stream, "sha256").hexdigest()
    return {"exe": str(exe.resolve()), "pack": str(pack.resolve()), "pack_entries": count,
            "bilingual_voice_files": len(voices), "ui_art_mappings": art_count,
            "custom_icons": len(custom_icons), "forbidden_files": 0,
            "exe_sha256": digest(exe), "pack_sha256": digest(pack)}


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    result = verify(root / "build/en/windows")
    (root / "build/windows_build_verification.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(f"WINDOWS BUILD OK: {result['pack_entries']} pack entries, 96 Ogg voiceovers, UI art, zero forbidden paths.")

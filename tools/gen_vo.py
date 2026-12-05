"""Generate localized EN/RU Ogg Vorbis voiceovers via ElevenLabs (eleven_v3 + multilingual v2 fallback).

Security rules:
- Loads .env locally from repo root; NEVER prints, logs, or caches credentials or headers.
- Auto-checks ELEVENLABS_API_KEY, then ELEVENLABS_API, then ELVENLABS_API, stripping quotes.
- Caches SHA-256 content+voice+settings hashes in audio/.vo_cache.json so lines generate once.
- Transcodes to real 44.1 kHz mono Ogg Vorbis (-23 LUFS, -2.5 dBTP).
- Emits data/vo/fun_upgrade.json (48 fun_cue lines) and data/vo/narrative_intro.json (prologue + intro cues).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

from validate_vo_manifest import validate as validate_manifest

ROOT = Path(__file__).resolve().parents[1]
MANIFEST_PATH = ROOT / "audio" / "vo_manifest.json"
VOICES_PATH = ROOT / "audio" / "vo_voices.json"
CACHE_PATH = ROOT / "audio" / ".vo_cache.json"
ORIGINALS_DIR = ROOT / "audio" / "_originals"
RUNTIME_JSON_PATH = ROOT / "data" / "vo" / "fun_upgrade.json"
NARRATIVE_VO_JSON_PATH = ROOT / "data" / "vo" / "narrative_intro.json"
LEADER_LINES_PATH = ROOT / "data" / "leader_lines.json"
CABLE_RADIO_PATH = ROOT / "data" / "vo" / "cable_radio.json"
UNDERLINE_VO_PATH = ROOT / "data" / "vo" / "underline_vo.json"

DEFAULT_MODEL_ID = "eleven_v3"
FALLBACK_MODEL_ID = "eleven_multilingual_v2"

ARCHETYPES = (
    "station_narrator",
    "watch_captain",
    "tunnel_scout",
    "medic",
    "engineer",
)

NARRATIVE_CUE_PREFIXES = ("fun_intro_", "fun_origin_", "fun_story_")

# Verified EN + RU professional actors for gritty underground drama (never social-media/cartoon voices)
PREFERRED_ARCHETYPE_VOICES = {
    "station_narrator": {"voice_id": "mwSotaX4JZvDBLkikIUZ", "name": "Adam - Warm, Resonant, Grounded"},
    "watch_captain": {"voice_id": "HIGUfNOdjuWQwwapnTRW", "name": "Chuck Miller - Deep, Raspy, American"},
    "engineer": {"voice_id": "lxYfHSkYm1EzQzGhdbfc", "name": "Jessica Anne Bogart - VO Professional"},
    "medic": {"voice_id": "BcIZ7kngidiArTkRyUAp", "name": "Karina - Warm, Natural & Conversational"},
    "tunnel_scout": {"voice_id": "zGjIP4SZlMnY9m93k97r", "name": "Hope - Clear, Relatable and Charismatic"},
}

BUILTIN_VOICES = {
    "station_narrator": {"voice_id": "nPczCjzI2devNBz1zQrb", "name": "Brian"},
    "watch_captain": {"voice_id": "pqHfZKP75CvOlQylNhV4", "name": "Bill"},
    "tunnel_scout": {"voice_id": "Xb7hH8MSUJpSbSDYk0k2", "name": "Alice"},
    "medic": {"voice_id": "EXAVITQu4vr4xnSDxMaL", "name": "Sarah"},
    "engineer": {"voice_id": "pFZP5JQG7iQjIQuC4Bku", "name": "Lily"},
}

LEADER_VOICES = {
    "depot": {"voice_id": "Q4oILuo4P8VeXtE6FMLI", "name": "Matthew Schmitz", "style": 0.72},
    "directorate": {"voice_id": "e5WNhrdI30aXpS2RSGm1", "name": "Ian Cartwell", "style": 0.48},
    "synod": {"voice_id": "BcIZ7kngidiArTkRyUAp", "name": "Karina", "style": 0.58},
    "exchange": {"voice_id": "KrzS8SPOhDLAQ1kPsDxL", "name": "Ryan T", "style": 0.66},
    "black_flag": {"voice_id": "zGjIP4SZlMnY9m93k97r", "name": "Hope", "style": 0.62},
}

RADIO_VOICE = {"voice_id": "BtWabtumIemAotTjP5sk", "name": "Robert - Broadcaster", "style": 0.55}

CAST_STORY_VOICES = {
    "jonah": {"voice_id": "HIGUfNOdjuWQwwapnTRW", "style": 0.65},
    "inez": {"voice_id": "BcIZ7kngidiArTkRyUAp", "style": 0.62},
    "mara": {"voice_id": "lxYfHSkYm1EzQzGhdbfc", "style": 0.68},
    "ruth": {"voice_id": "BcIZ7kngidiArTkRyUAp", "style": 0.58},
    "nora": {"voice_id": "zGjIP4SZlMnY9m93k97r", "style": 0.60},
    "chris": {"voice_id": "Q4oILuo4P8VeXtE6FMLI", "style": 0.62},
    "mina": {"voice_id": "ijbjxuucMt4vnA0kA9IO", "style": 0.60},
    "kim": {"voice_id": "lxYfHSkYm1EzQzGhdbfc", "style": 0.60},
    "drew": {"voice_id": "kLhAstPcnnPxqzk6gS5i", "style": 0.58},
    "ann": {"voice_id": "zGjIP4SZlMnY9m93k97r", "style": 0.62},
}

PROLOGUE_SCENES_VO = [
    {
        "id": "prologue_s1_surface",
        "trigger": "prologue.scene1",
        "speaker": "station_narrator",
        "en": (
            "At twenty to four in the morning a blinding white flash tore across the upper sky over New York. "
            "Earth's weakened magnetic shield failed for eleven seconds, and every substation from Manhattan to the Coney boardwalk blew at once. "
            "Harbor refineries ignited along the bay. Freezing chemical smog and black ash rolled down the avenues until three breaths on the street burned human lungs raw. "
            "Broken water mains flooded the stairwells as tens of thousands fled into the Brooklyn subway tunnels. Nobody who climbed back up to look ever returned."
        ),
        "ru": (
            "Без двадцати четыре утра ослепительная белая вспышка распорола небо над Нью Йорком. "
            "Ослабленный магнитный щит Земли рухнул на одиннадцать секунд, и все подстанции от Манхэттена до побережья Кони сгорели в один миг. "
            "Вдоль залива вспыхнули нефтехранилища. Ледяной ядовитый смог и чёрный пепел накрыли проспекты так плотно, что три вдоха на улице выжигали лёгкие до крови. "
            "Прорванные магистрали хлынули на лестницы, когда десятки тысяч людей бросились вниз, в тоннели бруклинского метро. Никто из поднявшихся наверх на разведку больше не вернулся."
        ),
        "audio_en": "res://audio/vo/en/prologue_s1_surface.ogg",
        "audio_ru": "res://audio/vo/ru/prologue_s1_surface.ogg",
        "style": 0.66,
    },
    {
        "id": "prologue_s2_stillwell",
        "trigger": "prologue.scene2",
        "speaker": "watch_captain",
        "en": (
            "Main hub Stillwell Avenue was meant to shelter everyone, until guards produced a stamped gate order printed months before the Flash while rumors spread of a stocked bunker under City Hall called the Floor. "
            "Underground Brooklyn fractured overnight. Lionel Abelard's Iron Directorate seized northern junctions at gunpoint. "
            "Dorothy Chen's Synod turned platforms into sickrooms preaching never to climb up, while the independent Sisters of the Garden walled off lamp farms to grow greens. "
            "Bernie Shaw's Depot crews burned that gate order in shame, Marcel Toussaint's Free Exchange priced every crate, and Niki Ortega's Lamplighters took the dark tracks. "
            "When shots reached our spur, our ten retreated here and welded the steel bulkhead shut."
        ),
        "ru": (
            "Главный узел Стиллуэлл должен был вместить всех, пока охрана не предъявила казённый приказ о закрытии ворот, отпечатанный задолго до Вспышки, а по путям пополз слух о забитом припасами бункере под мэрией по прозвищу Этаж. "
            "Подземный Бруклин раскололся в считаные дни. Железная Дирекция Лайонела Абеларда заняла северные развилки с оружием. "
            "Синод Дороти Чен открыл лазареты и объявил подъём наверх грехом, а отдельная община Сестёр Сада отгородила теплицы под лампами. "
            "Стрелочники Депо Берни Шоу сожгли позорный приказ Стиллуэлла, Свободная Биржа Марселя Туссена назначила цену каждому ящику, а Фонарщики Ники Ортеги ушли в тёмные перегоны. "
            "Когда стрельба дошла до нашей ветки, мы увели десятерых в техузел и наглухо заварили шлюз."
        ),
        "audio_en": "res://audio/vo/en/prologue_s2_stillwell.ogg",
        "audio_ru": "res://audio/vo/ru/prologue_s2_stillwell.ogg",
        "style": 0.68,
    },
    {
        "id": "prologue_s3_survivors",
        "trigger": "prologue.scene3",
        "speaker": "medic",
        "en": (
            "You were the senior night shift engineer on this spur. "
            "Now ten cold, exhausted survivors sit around our single roaring generator waiting for your call: mechanic Mara Quill, veteran Jonah Peck, medic Ruth Adel, wire tech Nora Kim, myself, and five Coney neighbors pulled from the stairs. "
            "Seconds before the welding torch sealed the last gap in the steel doors, there was room to drag one final heavy load out of the smoke. What did you order the crew to save?"
        ),
        "ru": (
            "До катастрофы вы были старшим сменным инженером этого участка. "
            "Теперь десять продрогших людей сидят у единственного гудящего генератора и ждут вашего слова: механик Мара Куилл, ветеран Джона Пек, фельдшер Рут Адель, связистка Нора Ким, я и пятеро соседей с лестницы Кони. "
            "За секунду до того, как горелка наглухо заварила последнюю щель гермоворот, из дыма можно было втащить внутрь только один тяжёлый груз. Что вы приказали спасти?"
        ),
        "audio_en": "res://audio/vo/en/prologue_s3_survivors.ogg",
        "audio_ru": "res://audio/vo/ru/prologue_s3_survivors.ogg",
        "style": 0.64,
    },
    {
        "id": "prologue_s4_generator",
        "trigger": "prologue.scene4",
        "speaker": "engineer",
        "en": (
            "Listen to me, boss! Surface ash just choked the upper shaft, and our diesel exhaust has nowhere left to vent! "
            "Portable canisters hold twelve air, barely a few days of breathing. "
            "Click an open bay on Level One right now, spend ten materials on an Air Filter, and assign someone to the fans before week's end, or we suffocate in our sleep before food ever runs out!"
        ),
        "ru": (
            "Слышишь меня, командир?! Пепел сверху намертво забил вытяжку, и выхлопу дизеля некуда уходить! "
            "В переносных баллонах двенадцать единиц воздуха, от силы на пару суток. "
            "Сейчас же выбери свободный отсек первого яруса, вложи десять материалов в воздушный фильтр и поставь человека к вентиляторам до конца недели, иначе задохнёмся во сне раньше, чем кончится еда!"
        ),
        "audio_en": "res://audio/vo/en/prologue_s4_generator.ogg",
        "audio_ru": "res://audio/vo/ru/prologue_s4_generator.ogg",
        "style": 0.74,
    },
]


def _strip_quotes(value: str) -> str:
    val = value.strip()
    if len(val) >= 2 and ((val[0] == val[-1] == '"') or (val[0] == val[-1] == "'")):
        val = val[1:-1].strip()
    return val


def _parse_dotenv(env_path: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    if not env_path.is_file():
        return out
    raw = env_path.read_text(encoding="utf-8-sig", errors="replace")
    for line in raw.splitlines():
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        if s.startswith("export "):
            s = s[7:].strip()
        if "=" not in s:
            continue
        key, val = s.split("=", 1)
        key = key.strip()
        val = val.strip()
        if val and val[0] not in ('"', "'") and " #" in val:
            val = val.split(" #", 1)[0].strip()
        out[key] = _strip_quotes(val)
    return out


def _load_api_key() -> tuple[str, str]:
    key_names = ("ELEVENLABS_API_KEY", "ELEVENLABS_API", "ELVENLABS_API")
    dotenv_vals = _parse_dotenv(ROOT / ".env")
    candidates: list[tuple[str, str]] = []
    for name in key_names:
        env_val = _strip_quotes(os.environ.get(name, ""))
        if env_val:
            candidates.append((env_val, f"environ:{name}"))
        file_val = _strip_quotes(dotenv_vals.get(name, ""))
        if file_val:
            candidates.append((file_val, f".env:{name}"))
    lower_map = {k.upper(): (k, v) for k, v in dotenv_vals.items()}
    for name in key_names:
        if name in lower_map and lower_map[name][1]:
            candidates.append((_strip_quotes(lower_map[name][1]), f".env:{lower_map[name][0]}"))
    for k, v in dotenv_vals.items():
        ku = k.upper()
        if ("ELEVEN" in ku or "ELVEN" in ku or "XI_" in ku) and _strip_quotes(v):
            candidates.append((_strip_quotes(v), f".env:{k}"))
    for val, src in candidates:
        if val.startswith("sk_"):
            return val, src
    if candidates:
        return candidates[0]
    return "", ""


def _find_ffmpeg() -> Path:
    ffmpeg_root = ROOT / ".tools" / "ffmpeg"
    if ffmpeg_root.is_dir():
        direct = ffmpeg_root / "ffmpeg.exe"
        if direct.is_file():
            return direct
        for candidate in sorted(ffmpeg_root.glob("*/bin/ffmpeg.exe"), reverse=True):
            if candidate.is_file():
                return candidate
    which = shutil.which("ffmpeg")
    if which:
        return Path(which)
    raise RuntimeError("ffmpeg executable not found in .tools/ffmpeg or PATH.")


def _safe_http_json(url: str, api_key: str, timeout: int = 30) -> dict | None:
    req = urllib.request.Request(
        url,
        headers={
            "xi-api-key": api_key,
            "Accept": "application/json",
            "User-Agent": "UnderlineVOPipeline/2.0",
        },
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8", errors="replace"))
    except urllib.error.HTTPError as exc:
        print(f"NOTE: {url.split('/')[-1]} returned HTTP {exc.code}; using fallback voice table.")
        return None
    except (urllib.error.URLError, TimeoutError, ValueError):
        print("NOTE: ElevenLabs JSON endpoint unreachable; using fallback voice table.")
        return None


def _resolve_voices(api_key: str, refresh: bool = False) -> dict:
    if VOICES_PATH.is_file() and not refresh:
        try:
            existing = json.loads(VOICES_PATH.read_text(encoding="utf-8"))
            arch = existing.get("archetypes", {})
            if (
                existing.get("model_id") == DEFAULT_MODEL_ID
                and isinstance(arch, dict)
                and all(isinstance(arch.get(a), dict) and arch[a].get("voice_id") for a in ARCHETYPES)
            ):
                return existing
        except (OSError, ValueError):
            pass

    payload = _safe_http_json("https://api.elevenlabs.io/v1/voices", api_key) if api_key else None
    voices = payload.get("voices", []) if isinstance(payload, dict) else []
    available_ids = {str(v.get("voice_id", "")): str(v.get("name", "")) for v in voices if isinstance(v, dict)}

    assigned: dict[str, dict[str, str]] = {}
    for archetype in ARCHETYPES:
        pref = PREFERRED_ARCHETYPE_VOICES[archetype]
        if not available_ids or pref["voice_id"] in available_ids:
            assigned[archetype] = {"voice_id": pref["voice_id"], "name": available_ids.get(pref["voice_id"], pref["name"])}
        else:
            b = BUILTIN_VOICES[archetype]
            assigned[archetype] = {"voice_id": b["voice_id"], "name": b["name"]}

    out = {
        "schema_version": 2,
        "model_id": DEFAULT_MODEL_ID,
        "archetypes": assigned,
        "available_ids": sorted(available_ids.keys()) if available_ids else [],
    }
    VOICES_PATH.parent.mkdir(parents=True, exist_ok=True)
    VOICES_PATH.write_text(json.dumps({k: v for k, v in out.items() if k != "available_ids"}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return out


def _load_cache() -> dict:
    if CACHE_PATH.is_file():
        try:
            data = json.loads(CACHE_PATH.read_text(encoding="utf-8"))
            if isinstance(data, dict) and isinstance(data.get("entries"), dict):
                return data
        except (OSError, ValueError):
            pass
    return {"schema_version": 2, "entries": {}}


def _save_cache(cache: dict) -> None:
    CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
    tmp = CACHE_PATH.with_suffix(".tmp")
    tmp.write_text(json.dumps(cache, indent=2, ensure_ascii=False, sort_keys=True) + "\n", encoding="utf-8")
    tmp.replace(CACHE_PATH)


def _line_hash(cue_id: str, lang: str, text: str, voice_id: str, model_id: str, settings: dict) -> str:
    canonical = json.dumps(
        {
            "id": cue_id,
            "lang": lang,
            "text": text,
            "voice_id": voice_id,
            "model_id": model_id,
            "voice_settings": settings,
            "format": "ogg_vorbis_44100_mono_lufs-23",
        },
        ensure_ascii=False,
        sort_keys=True,
    )
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def _v3_stability(val: float) -> float:
    if val < 0.25:
        return 0.0
    if val > 0.80:
        return 1.0
    return 0.5


def _tts_download_mp3(api_key: str, voice_id: str, model_id: str, text: str, settings: dict) -> bytes:
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format=mp3_44100_128"
    cur_model = model_id
    raw_stab = float(settings.get("stability", 0.5))
    voice_settings = {
        "stability": _v3_stability(raw_stab) if cur_model == "eleven_v3" else min(0.45, raw_stab),
        "similarity_boost": float(settings.get("similarity_boost", 0.78)),
        "style": float(settings.get("style", 0.65)),
        "use_speaker_boost": bool(settings.get("use_speaker_boost", True)),
    }
    if cur_model != "eleven_v3" and "speed" in settings:
        voice_settings["speed"] = float(settings.get("speed", 0.96))

    for attempt in range(5):
        body = json.dumps(
            {
                "text": text,
                "model_id": cur_model,
                "voice_settings": voice_settings,
            },
            ensure_ascii=False,
        ).encode("utf-8")
        req = urllib.request.Request(
            url,
            data=body,
            headers={
                "xi-api-key": api_key,
                "Content-Type": "application/json",
                "Accept": "audio/mpeg",
                "User-Agent": "UnderlineVOPipeline/2.0",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=75) as resp:
                audio_bytes = resp.read()
                if len(audio_bytes) < 256:
                    raise RuntimeError("ElevenLabs returned unexpectedly short audio payload.")
                return audio_bytes
        except urllib.error.HTTPError as exc:
            err_body = ""
            try:
                err_body = exc.read().decode("utf-8", errors="replace")[:320]
            except Exception:
                pass
            if exc.code in (400, 422) and "invalid_api_key" not in err_body and "quota_exceeded" not in err_body:
                if cur_model == "eleven_v3":
                    cur_model = FALLBACK_MODEL_ID
                    voice_settings["stability"] = 0.36
                    voice_settings["style"] = max(0.55, float(settings.get("style", 0.65)))
                    continue
                if "speed" in voice_settings:
                    voice_settings.pop("speed", None)
                    continue
            if exc.code in (429, 500, 502, 503, 504) and attempt < 4:
                time.sleep(1.5 * (2 ** attempt))
                continue
            clean_detail = err_body.replace("\n", " ").strip()
            if api_key and api_key in clean_detail:
                clean_detail = clean_detail.replace(api_key, "<redacted>")
            raise RuntimeError(f"ElevenLabs TTS HTTP {exc.code}: {clean_detail[:260]}") from None
        except (urllib.error.URLError, TimeoutError) as exc:
            if attempt < 4:
                time.sleep(1.5 * (2 ** attempt))
                continue
            raise RuntimeError(f"ElevenLabs TTS network error: {type(exc).__name__}") from None
    raise RuntimeError("ElevenLabs TTS retries exhausted.")


def _transcode_to_ogg(ffmpeg: Path, mp3_path: Path, ogg_path: Path) -> None:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_ogg = ogg_path.with_suffix(".tmp.ogg")
    af = (
        "silenceremove=start_periods=1:start_silence=0.05:start_threshold=-48dB,"
        "loudnorm=I=-23:TP=-2.5:LRA=7"
    )
    cmd = [
        str(ffmpeg),
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(mp3_path),
        "-vn",
        "-af",
        af,
        "-ar",
        "44100",
        "-ac",
        "1",
        "-c:a",
        "libvorbis",
        "-q:a",
        "4",
        str(tmp_ogg),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0 or not tmp_ogg.is_file() or tmp_ogg.stat().st_size < 256:
        err = (proc.stderr or "").strip()[:200]
        if tmp_ogg.exists():
            tmp_ogg.unlink()
        raise RuntimeError(f"ffmpeg transcode failed for {ogg_path.name}: {err}")
    with tmp_ogg.open("rb") as fh:
        magic = fh.read(4)
    if magic != b"OggS":
        tmp_ogg.unlink()
        raise RuntimeError(f"Transcoded file {ogg_path.name} is not valid Ogg Vorbis.")
    tmp_ogg.replace(ogg_path)


def _write_runtime_vo_catalog(manifest_lines: list[dict]) -> None:
    fun_lines = []
    narrative_lines = []
    for sc in PROLOGUE_SCENES_VO:
        narrative_lines.append(
            {
                "id": sc["id"],
                "type": "narrative_cue",
                "trigger": sc["trigger"],
                "speaker": sc["speaker"],
                "en": sc["en"],
                "ru": sc["ru"],
                "audio_en": sc["audio_en"],
                "audio_ru": sc["audio_ru"],
            }
        )
    for row in manifest_lines:
        is_narrative = row["id"].startswith(NARRATIVE_CUE_PREFIXES)
        entry = {
            "id": row["id"],
            "type": "narrative_cue" if is_narrative else "fun_cue",
            "trigger": row["trigger_event"],
            "speaker": row["speaker_archetype"],
            "en": row["text_en"],
            "ru": row["text_ru"],
            "audio_en": row["output_path_en"],
            "audio_ru": row["output_path_ru"],
        }
        if is_narrative:
            narrative_lines.append(entry)
        else:
            fun_lines.append(entry)

    out_fun = {
        "_note": (
            "Generated by tools/gen_vo.py from audio/vo_manifest.json (48 gameplay cues). "
            "Loaded by Voice / VoiceoverManager with silent fallback when an audio asset is absent."
        ),
        "lines": fun_lines,
    }
    RUNTIME_JSON_PATH.parent.mkdir(parents=True, exist_ok=True)
    RUNTIME_JSON_PATH.write_text(json.dumps(out_fun, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")

    out_nar = {
        "version": 2,
        "lines": narrative_lines,
    }
    NARRATIVE_VO_JSON_PATH.parent.mkdir(parents=True, exist_ok=True)
    NARRATIVE_VO_JSON_PATH.write_text(json.dumps(out_nar, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")


def _res_to_disk(res_path: str) -> Path:
    if not res_path.startswith("res://"):
        raise ValueError(f"Expected res:// path, got {res_path}")
    return ROOT / res_path[len("res://") :]


def _enqueue_if_needed(
    jobs: list[dict],
    entries: dict,
    cue_id: str,
    lang: str,
    text: str,
    voice_id: str,
    model_id: str,
    settings: dict,
    out_res: str,
    meta: dict | None = None,
) -> bool:
    out_path = _res_to_disk(out_res)
    cache_key = f"{cue_id}:{lang}"
    digest = _line_hash(cue_id, lang, text, voice_id, model_id, settings)
    prev = entries.get(cache_key)
    if (
        isinstance(prev, dict)
        and prev.get("sha256") == digest
        and out_path.is_file()
        and out_path.stat().st_size >= 256
    ):
        return True
    jobs.append(
        {
            "cache_key": cache_key,
            "id": cue_id,
            "lang": lang,
            "text": text,
            "voice_id": voice_id,
            "model_id": model_id,
            "settings": settings,
            "out_res": out_res,
            "out_path": out_path,
            "sha256": digest,
            "meta": meta or {},
        }
    )
    return False


def _collect_cast_jobs(jobs: list[dict], entries: dict, archetypes: dict, model_id: str) -> int:
    cached = 0
    # 1. Full 4-scene prologue cinematic voiceovers
    for sc in PROLOGUE_SCENES_VO:
        vid = str(archetypes[sc["speaker"]]["voice_id"])
        st = {"stability": 0.5, "similarity_boost": 0.78, "style": float(sc.get("style", 0.66)), "use_speaker_boost": True}
        for lang in ("en", "ru"):
            if _enqueue_if_needed(jobs, entries, sc["id"], lang, sc[lang], vid, model_id, st, sc[f"audio_{lang}"]):
                cached += 1

    # 2. All 55 Faction Leader Audience lines (5 leaders x 11 keys x 2 languages = 110 files)
    if LEADER_LINES_PATH.is_file():
        ll = json.loads(LEADER_LINES_PATH.read_text(encoding="utf-8-sig"))
        factions = ll.get("factions", {})
        leader_keys = (
            "first_contact",
            "band_hostile",
            "band_cold",
            "band_wary",
            "band_useful",
            "band_pact",
            "territory",
            "trade",
            "pitch",
            "accepted",
            "declined",
        )
        for fid, fdata in factions.items():
            lvoice = LEADER_VOICES.get(fid, PREFERRED_ARCHETYPE_VOICES["station_narrator"])
            vid = str(lvoice["voice_id"])
            st = {"stability": 0.5, "similarity_boost": 0.78, "style": float(lvoice.get("style", 0.64)), "use_speaker_boost": True}
            for k in leader_keys:
                pair = fdata["bands"][k[5:]] if k.startswith("band_") else fdata[k]
                for lang in ("en", "ru"):
                    out_res = f"res://assets/audio/vo/lead_{fid}_{k}_{lang}.ogg"
                    cid = f"lead_{fid}_{k}"
                    if _enqueue_if_needed(jobs, entries, cid, lang, str(pair[lang]), vid, model_id, st, out_res, {"kind": "leader"}):
                        cached += 1

    # 3. Cable Radio broadcasts (16 lines)
    if CABLE_RADIO_PATH.is_file():
        cr = json.loads(CABLE_RADIO_PATH.read_text(encoding="utf-8-sig"))
        r_vid = str(RADIO_VOICE["voice_id"])
        r_st = {"stability": 0.5, "similarity_boost": 0.78, "style": float(RADIO_VOICE["style"]), "use_speaker_boost": True}
        for row in cr.get("lines", []):
            cid = str(row["id"])
            for lang in ("en", "ru"):
                if _enqueue_if_needed(jobs, entries, cid, lang, str(row[lang]), r_vid, model_id, r_st, str(row[f"audio_{lang}"]), {"kind": "cable_radio", "id": cid}):
                    cached += 1

    # 4. Core underline_vo.json lines (event reactions + radio + Origin 10 survivor stories)
    if UNDERLINE_VO_PATH.is_file():
        uv = json.loads(UNDERLINE_VO_PATH.read_text(encoding="utf-8-sig"))
        for row in uv.get("lines", []):
            rtype = str(row.get("type", ""))
            cid = str(row.get("id", ""))
            if rtype == "radio":
                vid = str(RADIO_VOICE["voice_id"])
                st = {"stability": 0.5, "similarity_boost": 0.78, "style": 0.55, "use_speaker_boost": True}
            elif rtype == "event":
                vid = str(archetypes["watch_captain"]["voice_id"])
                st = {"stability": 0.5, "similarity_boost": 0.78, "style": 0.64, "use_speaker_boost": True}
            elif rtype == "story" and str(row.get("cast", "")) in CAST_STORY_VOICES:
                cinfo = CAST_STORY_VOICES[str(row["cast"])]
                vid = str(cinfo["voice_id"])
                st = {"stability": 0.5, "similarity_boost": 0.80, "style": float(cinfo["style"]), "use_speaker_boost": True}
            else:
                continue
            for lang in ("en", "ru"):
                out_res = str(row.get(f"audio_{lang}", ""))
                if out_res and _enqueue_if_needed(jobs, entries, cid, lang, str(row[lang]), vid, model_id, st, out_res, {"kind": "underline_vo", "id": cid}):
                    cached += 1
    return cached


def _sync_unstale_flags(entries: dict) -> None:
    # Un-stale leader_lines.json once all 110 leader .ogg files exist on disk
    if LEADER_LINES_PATH.is_file():
        ll = json.loads(LEADER_LINES_PATH.read_text(encoding="utf-8-sig"))
        factions = ll.get("factions", {})
        leader_keys = (
            "first_contact", "band_hostile", "band_cold", "band_wary", "band_useful",
            "band_pact", "territory", "trade", "pitch", "accepted", "declined",
        )
        all_present = True
        for fid in factions:
            for k in leader_keys:
                for lang in ("en", "ru"):
                    p = ROOT / "assets" / "audio" / "vo" / f"lead_{fid}_{k}_{lang}.ogg"
                    if not p.is_file() or p.stat().st_size < 256:
                        all_present = False
                        break
        if all_present and ll.get("recordings_stale", False):
            ll["recordings_stale"] = False
            LEADER_LINES_PATH.write_text(json.dumps(ll, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
            print("Enabled faction leader voiceovers (recordings_stale = false, all 110 takes verified).")

    # Un-stale any cable_radio.json / underline_vo.json rows whose EN+RU takes were generated in this cache
    for json_path in (CABLE_RADIO_PATH, UNDERLINE_VO_PATH):
        if not json_path.is_file():
            continue
        doc = json.loads(json_path.read_text(encoding="utf-8-sig"))
        changed = False
        for row in doc.get("lines", []):
            cid = str(row.get("id", ""))
            if not row.get("recording_stale"):
                continue
            ok_both = True
            for lang in ("en", "ru"):
                out_res = str(row.get(f"audio_{lang}", ""))
                if not out_res or f"{cid}:{lang}" not in entries:
                    ok_both = False
                    break
                p = _res_to_disk(out_res)
                if not p.is_file() or p.stat().st_size < 256:
                    ok_both = False
                    break
            if ok_both:
                row.pop("recording_stale", None)
                row["recording_synced"] = True
                changed = True
        if changed:
            json_path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
            print(f"Un-staled verified takes in {json_path.name}.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate EN/RU ElevenLabs VO (eleven_v3) for Underline.")
    parser.add_argument("--dry-run", action="store_true", help="Validate manifest, voices, and cache without TTS calls.")
    parser.add_argument("--check-env", action="store_true", help="Print redacted credential diagnostics without reading/printing secret values.")
    parser.add_argument("--refresh-voices", action="store_true", help="Re-query /v1/voices and refresh audio/vo_voices.json.")
    parser.add_argument("--include-cast", action="store_true", help="Also generate 4-scene prologue VO, 55 leader lines, cable radio, and core survivor stories.")
    parser.add_argument("--workers", type=int, default=4, help="Max concurrent ElevenLabs requests (default: 4).")
    parser.add_argument("--limit", type=int, default=0, help="Optional max uncached takes to generate (0 = all).")
    args = parser.parse_args()

    if args.check_env:
        dotenv_vals = _parse_dotenv(ROOT / ".env")
        for k, v in dotenv_vals.items():
            print(f"dotenv var: {k} (len={len(v)}, starts_with_sk={v.startswith('sk_')})")
        for k in ("ELEVENLABS_API_KEY", "ELEVENLABS_API", "ELVENLABS_API"):
            ev = _strip_quotes(os.environ.get(k, ""))
            if ev:
                print(f"os.environ var: {k} (len={len(ev)}, starts_with_sk={ev.startswith('sk_')})")
        return 0

    problems = validate_manifest(MANIFEST_PATH)
    if problems:
        for p in problems:
            print(f"FAIL {p}")
        return 1

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    lines: list[dict] = manifest["lines"]

    _write_runtime_vo_catalog(lines)

    api_key, key_source = _load_api_key()
    if not api_key and not args.dry_run:
        print("FAIL Missing ElevenLabs API key in .env (checked ELEVENLABS_API_KEY, ELEVENLABS_API, ELVENLABS_API).")
        return 1
    if key_source:
        print(f"Loaded ElevenLabs credential source: {key_source} (value redacted)")

    ffmpeg = _find_ffmpeg()
    voices_cfg = _resolve_voices(api_key, refresh=args.refresh_voices)
    model_id = str(voices_cfg.get("model_id", DEFAULT_MODEL_ID))
    archetypes: dict = voices_cfg["archetypes"]
    print(
        f"Model: {model_id} | Archetypes: "
        + ", ".join(f"{k}={v.get('name', '?')}" for k, v in archetypes.items())
    )

    cache = _load_cache()
    entries: dict = cache.setdefault("entries", {})

    jobs: list[dict] = []
    cached_hits = 0
    for row in lines:
        cue_id = row["id"]
        archetype = row["speaker_archetype"]
        voice_id = str(archetypes[archetype]["voice_id"])
        settings = row["voice_settings"]
        for lang in ("en", "ru"):
            if _enqueue_if_needed(jobs, entries, cue_id, lang, row[f"text_{lang}"], voice_id, model_id, settings, row[f"output_path_{lang}"]):
                cached_hits += 1

    if args.include_cast:
        cached_hits += _collect_cast_jobs(jobs, entries, archetypes, model_id)

    if args.limit > 0:
        jobs = jobs[: args.limit]

    print(f"VO status: {cached_hits} cached, {len(jobs)} pending generation.")
    if args.dry_run or not jobs:
        if args.include_cast:
            _sync_unstale_flags(entries)
        return 0

    def _run_job(job: dict) -> dict:
        orig_mp3 = ORIGINALS_DIR / job["lang"] / f"{job['id']}.mp3"
        orig_mp3.parent.mkdir(parents=True, exist_ok=True)
        mp3_bytes = _tts_download_mp3(
            api_key=api_key,
            voice_id=job["voice_id"],
            model_id=job["model_id"],
            text=job["text"],
            settings=job["settings"],
        )
        orig_mp3.write_bytes(mp3_bytes)
        _transcode_to_ogg(ffmpeg, orig_mp3, job["out_path"])
        return job

    generated = 0
    failures: list[str] = []
    workers = max(1, min(int(args.workers), 4))
    with ThreadPoolExecutor(max_workers=workers) as pool:
        future_map = {pool.submit(_run_job, job): job for job in jobs}
        for fut in as_completed(future_map):
            job = future_map[fut]
            try:
                done = fut.result()
                entries[done["cache_key"]] = {
                    "sha256": done["sha256"],
                    "voice_id": done["voice_id"],
                    "model_id": done["model_id"],
                    "output": done["out_res"],
                }
                generated += 1
                if generated % 8 == 0 or generated == len(jobs):
                    _save_cache(cache)
                print(f"[{generated}/{len(jobs)}] OK {done['id']} ({done['lang']}) -> {done['out_res']}")
            except Exception as exc:
                failures.append(f"{job['id']}:{job['lang']} -> {exc}")
                print(f"FAIL {job['id']} ({job['lang']}): {exc}")

    _save_cache(cache)
    if args.include_cast:
        _sync_unstale_flags(entries)

    if failures:
        print(f"VO generation finished with {len(failures)} error(s) ({generated} succeeded).")
        return 1

    print(f"VO GENERATION OK: {generated} generated, {cached_hits} cached.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

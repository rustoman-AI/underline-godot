"""Web-only slim export. Works on a temporary copy of the project; the repo and the desktop builds are not touched.

  python -I tools/web_slim.py [--work DIR] [--out DIR]

What the copy gets before the Web preset is exported:
  - Images: imported as lossy WebP (quality 0.8), capped at 1920 px, except sheets cut by pixel rects (NO_RESIZE).
  - Voice (assets/audio/vo): re-encoded to 32 kbps mono, same file names and formats.
  - RU voice: left out of the main pack and exported as ru_voice.pck, which sim/web_voice.gd fetches only when the
    player picks RU. Until it is mounted, RU lines show as text.
  - Files no code or data reaches (DROP): removed.
  - Backstory page voices: left out of the main pack and exported as backstory_en.pck and backstory_ru.pck, which
    sim/web_voice.gd fetches the first time a backstory page is opened. They are not part of the first download.
Output: index.html, .js, .wasm, index.pck and ru_voice.pck in --out (default build/web_slim).
"""

import argparse
import gzip
import hashlib
import os
import re
import shutil
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT") or os.path.join(REPO, ".tools", "godot", "Godot_v4.7.2-stable_win64_console.exe")
FFMPEG = os.environ.get("FFMPEG") or shutil.which("ffmpeg") or (
    "C:/Users/V/AppData/Local/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/"
    "ffmpeg-9.0.2-full_build/bin/ffmpeg.exe")

# Not copied: not part of the game, or excluded by the Web preset anyway.
SKIP_DIRS = {".git", ".tools", "build", "incoming-art", "incoming-audio", "shots", "docs", "zz_shots", "android",
             "tools", "__pycache__", "audio"}
SKIP_EXT = {".zip"}

LOSSY_QUALITY = 0.8
SIZE_LIMIT = 1920
# Cut by pixel rectangles in data or code: shrinking them would misplace every cut.
NO_RESIZE = ("assets/map/pins.webp", "assets/map/units/", "assets/figures/anim/", "assets/map/desk")

VOICE_DIR = "assets/audio/vo"
VOICE_KBPS = 32
VOICE_RATE = 24000

# No script, scene or data file names these, and no path pattern in code reaches them (checked with a search over
# sim/, ui/, data/ and project.godot, then a web run with them gone). Contact sheets are art-review boards; the
# station slabs and the fuel drums prop were replaced and never wired in.
DROP = [
    "assets/icons/anchor_contact_sheet.png",
    "assets/icons/contact_sheet_actions.png",
    "assets/icons/contact_sheet_factions.png",
    "assets/icons/contact_sheet_map.png",
    "assets/icons/contact_sheet_resources.png",
    "assets/icons/contact_sheet_rooms.png",
    "assets/icons/contact_sheet_status.png",
    "assets/station/floor_slab.png",
    "assets/station/room_shade.png",
    "assets/station/wall_pillar.png",
    "assets/props/generator/prop_generator_fuel_drums.webp",
]

BACKSTORY_DIR = "assets/audio/vo/backstory"
# Export preset name and the file it writes, for each pack fetched on demand.
PACKS = [("Web RU voice", "ru_voice.pck"), ("Web backstory EN", "backstory_en.pck"), ("Web backstory RU", "backstory_ru.pck")]

RU_VOICE = re.compile(r"_ru\.(ogg|mp3)$")


def log(msg):
    print(msg, flush=True)


def copy_project(work):
    log("copy project -> %s" % work)
    os.makedirs(work, exist_ok=True)
    args = ["robocopy", REPO, work, "/MIR", "/NFL", "/NDL", "/NJH", "/NJS", "/NP", "/XD"]
    args += [os.path.join(REPO, d) for d in SKIP_DIRS]
    # The import cache is copied once, then kept: the copy re-imports only what this script changed.
    args += [os.path.join(REPO, ".godot"), os.path.join(work, ".godot")]
    args += ["/XF"] + ["*" + e for e in SKIP_EXT]
    code = subprocess.call(args)
    if code >= 8:
        sys.exit("robocopy failed (%d)" % code)
    if not os.path.isdir(os.path.join(work, ".godot")):
        shutil.copytree(os.path.join(REPO, ".godot"), os.path.join(work, ".godot"))


def drop_unused(work):
    gone = 0
    for rel in DROP:
        for path in (os.path.join(work, rel), os.path.join(work, rel + ".import")):
            if os.path.exists(path):
                gone += os.path.getsize(path)
                os.remove(path)
    log("dropped %d unused files, %.1f MB" % (len(DROP), gone / 2**20))


def slim_textures(work):
    count = 0
    for dirpath, _dirs, files in os.walk(os.path.join(work, "assets")):
        for name in files:
            if not name.endswith((".png.import", ".webp.import", ".jpg.import")):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, work).replace(os.sep, "/")[: -len(".import")]
            text = open(path, encoding="utf-8").read()
            if 'importer="texture"' not in text:
                continue
            text = re.sub(r"(?m)^compress/mode=\d+$", "compress/mode=1", text)
            text = re.sub(r"(?m)^compress/lossy_quality=[\d.]+$", "compress/lossy_quality=%s" % LOSSY_QUALITY, text)
            if not rel.startswith(NO_RESIZE):
                text = re.sub(r"(?m)^process/size_limit=\d+$", "process/size_limit=%d" % SIZE_LIMIT, text)
            open(path, "w", encoding="utf-8", newline="\n").write(text)
            count += 1
    log("textures set to lossy q%.0f, max %d px: %d" % (LOSSY_QUALITY * 100, SIZE_LIMIT, count))


def slim_voice(work, cache):
    os.makedirs(cache, exist_ok=True)
    before = after = n = 0
    for dirpath, _dirs, files in os.walk(os.path.join(work, VOICE_DIR)):
        if "_originals" in dirpath:
            continue
        for name in files:
            if not name.endswith((".ogg", ".mp3")):
                continue
            path = os.path.join(dirpath, name)
            data = open(path, "rb").read()
            key = hashlib.sha1(data).hexdigest() + "_%d%s" % (VOICE_KBPS, os.path.splitext(name)[1])
            cached = os.path.join(cache, key)
            if not os.path.exists(cached):
                codec = ["-c:a", "libvorbis"] if name.endswith(".ogg") else ["-c:a", "libmp3lame"]
                tmp = cached + ".part" + os.path.splitext(name)[1]
                subprocess.check_call([FFMPEG, "-v", "error", "-y", "-i", path, "-map_metadata", "-1", "-ac", "1",
                                       "-ar", str(VOICE_RATE)] + codec + ["-b:a", "%dk" % VOICE_KBPS, tmp])
                os.replace(tmp, cached)
            before += len(data)
            after += os.path.getsize(cached)
            shutil.copyfile(cached, path)
            n += 1
    log("voice at %d kbps: %d files, %.1f MB -> %.1f MB" % (VOICE_KBPS, n, before / 2**20, after / 2**20))


def ru_voice_files(work):
    out = []
    for dirpath, _dirs, files in os.walk(os.path.join(work, VOICE_DIR)):
        if "_originals" in dirpath:
            continue
        for name in files:
            rel = os.path.relpath(os.path.join(dirpath, name), work).replace(os.sep, "/")
            if RU_VOICE.search(name) and not rel.startswith(BACKSTORY_DIR + "/"):
                out.append("res://" + rel)
    return sorted(out)


def backstory_files(work, lang):
    out = []
    for name in sorted(os.listdir(os.path.join(work, BACKSTORY_DIR))):
        if name.endswith(("_%s.mp3" % lang, "_%s.ogg" % lang)):
            out.append("res://%s/%s" % (BACKSTORY_DIR, name))
    return out


def write_presets(work, packs):
    path = os.path.join(work, "export_presets.cfg")
    text = open(path, encoding="utf-8").read()
    m = re.search(r'\[preset\.(\d+)\]\n\nname="Web"\n.*?(?=\n\[preset\.\d+\]\n|\Z)', text, re.S)
    if not m:
        sys.exit("no Web preset in export_presets.cfg")
    block = m.group(0)
    # The main pack leaves out every RU line and every backstory reading; each pack below carries its own set.
    left_out = "%s/*_ru.ogg, %s/*_ru.mp3, %s/*" % (VOICE_DIR, VOICE_DIR, BACKSTORY_DIR)
    web = re.sub(r'(?m)^exclude_filter="(.*)"$', lambda x: 'exclude_filter="%s, %s"' % (x.group(1), left_out), block, count=1)
    text = text.replace(block, web)
    for name, files_list in packs:
        last = max(int(x) for x in re.findall(r"\[preset\.(\d+)\]", text))
        pack = block.replace("[preset.%s]" % m.group(1), "[preset.%d]" % (last + 1), 1)
        pack = pack.replace("[preset.%s.options]" % m.group(1), "[preset.%d.options]" % (last + 1), 1)
        pack = pack.replace('name="Web"', 'name="%s"' % name, 1)
        pack = re.sub(r'(?m)^export_filter=".*"$', 'export_filter="resources"', pack, count=1)
        files = ", ".join('"%s"' % f for f in files_list)
        pack = re.sub(r'(?m)^(export_filter="resources")$', r'\1\nexport_files=PackedStringArray(%s)' % files.replace("\\", "\\\\"), pack, count=1)
        text = text.rstrip("\n") + "\n\n" + pack + "\n"
        log("presets: '%s' packs %d files" % (name, len(files_list)))
    open(path, "w", encoding="utf-8", newline="\n").write(text)


def godot(work, *args, timeout=3600):
    # The real APPDATA: export templates live there.
    proc = subprocess.run([GODOT, "--headless", "--path", work] + list(args), capture_output=True, text=True,
                          encoding="utf-8", errors="replace", timeout=timeout)
    return proc.returncode, proc.stdout + proc.stderr


def export(work, out):
    # Empty the folder rather than remove it: a local server may be serving from it.
    os.makedirs(out, exist_ok=True)
    for name in os.listdir(out):
        path = os.path.join(out, name)
        shutil.rmtree(path) if os.path.isdir(path) else os.remove(path)
    log("import (re-encodes changed textures and audio)")
    code, text = godot(work, "--import")
    if code != 0:
        print(text[-4000:])
        sys.exit("import failed")
    log("export Web")
    code, text = godot(work, "--export-release", "Web", os.path.join(out, "index.html"))
    if code != 0 or not os.path.exists(os.path.join(out, "index.pck")):
        print(text[-4000:])
        sys.exit("Web export failed")
    for preset, pack_name in PACKS:
        log("export %s" % pack_name)
        code, text = godot(work, "--export-pack", preset, os.path.join(out, pack_name))
        if code != 0 or not os.path.exists(os.path.join(out, pack_name)):
            print(text[-4000:])
            sys.exit("%s export failed" % pack_name)


# The stock shell shows a thin bar on grey and then a black screen while the engine opens the first scene.
# This overlay keeps the title art up until the game says it has drawn (window.ulReady, ui/station.gd).
LOAD_ART = "assets/hubs/hub_coney_island.webp"
LOAD_LOGO = "assets/ui/title_logo.png"
LOAD_HTML = """<style>
#ul-load { position: fixed; inset: 0; z-index: 10; background: #100c08 url(title_bg.jpg) center / cover no-repeat;
  display: flex; flex-direction: column; justify-content: flex-end; align-items: center; padding-bottom: 9vh; }
#ul-load img { width: min(56vw, 560px); margin-bottom: auto; margin-top: 12vh; }
#ul-load .bar { width: min(52vw, 520px); height: 12px; border: 1px solid #b89a6a; background: rgba(10,8,5,0.8); }
#ul-load .fill { width: 0; height: 100%; background: #e2a63a; transition: width 0.3s; }
#ul-load .label { font: 20px 'Courier New', monospace; color: #f4efe4; margin-top: 12px; text-shadow: 0 0 6px #000, 0 0 3px #000; }
</style>
<div id="ul-load"><img src="title_logo.png" alt="Underline"><div class="bar"><div class="fill" id="ul-fill"></div></div><div class="label" id="ul-label">Loading...</div></div>
<script>
(function () {
  if ((navigator.language || '').toLowerCase().indexOf('ru') === 0) { document.getElementById('ul-label').textContent = 'Загрузка...'; }
  // Download is the first nine tenths of the bar; opening the game is the rest.
  window.ulProgress = function (current, total) {
    var fill = document.getElementById('ul-fill');
    if (fill && total > 0) { fill.style.width = (90 * current / total).toFixed(1) + '%'; }
  };
  window.ulReady = function () { var el = document.getElementById('ul-load'); if (el) { el.remove(); } };
}());
</script>
"""


def loading_screen(work, out):
    log("loading screen")
    subprocess.run([FFMPEG, "-v", "error", "-y", "-i", os.path.join(work, LOAD_ART), "-vf", "scale=1280:-2",
                    "-q:v", "5", os.path.join(out, "title_bg.jpg")], check=True)
    shutil.copyfile(os.path.join(REPO, LOAD_LOGO), os.path.join(out, "title_logo.png"))
    path = os.path.join(out, "index.html")
    html = open(path, encoding="utf-8").read()
    for old, new in (
            ('<canvas id="canvas">', LOAD_HTML + '<canvas id="canvas">'),
            ("'onProgress': function (current, total) {", "'onProgress': function (current, total) {\n\t\t\t\twindow.ulProgress(current, total);"),
            ("}).then(() => {\n\t\t\tsetStatusMode('hidden');", "}).then(() => {\n\t\t\twindow.ulProgress(95, 90);\n\t\t\tsetTimeout(window.ulReady, 60000);\n\t\t\tsetStatusMode('hidden');"),
            ("function displayFailureNotice(err) {", "function displayFailureNotice(err) {\n\t\twindow.ulReady();")):
        if html.count(old) != 1:
            sys.exit("loading screen: the HTML shell changed, cannot find %r" % old)
        html = html.replace(old, new)
    open(path, "w", encoding="utf-8", newline="\n").write(html)


def report(out):
    log("\n%-28s %10s %10s" % ("file", "MB", "gzip MB"))
    total = {"en": 0.0, "ru": 0.0}
    for name in sorted(os.listdir(out)):
        path = os.path.join(out, name)
        raw = os.path.getsize(path)
        gz = len(gzip.compress(open(path, "rb").read(), 6)) if name.endswith((".wasm", ".js", ".html", ".pck")) else raw
        log("%-28s %10.1f %10.1f" % (name, raw / 2**20, gz / 2**20))
        if name == "ru_voice.pck" or name == "backstory_ru.pck":
            total["ru"] += gz / 2**20 if name == "ru_voice.pck" else 0.0
        elif name == "backstory_en.pck":
            pass
        else:
            total["en"] += gz / 2**20
            total["ru"] += gz / 2**20
    log("first download, EN player: %.1f MB; RU player: %.1f MB (gzip over the wire); backstory packs load on first use" % (total["en"], total["ru"]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--work", default=os.path.join(os.environ.get("TEMP", "/tmp"), "underline_web_slim", "project"))
    ap.add_argument("--out", default=os.path.join(REPO, "build", "web_slim"))
    ap.add_argument("--report-only", action="store_true")
    a = ap.parse_args()
    if not a.report_only:
        copy_project(a.work)
        drop_unused(a.work)
        slim_textures(a.work)
        slim_voice(a.work, os.path.join(os.path.dirname(a.work), "voice_cache"))
        write_presets(a.work, [("Web RU voice", ru_voice_files(a.work)), ("Web backstory EN", backstory_files(a.work, "en")), ("Web backstory RU", backstory_files(a.work, "ru"))])
        export(a.work, a.out)
        loading_screen(a.work, a.out)
    report(a.out)


if __name__ == "__main__":
    main()

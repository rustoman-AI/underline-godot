class_name Settings
extends RefCounted

## Player preferences in user://settings.cfg. Window, audio, language, motion.

## Tests point this at a scratch file so they never touch the player's settings.
static var path := "user://settings.cfg"
const DRIP_MODES := ["off", "rare", "often", "steady"]
## Cable radio: off; one item a week; or live, a short item every minute or so while the radio room is staffed.
const RADIO_MODES := ["off", "weekly", "live"]

static var master := 0.85
static var music := 0.55
static var music_on := true
static var sfx := 0.8
static var radio := 0.8
static var drips := "rare"
static var room_sounds := true
## No hover ticks or drips, and room loops only while a room panel is open.
static var quiet_cues := false
static var radio_mode := "live"
static var language := ""
static var fullscreen := false
static var ui_scale := 1.0
## Auto scale follows the window height; a manual pick in Settings turns it off.
static var ui_scale_auto := true
static var reduce_motion := false
## Screen shake for the permanent-loss beat. Old files without the key load as on.
static var shake := true
static var people_free_only := false
static var skip_prologue := false
## Pressure and emergencies (fun upgrade) for new games. Old files without the key load as on.
static var fun_mode := true
## Playtest log: "" until the player answers the consent card, then "yes" or "no".
static var log_consent := ""
static var howto_hidden := false
## The intro (ui/intro/teaser.tscn) plays once, on the first launch.
static var intro_seen := false
## First-run hints: on by default; ids of the ones already dismissed, kept with the player, not the save.
static var hints_on := true
static var hints_seen: Array = []
static var loaded := false
static var resume := false
static var reopen := ""


static func load_file() -> void:
	if loaded:
		return
	loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	master = clampf(float(cfg.get_value("audio", "master", master)), 0.0, 1.0)
	music = clampf(float(cfg.get_value("audio", "music", music)), 0.0, 1.0)
	music_on = bool(cfg.get_value("audio", "music_on", music_on))
	sfx = clampf(float(cfg.get_value("audio", "sfx", sfx)), 0.0, 1.0)
	radio = clampf(float(cfg.get_value("audio", "radio", radio)), 0.0, 1.0)
	drips = str(cfg.get_value("audio", "drips", drips))
	if not DRIP_MODES.has(drips):
		drips = "rare"
	room_sounds = bool(cfg.get_value("audio", "room_sounds", room_sounds))
	quiet_cues = bool(cfg.get_value("audio", "quiet_cues", quiet_cues))
	# Files from before the mode key only said on or off; on now means live.
	var radio_was_on := bool(cfg.get_value("radio", "on", true))
	radio_mode = str(cfg.get_value("radio", "mode", "live" if radio_was_on else "off"))
	if not RADIO_MODES.has(radio_mode):
		radio_mode = "live"
	language = str(cfg.get_value("game", "language", ""))
	fullscreen = bool(cfg.get_value("game", "fullscreen", false))
	ui_scale = clampf(float(cfg.get_value("game", "ui_scale", 1.0)), 0.75, 1.5)
	## Files written before Auto existed always held ui_scale; only a value other than the old 100% default was a pick.
	var mode := str(cfg.get_value("game", "ui_scale_mode", "auto" if absf(ui_scale - 1.0) < 0.01 else "manual"))
	ui_scale_auto = mode != "manual"
	reduce_motion = bool(cfg.get_value("game", "reduce_motion", false))
	shake = bool(cfg.get_value("game", "shake", true))
	people_free_only = bool(cfg.get_value("game", "people_free_only", false))
	skip_prologue = bool(cfg.get_value("game", "skip_prologue", false))
	fun_mode = bool(cfg.get_value("game", "fun_mode", true))
	log_consent = str(cfg.get_value("playtest", "log", ""))
	if log_consent != "yes" and log_consent != "no":
		log_consent = ""
	howto_hidden = bool(cfg.get_value("playtest", "howto_hidden", false))
	intro_seen = bool(cfg.get_value("playtest", "intro_seen", false))
	hints_on = bool(cfg.get_value("hints", "on", true))
	hints_seen = []
	var seen = cfg.get_value("hints", "seen", [])
	if seen is Array or seen is PackedStringArray:
		for id in seen:
			hints_seen.append(str(id))


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("audio", "radio", radio)
	cfg.set_value("audio", "drips", drips)
	cfg.set_value("audio", "room_sounds", room_sounds)
	cfg.set_value("audio", "quiet_cues", quiet_cues)
	cfg.set_value("radio", "mode", radio_mode)
	cfg.set_value("radio", "on", radio_mode != "off")
	cfg.set_value("game", "language", language)
	cfg.set_value("game", "fullscreen", fullscreen)
	cfg.set_value("game", "ui_scale", ui_scale)
	cfg.set_value("game", "ui_scale_mode", "auto" if ui_scale_auto else "manual")
	cfg.set_value("game", "reduce_motion", reduce_motion)
	cfg.set_value("game", "shake", shake)
	cfg.set_value("game", "people_free_only", people_free_only)
	cfg.set_value("game", "skip_prologue", skip_prologue)
	cfg.set_value("game", "fun_mode", fun_mode)
	cfg.set_value("playtest", "log", log_consent)
	cfg.set_value("playtest", "howto_hidden", howto_hidden)
	cfg.set_value("playtest", "intro_seen", intro_seen)
	cfg.set_value("hints", "on", hints_on)
	cfg.set_value("hints", "seen", hints_seen.duplicate())
	cfg.save(path)


static func reduced() -> bool:
	load_file()
	return reduce_motion


## Shake is off while Reduce motion is on. The settings row itself lands with the loss beat.
static func shaking() -> bool:
	load_file()
	return shake and not reduce_motion


static func apply_display(win: Window, picked: bool = false) -> void:
	load_file()
	if OS.has_feature("web"):
		# The browser page owns the canvas size: setting it here leaves the game drawn in a corner with input off.
		# Fullscreen needs a click in the browser, so only the Settings button (picked) may enter it.
		if fullscreen and picked:
			win.mode = Window.MODE_FULLSCREEN
		elif not fullscreen and win.mode == Window.MODE_FULLSCREEN:
			win.mode = Window.MODE_WINDOWED
		apply_scale(win)
		return
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		win.size = Vector2i(1280, 720)
	apply_scale(win)


static func auto_scale(height: int) -> float:
	return snappedf(clampf(float(height) / 1080.0, 0.9, 1.6), 0.05)


static func scale_for(height: int) -> float:
	load_file()
	return auto_scale(height) if ui_scale_auto else ui_scale


## The base size follows the window, so the factor is the size on screen: 1.35 means 35% larger than 1:1 pixels.
static func apply_scale(win: Window) -> void:
	var scale := scale_for(win.size.y)
	var plain := absf(scale - 1.0) < 0.01
	var mode := Window.CONTENT_SCALE_MODE_DISABLED if plain else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if absf(win.content_scale_factor - scale) < 0.001 and win.content_scale_mode == mode and (plain or win.content_scale_size == win.size):
		return
	win.content_scale_factor = scale
	if plain:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	else:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = win.size

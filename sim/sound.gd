class_name Sound
extends RefCounted

## Short cues on the SFX bus; a cue with several files picks one at random. Looping beds play only when
## the files exist.

const CUES := {
	"click": ["res://assets/audio/click_01.ogg", "res://assets/audio/click_02.ogg", "res://assets/audio/click_03.ogg"],
	"hover": "res://assets/audio/hover.ogg",
	"confirm": "res://assets/audio/confirm.ogg",
	"error": "res://assets/audio/error.ogg",
	"end_turn": "res://assets/audio/end_turn.ogg",
	"build_done": "res://assets/audio/build_done.ogg",
	"upgrade": "res://assets/audio/upgrade.ogg",
	"dig": "res://assets/audio/dig.ogg",
	"card_open": ["res://assets/audio/card_open.ogg", "res://assets/audio/card_open_02.ogg", "res://assets/audio/card_open_03.ogg"],
	"new_week": "res://assets/audio/new_week.ogg",
	"audience_open": "res://assets/audio/audience_open.ogg",
	"dossier_open": "res://assets/audio/paper.ogg",
	"dossier_tab": "res://assets/audio/dossier_tab.ogg",
	"map_click": "res://assets/audio/pin.ogg",
	"stamp": "res://assets/audio/stamp.ogg",
	"route_open": "res://assets/audio/route_open.ogg",
	"train_pass": "res://assets/audio/train_pass.ogg",
	"event_open": "res://assets/audio/event_open.ogg",
	"emergency": "res://assets/audio/emergency.ogg",
	"event_danger": "res://assets/audio/event_danger.ogg",
	"event_politics": "res://assets/audio/event_politics.ogg",
	"event_neighbor": "res://assets/audio/event_neighbor.ogg",
	"event_good": "res://assets/audio/event_good.ogg",
	"achievement": "res://assets/audio/achievement.ogg",
}
const AMBIENT := "res://assets/audio/ambient.ogg"
const MENU_TONE := "res://assets/audio/menu_tone.ogg"
const DRIP := "res://assets/audio/drip.ogg"
const RADIO_CUE := "res://assets/audio/radio.ogg"
const ROOM_DIR := "res://assets/audio/rooms"
## Crowd murmur over the room loop, three densities: assets/audio/walla/<type>_<1..3>.ogg.
## Each entry is the head count at which level 2 and level 3 start.
const WALLA_DIR := "res://assets/audio/walla"
const WALLA_STEPS := {"meeting_hall": [2, 3], "platform": [4, 9]}
const WALLA_DB := -3.0
# Seconds between drips for each Settings.drips mode.
## "steady" is a fixed beat: one drop every DRIP_STEADY seconds.
const DRIP_STEADY := 40.0
const DRIP_GAPS := {"rare": Vector2(45.0, 100.0), "often": Vector2(12.0, 30.0), "steady": Vector2(DRIP_STEADY, DRIP_STEADY)}
## drip.ogg is 12 s of drops at most 1.5 s apart: each drip plays a slice from a random point.
const DRIP_HOLD := 1.3
const DRIP_FADE := 0.3
## radio.ogg is 10 s of static: the burst before a radio voice keeps the old 0.7 s length.
const RADIO_HOLD := 0.5
const RADIO_FADE := 0.2
## Room loops are -23 LUFS files: open plays them near -28 LUFS, 8 LU under the -20 LUFS voices.
const ROOM_DB_HOVER := -15.0
const ROOM_DB_OPEN := -5.0
const HOVER_DB := -9.0
const SILENT_DB := -60.0
## The click files run 479 ms; each is played 6 dB down and faded out so it is over by 78 ms.
const CLICK_DB := -6.0
const CLICK_HOLD := 0.06
const CLICK_FADE := 0.018
## Seconds skipped at the start of a file whose first hit comes late, and per-file trims that keep the
## cut click variants level with each other.
const FILE_START := {"click_03": 0.135, "dig": 0.5}
const FILE_DB := {"click_01": 3.0, "click_02": -2.5, "new_week": -6.0}
## A press that also starts an action cue (confirm, end_turn, card_open...) plays only that cue.
const PAIR_MS := 80
## Cues that land while end_turn swells wait for its impact, then follow one another QUEUE_STEP_MS apart.
const AFTER_END_TURN := ["build_done", "card_open", "event_open", "event_danger", "event_politics", "event_neighbor", "event_good", "new_week", "audience_open"]
const END_TURN_MS := 1250
const QUEUE_STEP_MS := 700
## Per-room trim on top of the open/hover level, and seconds open before the loop fades away.
const ROOM_TRIM := {"hydroponics": -10.0}
const ROOM_FADE_AFTER := {"hydroponics": 1.4}
const CUE_CUT := {
	"end_turn": [-9.0, 0.45, 0.18],
	"dossier_tab": [-10.0, 0.2, 0.08],
}
const ROOM_FADE_OUT := 1.5

static var host: Node
static var players := {}
static var ambient: AudioStreamPlayer
static var drone: AudioStreamPlayer
static var drip: AudioStreamPlayer
static var drip_timer: Timer
static var room_player: AudioStreamPlayer
static var walla_player: AudioStreamPlayer
static var walla_tween: Tween
static var walla_now := ""
static var room_tween: Tween
static var room_now := ""
static var room_open_now := false
static var room_streams := {}
static var radio_cue: AudioStreamPlayer
static var voice: AudioStreamPlayer
static var voice_timer: Timer
static var voice_tail: AudioStreamPlayer
static var voice_tween: Tween
static var last_ms := {}
static var click_tween: Tween
static var drip_tween: Tween
static var radio_tween: Tween
static var variants := {}
static var queue_ms := 0
static var queued := {}
static var rng := RandomNumberGenerator.new()
## Set by stop_all: queued cues (end-turn timers) and new cues stay silent until the next boot.
static var halted := false
const DRAIN_MS := 4000


static func boot(tree_host: Node) -> void:
	halted = false
	if host != null and is_instance_valid(host):
		apply_buses()
		return
	host = tree_host
	rng.randomize()
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("Radio")
	_ensure_bus("Voice", "SFX")
	apply_buses()
	for cue in CUES:
		var files: Array = []
		for path in cue_files(cue):
			var stream := _stream(path)
			if stream != null:
				files.append({"stream": stream, "name": path.get_file().get_basename()})
		if files.is_empty():
			continue
		var player := AudioStreamPlayer.new()
		player.stream = files[0].stream
		player.bus = "SFX"
		player.name = "Sfx" + str(cue)
		if cue == "hover":
			player.volume_db = HOVER_DB
		host.add_child(player)
		players[cue] = player
		variants[cue] = files
	ambient = _loop_player(AMBIENT, "Ambient")
	drone = _loop_player(MENU_TONE, "MenuTone")
	drip = _one_shot(DRIP, "Drip", "Music")
	radio_cue = _one_shot(RADIO_CUE, "RadioCue", "Radio")
	room_player = AudioStreamPlayer.new()
	room_player.bus = "Music"
	room_player.name = "Room"
	room_player.volume_db = SILENT_DB
	host.add_child(room_player)
	walla_player = AudioStreamPlayer.new()
	walla_player.bus = "Music"
	walla_player.name = "Walla"
	walla_player.volume_db = SILENT_DB
	host.add_child(walla_player)
	voice = AudioStreamPlayer.new()
	voice.bus = "Radio"
	voice.name = "Voice"
	host.add_child(voice)
	voice_timer = Timer.new()
	voice_timer.one_shot = true
	voice_timer.name = "VoiceTimer"
	voice_timer.timeout.connect(func() -> void:
		if voice.stream != null:
			voice.play())
	host.add_child(voice_timer)
	voice_tail = AudioStreamPlayer.new()
	voice_tail.name = "VoiceTail"
	host.add_child(voice_tail)
	drip_timer = Timer.new()
	drip_timer.one_shot = true
	drip_timer.name = "DripTimer"
	drip_timer.timeout.connect(_drip_due)
	host.add_child(drip_timer)


## Stops every player, timer, tween and queued cue, then gives the audio thread time to drop the playbacks.
## Call right before a check quits: AudioStreamPlayer.stop() takes effect on the next mix, and a playback still
## held at process exit is reported as leaked instances and "resources still in use" (check_click_through flake).
static func stop_all() -> void:
	halted = true
	queued.clear()
	queue_ms = 0
	for tween in [click_tween, drip_tween, radio_tween, room_tween, walla_tween, voice_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	for timer in [voice_timer, drip_timer]:
		if timer != null and is_instance_valid(timer):
			timer.stop()
	var all: Array = players.values()
	all.append_array([ambient, drone, drip, room_player, walla_player, radio_cue, voice, voice_tail])
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		# The score and any other player in the tree (a check may quit with the station still up).
		all.append_array(tree.root.find_children("*", "AudioStreamPlayer", true, false))
	for player in all:
		if player != null and is_instance_valid(player):
			(player as AudioStreamPlayer).stop()


## For checks: stops everything, then waits until the engine has freed every stopped playback, so a quit
## right after leaks nothing. The audio thread lets go of a stopped playback on a later mix and the main
## loop frees it on the frame after that; on a busy machine that takes far more than a fixed few frames.
## So a silent sentinel is played and stopped last and its playback is watched until it is freed: playbacks
## are dropped in order, so everything stopped before it is gone too. Gives up after DRAIN_MS.
static func drain() -> void:
	stop_all()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not tree.root.is_inside_tree():
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var silence := PackedByteArray()
	silence.resize(22050 * 2)
	wav.data = silence
	var sentinel := AudioStreamPlayer.new()
	sentinel.stream = wav
	sentinel.volume_db = -80.0
	tree.root.add_child(sentinel)
	sentinel.play()
	var watch: WeakRef = null
	if sentinel.has_stream_playback():
		var playback := sentinel.get_stream_playback()
		watch = weakref(playback)
		playback = null
	sentinel.stop()
	tree.root.remove_child(sentinel)
	sentinel.free()
	wav = null
	var started := Time.get_ticks_msec()
	while watch != null and watch.get_ref() != null and Time.get_ticks_msec() - started < DRAIN_MS:
		await tree.process_frame
	await tree.process_frame


## Every file a cue may play.
## Every cue event_cue can return.
const CATEGORY_CUES := ["event_danger", "event_politics", "event_neighbor", "event_good", "event_open"]


## The stinger for an event's "category" field (docs/sfx/event_categories.md). General events, and any
## without the field, keep the plain event_open.
static func event_cue(ev: Dictionary) -> String:
	var cue := "event_" + str(ev.get("category", ""))
	return cue if CUES.has(cue) else "event_open"


## The sound of an order going through: its own where the map or the desk has one, else the plain confirm.
const ORDER_CUES := {"dig": "dig", "law": "stamp", "repeal": "stamp", "law_trade": "stamp", "audience": "stamp", "trade": "route_open", "supply": "train_pass", "recall": "train_pass"}


static func order_cue(kind: String) -> String:
	return str(ORDER_CUES.get(kind, "confirm"))


static func cue_files(cue: String) -> PackedStringArray:
	var entry = CUES.get(cue, [])
	return PackedStringArray(entry) if entry is Array else PackedStringArray([str(entry)])


static func play(cue: String) -> void:
	if halted or cue == "" or not players.has(cue):
		return
	if cue == "hover" and Settings.quiet_cues:
		return
	var now := Time.get_ticks_msec()
	if cue in AFTER_END_TURN and now < queue_ms and host != null and host.is_inside_tree():
		if queued.has(cue):
			return
		queued[cue] = true
		var wait := float(queue_ms - now) / 1000.0
		queue_ms += QUEUE_STEP_MS
		host.get_tree().create_timer(wait).timeout.connect(_play_now.bind(cue))
		return
	var gap := 160 if cue == "hover" else 35
	if now - int(last_ms.get(cue, 0)) < gap:
		return
	if cue == "click" and now - int(last_ms.get("action", -PAIR_MS)) < PAIR_MS:
		return
	if cue == "end_turn":
		queue_ms = now + END_TURN_MS
	_play_now(cue)


static func _play_now(cue: String) -> void:
	queued.erase(cue)
	if halted or not players.has(cue) or not is_instance_valid(players[cue]):
		return
	var now := Time.get_ticks_msec()
	if cue != "click" and cue != "hover":
		last_ms["action"] = now
		if now - int(last_ms.get("click", -PAIR_MS)) < PAIR_MS and players.has("click"):
			(players["click"] as AudioStreamPlayer).stop()
	last_ms[cue] = now
	var player: AudioStreamPlayer = players[cue]
	var files: Array = variants[cue]
	var pick: Dictionary = files[rng.randi_range(0, files.size() - 1)]
	player.stream = pick.stream
	var trim := float(FILE_DB.get(pick.name, 0.0))
	var start := float(FILE_START.get(pick.name, 0.0))
	if cue == "click":
		_play_click(player, trim, start)
		return
	if CUE_CUT.has(cue):
		var cut: Array = CUE_CUT[cue]
		_slice(player, start, float(cut[0]) + trim, float(cut[1]), float(cut[2]))
		return
	if cue != "hover":
		player.volume_db = trim
	player.play(start)


static func _play_click(player: AudioStreamPlayer, trim: float, start: float) -> void:
	if click_tween != null and click_tween.is_valid():
		click_tween.kill()
	player.volume_db = CLICK_DB + trim
	player.play(start)
	if host == null or not host.is_inside_tree():
		return
	click_tween = host.create_tween()
	click_tween.tween_interval(CLICK_HOLD)
	click_tween.tween_property(player, "volume_db", SILENT_DB, CLICK_FADE)
	click_tween.tween_callback(player.stop)


## Plays `seconds` of `player` from `start` at `db`, then fades it out over `fade`.
static func _slice(player: AudioStreamPlayer, start: float, db: float, seconds: float, fade: float) -> Tween:
	player.volume_db = db
	player.play(start)
	if host == null or not host.is_inside_tree():
		return null
	var tween := host.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(player, "volume_db", SILENT_DB, fade)
	tween.tween_callback(player.stop)
	return tween


static func bed(which: String) -> void:
	_set_loop(ambient, which == "station")
	_set_loop(drone, which == "hub")
	if which == "station":
		schedule_drip()
	else:
		if drip_timer != null:
			drip_timer.stop()
		room("", false)


static func has_ambient() -> bool:
	return ambient != null


static func has_drone() -> bool:
	return drone != null


## Restarts the drip clock after a settings change or a bed switch.
static func schedule_drip() -> void:
	if drip_timer == null or drip == null:
		return
	drip_timer.stop()
	Settings.load_file()
	if Settings.quiet_cues or not DRIP_GAPS.has(Settings.drips) or ambient == null or not ambient.playing:
		return
	var gap: Vector2 = DRIP_GAPS[Settings.drips]
	drip_timer.start(rng.randf_range(gap.x, gap.y))


static func _drip_due() -> void:
	if ambient == null or not ambient.playing:
		return
	drip.pitch_scale = rng.randf_range(0.75, 1.3)
	if drip_tween != null and drip_tween.is_valid():
		drip_tween.kill()
	var room_left := maxf(drip.stream.get_length() - DRIP_HOLD - DRIP_FADE, 0.0)
	drip_tween = _slice(drip, rng.randf_range(0.0, room_left), rng.randf_range(-24.0, -16.0), DRIP_HOLD, DRIP_FADE)
	schedule_drip()


## Fades the room loop for `type` in, or out when `type` is empty.
static func room(type: String, open: bool, people := 0) -> void:
	if room_player == null:
		return
	Settings.load_file()
	if not Settings.room_sounds or (Settings.quiet_cues and not open):
		type = ""
	_walla(type, open, people)
	var stream := _room_stream(type)
	if stream == null:
		type = ""
	if type == "" and room_now == "" and not room_player.playing:
		return
	# Repeated close/hover events must not replace an active fade with an empty tween.
	if type == "" and room_now == "":
		if room_tween != null and room_tween.is_valid():
			return
		room_player.stop()
		room_player.stream = null
		return
	if type != "" and type == room_now and open == room_open_now and room_player.playing:
		return
	room_open_now = open
	var target := SILENT_DB
	if type != "":
		target = (ROOM_DB_OPEN if open else ROOM_DB_HOVER) + float(ROOM_TRIM.get(type, 0.0))
	if room_tween != null and room_tween.is_valid():
		room_tween.kill()
	room_tween = host.create_tween()
	if type != room_now:
		if room_player.playing:
			var out := 0.7 if type == "" else 0.3
			room_tween.tween_property(room_player, "volume_db", SILENT_DB, out).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		room_tween.tween_callback(_swap_room.bind(type, stream))
	room_now = type
	if type != "":
		room_tween.tween_property(room_player, "volume_db", target, 0.45)
		if open and ROOM_FADE_AFTER.has(type):
			room_tween.tween_interval(float(ROOM_FADE_AFTER[type]))
			room_tween.tween_property(room_player, "volume_db", SILENT_DB, ROOM_FADE_OUT)


## 0 when the room has no crowd or nobody is in it, else 1..3.
static func walla_level(type: String, people: int) -> int:
	if not WALLA_STEPS.has(type) or people <= 0:
		return 0
	var steps: Array = WALLA_STEPS[type]
	return 3 if people >= int(steps[1]) else (2 if people >= int(steps[0]) else 1)


static func _walla(type: String, open: bool, people: int) -> void:
	if walla_player == null:
		return
	var level := walla_level(type, people)
	var path := "%s/%s_%d.ogg" % [WALLA_DIR, type, level] if level > 0 else ""
	var stream: AudioStream = null
	if path != "":
		stream = _stream(path)
		if stream == null:
			path = ""
	if path == "" and walla_now == "" and not walla_player.playing:
		return
	if walla_tween != null and walla_tween.is_valid():
		walla_tween.kill()
	walla_tween = host.create_tween()
	if path == "":
		walla_now = ""
		walla_tween.tween_property(walla_player, "volume_db", SILENT_DB, 0.7)
		walla_tween.tween_callback(walla_player.stop)
		return
	if path != walla_now or not walla_player.playing:
		walla_now = path
		walla_player.stop()
		walla_player.stream = stream
		if "loop" in stream:
			stream.set("loop", true)
		walla_player.volume_db = SILENT_DB
		walla_player.play(rng.randf_range(0.0, 6.0))
	var target := (ROOM_DB_OPEN if open else ROOM_DB_HOVER) + WALLA_DB
	walla_tween.tween_property(walla_player, "volume_db", target, 0.45)


static func _swap_room(type: String, stream: AudioStream) -> void:
	room_player.stop()
	if type == "" or stream == null:
		return
	room_player.stream = stream
	room_player.volume_db = SILENT_DB
	room_player.play(rng.randf_range(0.0, 6.0))


static func _room_stream(type: String) -> AudioStream:
	if type == "":
		return null
	if room_streams.has(type):
		return room_streams[type]
	var path := "%s/%s.ogg" % [ROOM_DIR, type]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = ResourceLoader.load(path) as AudioStream
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
	room_streams[type] = stream
	return stream


## Static burst that opens a radio item. Returns its length so a voice can start under its tail.
static func radio_static() -> float:
	if radio_cue == null:
		return 0.0
	if radio_tween != null and radio_tween.is_valid():
		radio_tween.kill()
	var room_left := maxf(radio_cue.stream.get_length() - RADIO_HOLD - RADIO_FADE, 0.0)
	radio_tween = _slice(radio_cue, rng.randf_range(0.0, room_left), 0.0, RADIO_HOLD, RADIO_FADE)
	return minf(radio_cue.stream.get_length(), RADIO_HOLD + RADIO_FADE)


## Plays a voice file on `bus` after `delay` seconds. Returns the line length, or 0 when nothing plays.
static func voice_play(voice_path: String, bus: String, delay := 0.0) -> float:
	if voice == null or voice_path == "" or not ResourceLoader.exists(voice_path):
		return 0.0
	var stream := ResourceLoader.load(voice_path) as AudioStream
	if stream == null:
		return 0.0
	voice_fade(0.25)
	voice.stream = stream
	voice.bus = bus
	if delay > 0.0:
		voice_timer.start(delay)
	else:
		voice.play()
	return stream.get_length()


static func voice_stop() -> void:
	if voice == null:
		return
	voice_timer.stop()
	voice.stop()
	voice.stream = null


## Lets the current line die away over `seconds` on a tail player, so the main voice is free at once.
static func voice_fade(seconds: float) -> void:
	if voice == null:
		return
	if voice.playing and voice_tail != null:
		if voice_tween != null and voice_tween.is_valid():
			voice_tween.kill()
		voice_tail.stream = voice.stream
		voice_tail.bus = voice.bus
		voice_tail.volume_db = 0.0
		voice_tail.play(voice.get_playback_position())
		voice_tween = host.create_tween()
		voice_tween.tween_property(voice_tail, "volume_db", SILENT_DB, seconds)
		voice_tween.tween_callback(_tail_done)
	voice_stop()


static func _tail_done() -> void:
	voice_tail.stop()
	voice_tail.stream = null
	voice_tween = null


static func voice_busy() -> bool:
	if voice == null or voice.stream == null:
		return false
	return voice.playing or not voice_timer.is_stopped()


static func shutdown_host(tree_host: Node) -> void:
	if host != tree_host:
		return
	for player in players.values() + [ambient, drone, drip, radio_cue]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for tw in [room_tween, voice_tween, click_tween, drip_tween, radio_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	room_tween = null
	voice_tween = null
	click_tween = null
	drip_tween = null
	radio_tween = null
	if drip_timer != null:
		drip_timer.stop()
	if voice_timer != null:
		voice_timer.stop()
	if voice != null:
		voice.stop()
		voice.stream = null
	if voice_tail != null:
		voice_tail.stop()
		voice_tail.stream = null
	if room_player != null:
		room_player.stop()
		room_player.stream = null
	players.clear()
	variants.clear()
	room_streams.clear()
	ambient = null
	drone = null
	drip = null
	drip_timer = null
	room_player = null
	radio_cue = null
	voice = null
	voice_timer = null
	voice_tail = null
	host = null


static func apply_buses() -> void:
	Settings.load_file()
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("Radio")
	_ensure_bus("Voice", "SFX")
	_bus_db("Master", Settings.master)
	_bus_db("Music", Settings.music)
	_bus_db("SFX", Settings.sfx)
	_bus_db("Radio", Settings.radio)


static func _set_loop(player: AudioStreamPlayer, on: bool) -> void:
	if player == null:
		return
	if on:
		if not player.playing:
			player.play()
		return
	player.stop()


static func _loop_player(path: String, node_name: String) -> AudioStreamPlayer:
	var stream := _stream(path)
	if stream == null:
		return null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Music"
	player.name = node_name
	player.volume_db = -18.0 if node_name == "MenuTone" else -10.0
	host.add_child(player)
	return player


static func _one_shot(path: String, node_name: String, bus: String) -> AudioStreamPlayer:
	var stream := _stream(path)
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.name = node_name
	host.add_child(player)
	return player


static func _stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		print("Missing audio: %s" % path)
		return null
	var res: Resource = ResourceLoader.load(path)
	if res == null or not (res is AudioStream):
		print("Missing audio: %s" % path)
		return null
	return res as AudioStream


static func _ensure_bus(bus_name: String, send := "Master") -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send)


static func _bus_db(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	if linear <= 0.001:
		AudioServer.set_bus_mute(idx, true)
		return
	AudioServer.set_bus_mute(idx, false)
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.001, 1.0)))

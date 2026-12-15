class_name WebVoice
extends RefCounted

## Web build only. tools/web_slim.py ships voice in packs next to index.html instead of inside the main pack, so a
## player never downloads what they do not hear:
##   ru_voice.pck      every RU line; fetched the first time RU is active.
##   backstory_en.pck  the backstory page readings, EN; fetched the first time a backstory page is opened.
##   backstory_ru.pck  the same, RU.
## Until a pack is mounted its lines play as text, the same way a line with no recording does (Voice.audio finds no
## file), and a failed fetch leaves them that way. Desktop builds, and a web build that still carries the files in
## the main pack, never fetch anything.

const PACK := "ru_voice.pck"
const LOCAL := "user://ru_voice.pck"

## "", "loading", "ready" or "failed".
static var state := ""
## Per language, the same for the backstory pack.
static var backstory := {}
## Set when a fetch finishes; the screen reads it once and redraws what was waiting.
static var finished := false


static func want(host: Node) -> void:
	if not OS.has_feature("web") or not Copy.ru() or state == "loading" or state == "ready":
		return
	if _has_ru_voice():
		state = "ready"
		return
	_fetch(host, PACK, LOCAL, func(value: String) -> void: state = value)


## The backstory voice for the current language, fetched on first use. Safe to call every time a page opens.
static func want_backstory(host: Node) -> void:
	var lang := "ru" if Copy.ru() else "en"
	var now := str(backstory.get(lang, ""))
	if not OS.has_feature("web") or now == "loading" or now == "ready" or now == "failed":
		return
	if _has_backstory(lang):
		backstory[lang] = "ready"
		return
	_fetch(host, "backstory_%s.pck" % lang, "user://backstory_%s.pck" % lang, func(value: String) -> void:
		backstory[lang] = value
		finished = true)


static func backstory_state() -> String:
	return str(backstory.get("ru" if Copy.ru() else "en", ""))


static func _fetch(host: Node, pack: String, local: String, set_state: Callable) -> void:
	var url := str(JavaScriptBridge.eval("new URL('%s', window.location.href).href" % pack, true))
	if url == "" or url == "null":
		set_state.call("failed")
		return
	set_state.call("loading")
	var http := HTTPRequest.new()
	http.body_size_limit = -1
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		# Written and closed here: the pack must be complete on disk before it is mounted.
		var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0
		if ok:
			var file := FileAccess.open(local, FileAccess.WRITE)
			ok = file != null
			if ok:
				file.store_buffer(body)
				file.close()
		if ok and ProjectSettings.load_resource_pack(local, false):
			set_state.call("ready")
			print("%s mounted" % pack)
		else:
			set_state.call("failed")
			push_warning("%s not loaded (result %d, HTTP %d, %d bytes); its lines stay text only" % [pack, result, code, body.size()]))
	host.get_tree().root.add_child.call_deferred(http)
	http.ready.connect(func() -> void: http.request(url), CONNECT_ONE_SHOT)


## A RU radio line stands in for the whole set: they ship together.
static func _has_ru_voice() -> bool:
	for item in Voice.of_type("radio"):
		var path := str(item.get("audio_ru", ""))
		if path != "":
			return ResourceLoader.exists(path)
	return true


## One backstory reading stands in for the whole set of that language.
static func _has_backstory(lang: String) -> bool:
	for item in Voice.of_type("backstory"):
		var path := str(item.get("audio_" + lang, ""))
		if path != "":
			return ResourceLoader.exists(path)
	return true

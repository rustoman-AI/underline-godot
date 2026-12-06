class_name WebVoice
extends RefCounted

## Web build only. tools/web_slim.py ships the RU voice as ru_voice.pck next to index.html instead of inside the main
## pack, so an EN player never downloads it. The first time RU is active, the pack is fetched and mounted; until then
## RU lines play as text, the same way a line with no recording does (Voice.audio finds no file). Desktop builds and a
## web build that still carries the RU voice inside the main pack never fetch anything.

const PACK := "ru_voice.pck"
const LOCAL := "user://ru_voice.pck"

## "", "loading", "ready" or "failed".
static var state := ""


static func want(host: Node) -> void:
	if not OS.has_feature("web") or not Copy.ru() or state == "loading" or state == "ready":
		return
	if _has_ru_voice():
		state = "ready"
		return
	var url := str(JavaScriptBridge.eval("new URL('%s', window.location.href).href" % PACK, true))
	if url == "" or url == "null":
		state = "failed"
		return
	state = "loading"
	var http := HTTPRequest.new()
	http.body_size_limit = -1
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		# Written and closed here: the pack must be complete on disk before it is mounted.
		var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0
		if ok:
			var file := FileAccess.open(LOCAL, FileAccess.WRITE)
			ok = file != null
			if ok:
				file.store_buffer(body)
				file.close()
		if ok and ProjectSettings.load_resource_pack(LOCAL, false):
			state = "ready"
			print("RU voice pack mounted")
		else:
			state = "failed"
			push_warning("RU voice pack not loaded (result %d, HTTP %d, %d bytes); RU lines stay text only" % [result, code, body.size()]))
	host.get_tree().root.add_child.call_deferred(http)
	http.ready.connect(func() -> void: http.request(url), CONNECT_ONE_SHOT)


## A RU radio line stands in for the whole set: they ship together.
static func _has_ru_voice() -> bool:
	for item in Voice.of_type("radio"):
		var path := str(item.get("audio_ru", ""))
		if path != "":
			return ResourceLoader.exists(path)
	return true

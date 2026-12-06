@tool
extends EditorExportPlugin

## Rewrites the packed build_info.json only. The file in the project stays "dev" for editor runs.
func _get_name() -> String:
	return "underline_build_stamp"


func _is_blocked_export_path(path: String) -> bool:
	var rel := path.trim_prefix("res://")
	if rel == ".env" or rel.begins_with(".env.") or rel == "export_credentials.cfg" or rel == ".godot/export_credentials.cfg":
		return true
	if rel == "audio/.vo_cache.json" or rel == "audio/vo_manifest.json" or rel == "audio/vo_voices.json":
		return true
	for prefix in ["tools/", ".tools/", "docs/", "build/", "incoming-art/", "incoming-audio/", "shots/", "audio/_originals/"]:
		if rel.begins_with(prefix):
			return true
	return false


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _is_blocked_export_path(path):
		skip()
		return
	if path != "res://data/build_info.json":
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		return
	var stamped := BuildInfo.release_build_id(str(data.get("build", "")))
	if stamped == str(data.get("build", "")):
		return
	data["build"] = stamped
	if str(data.get("date", "")) == "":
		var dt := Time.get_date_dict_from_system()
		data["date"] = "%04d-%02d-%02d" % [int(dt.year), int(dt.month), int(dt.day)]
	skip()
	add_file(path, (JSON.stringify(data, "\t") + "\n").to_utf8_buffer(), false)

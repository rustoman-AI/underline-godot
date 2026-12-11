extends SceneTree

## Exercise real scene teardown, including audio, effects, and detached HUD nodes.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.path = "user://check_lifecycle/settings.cfg"
	Settings.loaded = false
	Settings.load_file()
	Settings.log_consent = "no"
	Settings.intro_seen = true
	Settings.howto_hidden = true
	Settings.hints_on = false
	var original_orphans := Node.get_orphan_node_ids()
	var bad: PackedStringArray = []
	for cycle in 3:
		var st = load("res://ui/station.tscn").instantiate()
		st.shot_mode = true
		root.add_child(st)
		await process_frame
		st._close_card()
		st.at_menu = false
		st._toast("Lifecycle check")
		st._show_salvage()
		st._close_card()
		st._toggle_network()
		await process_frame
		st.motion_in_shots = true
		st.network_view._show_leaf_float("Lifecycle float")
		var floating: Label = st.network_view._leaf_float
		var plate: Control = st.network_view._float_plate(floating)
		plate.free()
		st.network_view._leaf_float = null
		# Rebuilding a float before its callback must cancel the owned tween safely.
		await process_frame
		st.queue_free()
		for i in 10:
			await process_frame
		await create_timer(0.12, true, false, true).timeout
		if is_instance_valid(st):
			bad.append("scene survived cycle %d" % cycle)
		if Sound.host != null or not Sound.players.is_empty() or not Sound.room_streams.is_empty():
			bad.append("audio retained scene cycle %d" % cycle)
		for id in Node.get_orphan_node_ids():
			if not original_orphans.has(id):
				var orphan = instance_from_id(id)
				bad.append("orphan %s after cycle %d" % [orphan.get_class(), cycle])
	for line in bad:
		print("FAIL " + line)
	print("LIFECYCLE OK" if bad.is_empty() else "LIFECYCLE FAILED")
	await Sound.drain()
	quit(0 if bad.is_empty() else 1)

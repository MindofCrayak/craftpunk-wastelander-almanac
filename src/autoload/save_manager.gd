extends Node
## Atomic JSON save/load persistence for GameState, CalendarSystem, WorldLedger, and PinboardTracker.
## Writes to a .tmp file first and renames over the target .json so power loss never corrupts saves.

const DEFAULT_SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 3


func save_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	var saved_phase: int = int(GameState.current_phase)
	if saved_phase == int(GameState.Phase.COLD_OPEN):
		saved_phase = int(GameState.Phase.MAP)

	var payload := {
		"version": SAVE_VERSION,
		"timestamp_unix": Time.get_unix_time_from_system(),
		"calendar": {
			"day": CalendarSystem.day,
			"month": CalendarSystem.month,
			"season_index": CalendarSystem.season_index,
			"is_night_run": CalendarSystem.is_night_run,
			"current_weather": int(CalendarSystem.current_weather),
		},
		"state": {
			"current_phase": saved_phase,
			"stamps_cents": GameState.stamps_cents,
			"ironford_trust": GameState.ironford_trust,
			"subscribers": GameState.subscribers,
			"people_vs_money_score": GameState.people_vs_money_score,
			"selected_scout": GameState.selected_scout,
			"arachnophobia_mode": GameState.arachnophobia_mode,
			"clean_font_mode": GameState.clean_font_mode,
			"radio_station_index": GameState.radio_station_index,
			"active_location_id": String(GameState.active_location_id),
			"resource_inventory": _string_dict(GameState.resource_inventory),
			"crafted_inventory": _string_dict(GameState.crafted_inventory),
			"shelf_slots": _string_array(GameState.shelf_slots),
			"decor_slots": _string_array(GameState.decor_slots),
			"decor_mounts": _string_val_dict(GameState.decor_mounts),
			"packet_shapes": _string_val_dict(GameState.packet_shapes),
			"display_cases": _serialize_display_cases(GameState.display_cases),
			"wagon_shape": GameState.wagon_shape,
			"wagon_primary_color": GameState.wagon_primary_color.to_html(),
			"wagon_trim_color": GameState.wagon_trim_color.to_html(),
			"theme_paper_color": GameState.theme_paper_color.to_html(),
			"theme_ink_color": GameState.theme_ink_color.to_html(),
			"theme_accent_color": GameState.theme_accent_color.to_html(),
			"active_chassis_id": String(GameState.active_chassis_id),
			"active_shell_id": String(GameState.active_shell_id),
		},
		"world_ledger": WorldLedger.serialize(),
		"pinboard": PinboardTracker.serialize(),
	}

	var tmp_path: String = path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()

	var base_dir: String = path.get_base_dir()
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return false
	var target_name: String = path.get_file()
	var tmp_name: String = tmp_path.get_file()
	if dir.file_exists(target_name):
		dir.remove(target_name)
	return dir.rename(tmp_name, target_name) == OK


func load_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	var cal: Dictionary = parsed.get("calendar", {})
	CalendarSystem.day = clampi(int(cal.get("day", 1)), 1, CalendarSystem.DAYS_PER_MONTH)
	CalendarSystem.month = maxi(1, int(cal.get("month", 1)))
	CalendarSystem.season_index = int(cal.get("season_index", 0))
	CalendarSystem.is_night_run = bool(cal.get("is_night_run", false))
	CalendarSystem.current_weather = int(cal.get("current_weather", 1)) as CalendarSystem.Weather

	var st: Dictionary = parsed.get("state", {})
	GameState.stamps_cents = int(st.get("stamps_cents", 125))
	GameState.ironford_trust = int(st.get("ironford_trust", 0))
	GameState.subscribers = int(st.get("subscribers", 12))
	GameState.people_vs_money_score = int(st.get("people_vs_money_score", 0))
	GameState.selected_scout = String(st.get("selected_scout", "Crow"))
	GameState.arachnophobia_mode = bool(st.get("arachnophobia_mode", false))
	GameState.clean_font_mode = bool(st.get("clean_font_mode", false))
	GameState.radio_station_index = int(st.get("radio_station_index", 1))
	GameState.active_location_id = StringName(st.get("active_location_id", "ironford_foundry_gate"))
	GameState.resource_inventory = _name_dict(st.get("resource_inventory", {}))
	GameState.crafted_inventory = _name_dict(st.get("crafted_inventory", {}))
	GameState.shelf_slots = _name_array(st.get("shelf_slots", []), GameState.MAX_SHELF_SLOTS)
	GameState.decor_slots = _name_array(st.get("decor_slots", []), GameState.MAX_DECOR_SLOTS)
	if st.has("decor_mounts") and typeof(st["decor_mounts"]) == TYPE_DICTIONARY:
		for k in (st["decor_mounts"] as Dictionary).keys():
			if GameState.decor_mounts.has(String(k)):
				GameState.decor_mounts[String(k)] = StringName(st["decor_mounts"][k])
	if st.has("packet_shapes") and typeof(st["packet_shapes"]) == TYPE_DICTIONARY:
		for k in (st["packet_shapes"] as Dictionary).keys():
			GameState.packet_shapes[StringName(k)] = String(st["packet_shapes"][k])
	if st.has("display_cases") and typeof(st["display_cases"]) == TYPE_ARRAY:
		_deserialize_display_cases(st["display_cases"])
	GameState.wagon_shape = String(st.get("wagon_shape", "Classic Fold-Out"))
	GameState.wagon_primary_color = Color.from_string(String(st.get("wagon_primary_color", "d6ccB8")), Color(0.84, 0.80, 0.72, 1.0))
	GameState.wagon_trim_color = Color.from_string(String(st.get("wagon_trim_color", "3d3833")), Color(0.24, 0.22, 0.20, 1.0))
	GameState.theme_paper_color = Color.from_string(String(st.get("theme_paper_color", "e8e0cf")), Color(0.91, 0.88, 0.81, 1.0))
	GameState.theme_ink_color = Color.from_string(String(st.get("theme_ink_color", "24211f")), Color(0.14, 0.13, 0.12, 1.0))
	GameState.theme_accent_color = Color.from_string(String(st.get("theme_accent_color", "d15738")), Color(0.82, 0.34, 0.22, 1.0))
	GameState.active_chassis_id = StringName(st.get("active_chassis_id", "chassis_draft"))
	GameState.active_shell_id = StringName(st.get("active_shell_id", "shell_clydesdale_patina"))

	if parsed.has("world_ledger"):
		WorldLedger.deserialize(parsed["world_ledger"])
	if parsed.has("pinboard"):
		PinboardTracker.deserialize(parsed["pinboard"])

	EventBus.inventory_changed.emit()
	EventBus.decor_updated.emit()
	EventBus.wagon_style_updated.emit()
	EventBus.theme_colors_updated.emit()
	EventBus.shelf_updated.emit()
	return true


func _string_dict(source: Dictionary) -> Dictionary:
	var out := {}
	for k in source:
		out[String(k)] = source[k]
	return out


func _name_dict(source: Dictionary) -> Dictionary:
	var out := {}
	for k in source:
		out[StringName(k)] = int(source[k])
	return out


func _string_array(arr: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for item in arr:
		out.append(String(item))
	return out


func _string_val_dict(source: Dictionary) -> Dictionary:
	var out := {}
	for k in source:
		out[String(k)] = String(source[k])
	return out


func _serialize_display_cases(cases: Array[Dictionary]) -> Array:
	var out: Array = []
	for c in cases:
		var slot_strs: Array = []
		for s in (c["slots"] as Array):
			slot_strs.append(String(s))
		out.append({
			"id": String(c["id"]),
			"unlocked": bool(c["unlocked"]),
			"slots": slot_strs,
		})
	return out


func _deserialize_display_cases(raw_cases: Array) -> void:
	for rc in raw_cases:
		if typeof(rc) != TYPE_DICTIONARY:
			continue
		var cid: String = String(rc.get("id", ""))
		for c in GameState.display_cases:
			if String(c["id"]) == cid:
				c["unlocked"] = bool(rc.get("unlocked", c["unlocked"]))
				var raw_slots: Array = rc.get("slots", [])
				var target_slots: Array = c["slots"]
				for i in range(mini(raw_slots.size(), target_slots.size())):
					target_slots[i] = StringName(raw_slots[i])
				break


func _name_array(arr: Array, expected_size: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in range(expected_size):
		if i < arr.size():
			out.append(StringName(arr[i]))
		else:
			out.append(&"")
	return out

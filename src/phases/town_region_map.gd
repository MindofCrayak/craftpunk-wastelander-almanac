extends Control
## Morning Prep: Interactive Visual PNW Town & Region Map.
## Click pins on the map to inspect sales preferences, resident NPCs, and Tide/Moon access, then travel!

const GENRE_NAMES: PackedStringArray = ["Domestic", "Trade", "Adventure", "Magic", "Automata"]
const RoadTripScript: GDScript = preload("res://src/components/road_trip_director.gd")

var _selected_loc_id: StringName = GameState.active_location_id
var _night_toggle: CheckButton
var _inspector_title: Label
var _inspector_body: RichTextLabel
var _travel_btn: Button
var _fuel_label: Label
var _pin_buttons: Dictionary = {}
var _road_trip: Node


func _ready() -> void:
	_road_trip = RoadTripScript.new()
	add_child(_road_trip)
	if CraftingDB.get_location(_selected_loc_id) == null and not CraftingDB.locations.is_empty():
		_selected_loc_id = CraftingDB.locations.keys()[0]
	_build_ui()
	_select_location(_selected_loc_id)


func _build_ui() -> void:
	# Midground: Matte printed & wrinkled map sheet over the e-ink drafting backdrop
	var map_sheet := PanelContainer.new()
	map_sheet.set_anchors_preset(PRESET_FULL_RECT)
	map_sheet.offset_left = 36
	map_sheet.offset_top = 64
	map_sheet.offset_right = -36
	map_sheet.offset_bottom = -28
	var sheet_mat := ShaderMaterial.new()
	sheet_mat.shader = load("res://src/shaders/cutout_material.gdshader")
	sheet_mat.set_shader_parameter("glossiness", 0.10)
	map_sheet.material = sheet_mat
	add_child(map_sheet)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	map_sheet.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# Top Header & Radio / Scout / Night Controls
	var title := Label.new()
	title.text = "MORNING PREP: PNW WASTELAND MAP — IRONFORD · MIREMONT · BASTION SOL"
	title.add_theme_font_size_override("font_size", 26)
	root_vbox.add_child(title)

	var controls_bar := HBoxContainer.new()
	controls_bar.add_theme_constant_override("separation", 16)
	root_vbox.add_child(controls_bar)

	_night_toggle = CheckButton.new()
	_night_toggle.text = "Night Option (2x Bronsonite, Higher Spook)"
	_night_toggle.button_pressed = CalendarSystem.is_night_run
	_night_toggle.toggled.connect(func(pressed: bool):
		CalendarSystem.set_night_run(pressed)
		_select_location(_selected_loc_id)
	)
	controls_bar.add_child(_night_toggle)

	var radio_opt := OptionButton.new()
	for st in GameState.RADIO_STATIONS:
		radio_opt.add_item("Radio: " + st)
	radio_opt.selected = GameState.radio_station_index
	radio_opt.item_selected.connect(func(idx: int): GameState.radio_station_index = idx)
	controls_bar.add_child(radio_opt)

	var scout_opt := OptionButton.new()
	var scouts := ["Crow", "Opossum", "Ferret", "Giant Spider"]
	for s_name in scouts:
		scout_opt.add_item("Scout: " + s_name)
	scout_opt.selected = maxi(0, scouts.find(GameState.selected_scout))
	scout_opt.item_selected.connect(func(idx: int):
		GameState.selected_scout = scouts[idx]
		EventBus.inventory_changed.emit()
		_select_location(_selected_loc_id)
	)
	controls_bar.add_child(scout_opt)

	var arach_btn := CheckButton.new()
	arach_btn.text = "Arachnophobia Mode"
	arach_btn.button_pressed = GameState.arachnophobia_mode
	arach_btn.toggled.connect(func(pressed: bool):
		GameState.arachnophobia_mode = pressed
		EventBus.inventory_changed.emit()
		_select_location(_selected_loc_id)
	)
	controls_bar.add_child(arach_btn)

	# Main Split: Interactive Map Canvas (Left) + Destination Inspector (Right)
	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	root_vbox.add_child(split)

	var map_canvas := Control.new()
	map_canvas.size_flags_horizontal = SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = SIZE_EXPAND_FILL
	map_canvas.draw.connect(_draw_pnw_map.bind(map_canvas))
	split.add_child(map_canvas)

	# Place clickable Map Pins at each LocationData.map_position
	for loc_id in CraftingDB.locations:
		var loc: LocationData = CraftingDB.locations[loc_id]
		var pin := Button.new()
		var short_tag := "[VOID] " if loc.location_type == LocationData.LocationType.VOID_STOP else ""
		var clip_hits: PackedStringArray = PinboardTracker.does_void_node_drop_pinned_item(loc_id)
		var clip_tag := " [CLIP]" if not clip_hits.is_empty() else ""
		pin.text = short_tag + loc.display_name + clip_tag
		pin.position = loc.map_position - Vector2(95, 18)
		pin.custom_minimum_size = Vector2(190, 36)
		pin.pressed.connect(_select_location.bind(loc_id))
		map_canvas.add_child(pin)
		_pin_buttons[loc_id] = pin

	# Right Destination Inspector
	var inspector := PanelContainer.new()
	inspector.custom_minimum_size = Vector2(520, 0)
	split.add_child(inspector)

	var insp_margin := MarginContainer.new()
	insp_margin.add_theme_constant_override("margin_left", 20)
	insp_margin.add_theme_constant_override("margin_right", 20)
	insp_margin.add_theme_constant_override("margin_top", 20)
	insp_margin.add_theme_constant_override("margin_bottom", 20)
	inspector.add_child(insp_margin)

	var insp_vbox := VBoxContainer.new()
	insp_vbox.add_theme_constant_override("separation", 14)
	insp_margin.add_child(insp_vbox)

	_inspector_title = Label.new()
	_inspector_title.add_theme_font_size_override("font_size", 24)
	_inspector_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	insp_vbox.add_child(_inspector_title)

	_inspector_body = RichTextLabel.new()
	_inspector_body.bbcode_enabled = true
	_inspector_body.size_flags_vertical = SIZE_EXPAND_FILL
	insp_vbox.add_child(_inspector_body)

	_fuel_label = Label.new()
	_fuel_label.text = "Horse Charge: %d/3 (1 Green Bronsonite = 3 legs)" % int(_road_trip.get("horse_fuel_charges"))
	insp_vbox.add_child(_fuel_label)

	_travel_btn = Button.new()
	_travel_btn.custom_minimum_size = Vector2(0, 58)
	_travel_btn.pressed.connect(_on_travel_pressed)
	insp_vbox.add_child(_travel_btn)


func _draw_pnw_map(canvas: Control) -> void:
	var sz: Vector2 = canvas.size
	var map_tex: Texture2D = TextureCache.load_asset_texture("res://assets/maps/pnw_region_map.jpg")
	if map_tex != null:
		canvas.draw_texture_rect(map_tex, Rect2(Vector2.ZERO, sz), false)
	else:
		canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.84, 0.80, 0.72, 0.92))
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), GameState.theme_ink_color, false, 3.0)

	# Tidal basin & river curve
	var river := PackedVector2Array([
		Vector2(60, 120), Vector2(420, 210), Vector2(780, 240), Vector2(1060, 390), Vector2(sz.x - 30, 520)
	])
	canvas.draw_polyline(river, Color(0.24, 0.50, 0.68, 0.45), 18.0)

	# Road links between locations
	var pts: Array[Vector2] = []
	for loc_id in CraftingDB.locations:
		var loc: LocationData = CraftingDB.locations[loc_id]
		pts.append(loc.map_position)
	for i in range(pts.size() - 1):
		canvas.draw_dashed_line(pts[i], pts[i + 1], Color(0.25, 0.22, 0.18, 0.55), 3.0, 10.0)

	# Region watermarks
	canvas.draw_circle(Vector2(560, 350), 210.0, Color(0.32, 0.48, 0.30, 0.09)) # Ironford basin
	canvas.draw_circle(Vector2(1040, 540), 170.0, Color(0.45, 0.24, 0.52, 0.10)) # Outer Void


func _select_location(loc_id: StringName) -> void:
	_selected_loc_id = loc_id
	var loc: LocationData = CraftingDB.get_location(loc_id)
	if loc == null:
		return

	_inspector_title.text = "%s (%s)" % [loc.display_name, loc.city_name]

	var lines := PackedStringArray()
	lines.append(loc.description + "\n")

	if loc.location_type == LocationData.LocationType.TOWN_SPOT:
		lines.append("[b]Local Shop Preferences:[/b]")
		for g in range(GENRE_NAMES.size()):
			var mult: float = float(loc.genre_demand.get(g, 1.0))
			var tag := "High" if mult >= 1.25 else ("Low" if mult < 0.9 else "Steady")
			lines.append("• %s: %.2fx (%s)" % [GENRE_NAMES[g], mult, tag])
		if not loc.resident_npcs.is_empty():
			lines.append("\n[b]Locals Hanging Out Here:[/b]")
			for npc in loc.resident_npcs:
				lines.append("• %s" % npc)
	else:
		lines.append("[b]Salvage & Bronsonite Signals:[/b]")
		for res_id in loc.available_resources:
			var item: ResourceItem = CraftingDB.get_resource(res_id)
			var pin_tag := " [PINNED]" if PinboardTracker.is_resource_pinned(res_id) else ""
			lines.append("• %s%s" % [item.display_name if item != null else String(res_id), pin_tag])
		lines.append("\n[b]Scout:[/b] %s" % GameState.get_display_scout_name())
		lines.append("[b]Yield Multiplier:[/b] %.2fx" % CalendarSystem.get_crystal_yield_multiplier())

	_inspector_body.text = "\n".join(lines)

	var can_enter: bool = true
	var lock_reason: String = ""
	if loc.access_rule == "low_tide" and not CalendarSystem.is_low_tide():
		can_enter = false
		lock_reason = "Locked — Requires Low Tide"
	elif loc.access_rule == "new_moon" and not CalendarSystem.is_lunar_door_open():
		can_enter = false
		lock_reason = "Locked — Lunar Door Opens on New Moon"

	_travel_btn.disabled = not can_enter
	if not can_enter:
		_travel_btn.text = lock_reason
	elif loc.location_type == LocationData.LocationType.TOWN_SPOT:
		_travel_btn.text = "Roll Out to %s (Decorate & Craft) →" % loc.city_name
	else:
		_travel_btn.text = "Dispatch %s into Void →" % GameState.get_display_scout_name()


func _on_travel_pressed() -> void:
	var loc: LocationData = CraftingDB.get_location(_selected_loc_id)
	if loc == null:
		return
	var check: Dictionary = _road_trip.call("can_depart_for", _selected_loc_id, CalendarSystem.is_night_run)
	if not bool(check.get("ok", false)):
		_fuel_label.text = "Cannot depart: %s" % String(check.get("reason", ""))
		return
	_road_trip.call("execute_travel_leg", _selected_loc_id, CalendarSystem.is_night_run)
	if loc.location_type == LocationData.LocationType.TOWN_SPOT:
		GameState.set_phase(GameState.Phase.DECORATE)
	else:
		GameState.set_phase(GameState.Phase.SCAVENGING)

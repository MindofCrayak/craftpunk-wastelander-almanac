extends Node2D
## Data-driven ColdOpenWreck controller.
## Orchestrates cold_open_sequence.json, world hotspots, StencilGridPeel, OwlDialogueParser,
## SpatialSplineMap tutorials, Lunchbox #01 modal, and Ironford Day 1 handoff.

const SEQUENCE_JSON_PATH: String = "res://data/dialogue/cold_open_sequence.json"
const OwlParserScript: GDScript = preload("res://src/components/owl_dialogue_parser.gd")
const SplineScene: PackedScene = preload("res://src/components/spatial_spline_map.tscn")
const ToolInputScript: GDScript = preload("res://src/components/tactile_tool_input.gd")
const ThemeBuilderScript: GDScript = preload("res://src/ui/almanac_theme.gd")

var _overturned_wagon: Node2D
var _robotic_horse: Node2D
var _predecessor_body: Node2D
var _crystal_hotspot: Button
var _owl_hotspot: Button
var _axle_hotspot: Button
var _predecessor_hotspot: Button

var _minigame_drawer: CanvasLayer
var _spline_map: Node2D
var _tool_input: Node2D
var _spline_mode: String = "" ## "SCOUT" or "BATTERY"

var _grid_peel_rect: ColorRect
var _flash_rect: ColorRect

var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _dialogue_richtext: RichTextLabel
var _advance_button: Button
var _choice_container: VBoxContainer
var _note_modal: PanelContainer
var _note_body_label: RichTextLabel
var _note_close_button: Button

var _nodes_by_id: Dictionary = {}
var _current_node_id: String = ""
var _awaiting_external_event: bool = false
var _pending_next_node_id: String = ""


func _ready() -> void:
	_build_scene_tree()
	_load_sequence_json()
	_configure_initial_stage()
	_connect_signals()
	_play_node("arrival_01")


func _build_scene_tree() -> void:
	var almanac_theme: Theme = ThemeBuilderScript.call("build_theme")

	# --- WorldStage ---
	var world_stage := Node2D.new()
	world_stage.name = "WorldStage"
	add_child(world_stage)

	_overturned_wagon = Node2D.new()
	_overturned_wagon.position = Vector2(780, 440)
	_overturned_wagon.rotation_degrees = -20.0
	var wagon_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/wagon_foldout.png")
	if wagon_tex != null:
		var wagon_spr := Sprite2D.new()
		wagon_spr.texture = wagon_tex
		wagon_spr.scale = Vector2(0.46, 0.46)
		_overturned_wagon.add_child(wagon_spr)
	else:
		var wagon_poly := Polygon2D.new()
		wagon_poly.polygon = PackedVector2Array([Vector2(-180, -70), Vector2(180, -70), Vector2(180, 70), Vector2(-180, 70)])
		wagon_poly.color = Color(0.55, 0.48, 0.38, 1.0)
		_overturned_wagon.add_child(wagon_poly)
	world_stage.add_child(_overturned_wagon)

	_robotic_horse = Node2D.new()
	_robotic_horse.position = Vector2(1180, 480)
	_robotic_horse.rotation_degrees = 72.0
	var horse_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/robotic_horse_clydesdale.png")
	if horse_tex != null:
		var horse_spr := Sprite2D.new()
		horse_spr.texture = horse_tex
		horse_spr.scale = Vector2(0.32, 0.32)
		_robotic_horse.add_child(horse_spr)
	else:
		var horse_poly := Polygon2D.new()
		horse_poly.polygon = PackedVector2Array([Vector2(-55, -28), Vector2(55, -28), Vector2(68, -65), Vector2(92, -55), Vector2(55, 30), Vector2(-55, 30)])
		horse_poly.color = Color(0.70, 0.60, 0.40, 1.0)
		_robotic_horse.add_child(horse_poly)
	world_stage.add_child(_robotic_horse)

	var owl_mud := Sprite2D.new()
	var owl_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/mechanical_owl.png")
	if owl_tex != null:
		owl_mud.texture = owl_tex
		owl_mud.scale = Vector2(0.11, 0.11)
		owl_mud.position = Vector2(590, 560)
		owl_mud.rotation_degrees = -28.0
		world_stage.add_child(owl_mud)

	_predecessor_body = Node2D.new()
	_predecessor_body.position = Vector2(360, 500)
	var coat := Polygon2D.new()
	coat.polygon = PackedVector2Array([Vector2(-55, -16), Vector2(55, -16), Vector2(55, 18), Vector2(-55, 18)])
	coat.color = Color(0.26, 0.24, 0.22, 1.0)
	_predecessor_body.add_child(coat)
	var crys_tex: Texture2D = TextureCache.load_asset_texture("res://assets/crystals/crystal_purple.jpg")
	if crys_tex != null:
		var crys_spr := Sprite2D.new()
		crys_spr.texture = crys_tex
		crys_spr.scale = Vector2(0.065, 0.065)
		crys_spr.position = Vector2(62, 0)
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		crys_spr.material = add_mat
		_predecessor_body.add_child(crys_spr)
	else:
		var purple_crystal := Polygon2D.new()
		purple_crystal.polygon = PackedVector2Array([Vector2(55, -18), Vector2(72, 0), Vector2(55, 18), Vector2(38, 0)])
		purple_crystal.color = Color(0.68, 0.26, 0.94, 1.0)
		_predecessor_body.add_child(purple_crystal)
	world_stage.add_child(_predecessor_body)

	var hotspots := Control.new()
	hotspots.set_anchors_preset(Control.PRESET_FULL_RECT)
	hotspots.theme = almanac_theme
	world_stage.add_child(hotspots)

	_crystal_hotspot = _make_hotspot("Touch Purple Bronsonite", Vector2(330, 440))
	_owl_hotspot = _make_hotspot("Kick Dented Brass Owl", Vector2(560, 540))
	_axle_hotspot = _make_hotspot("Pry Sideboard & Listen", Vector2(650, 480))
	_predecessor_hotspot = _make_hotspot("Inspect Fallen Courier", Vector2(280, 450))
	for btn: Button in [_crystal_hotspot, _owl_hotspot, _axle_hotspot, _predecessor_hotspot]:
		hotspots.add_child(btn)

	# --- SplineMinigameDrawer ---
	_minigame_drawer = CanvasLayer.new()
	_minigame_drawer.layer = 16
	add_child(_minigame_drawer)

	var drawer_bg := PanelContainer.new()
	drawer_bg.set_anchors_preset(Control.PRESET_CENTER)
	drawer_bg.custom_minimum_size = Vector2(820, 500)
	drawer_bg.position = Vector2(-410, -250)
	drawer_bg.theme = almanac_theme
	_minigame_drawer.add_child(drawer_bg)

	var drawer_vbox := VBoxContainer.new()
	drawer_bg.add_child(drawer_vbox)
	var drawer_hdr := Label.new()
	drawer_hdr.text = "SPATIAL SPLINE TUTORIAL — Drag Crank / Left-Stick or Click Finish"
	drawer_vbox.add_child(drawer_hdr)

	var finish_tut_btn := Button.new()
	finish_tut_btn.text = "Complete Crank / Manifest →"
	finish_tut_btn.pressed.connect(_complete_active_spline_tutorial)
	drawer_vbox.add_child(finish_tut_btn)

	_spline_map = SplineScene.instantiate()
	_spline_map.position = Vector2(620, 360)
	_minigame_drawer.add_child(_spline_map)

	_tool_input = ToolInputScript.new()
	_tool_input.position = Vector2(1260, 520)
	_minigame_drawer.add_child(_tool_input)

	# --- ShaderCanvasLayer ---
	var shader_layer := CanvasLayer.new()
	shader_layer.layer = 14
	add_child(shader_layer)

	_grid_peel_rect = ColorRect.new()
	_grid_peel_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid_peel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var peel_mat := ShaderMaterial.new()
	peel_mat.shader = load("res://src/shaders/stencil_grid_peel.gdshader")
	_grid_peel_rect.material = peel_mat
	shader_layer.add_child(_grid_peel_rect)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shader_layer.add_child(_flash_rect)

	# --- DialogueHUD ---
	var hud := CanvasLayer.new()
	hud.layer = 18
	add_child(hud)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_panel.offset_left = 180
	_dialogue_panel.offset_right = -180
	_dialogue_panel.offset_top = -340
	_dialogue_panel.offset_bottom = -28
	_dialogue_panel.theme = almanac_theme
	hud.add_child(_dialogue_panel)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 24)
	dm.add_theme_constant_override("margin_right", 24)
	dm.add_theme_constant_override("margin_top", 18)
	dm.add_theme_constant_override("margin_bottom", 18)
	_dialogue_panel.add_child(dm)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	dm.add_child(dv)

	var top_bar := HBoxContainer.new()
	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 22)
	_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_speaker_label)
	var skip_btn := Button.new()
	skip_btn.text = "Skip Prologue →"
	skip_btn.pressed.connect(_transition_to_ironford_day_one)
	top_bar.add_child(skip_btn)
	dv.add_child(top_bar)

	_dialogue_richtext = RichTextLabel.new()
	_dialogue_richtext.bbcode_enabled = true
	_dialogue_richtext.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_dialogue_richtext)

	_choice_container = VBoxContainer.new()
	_choice_container.add_theme_constant_override("separation", 8)
	dv.add_child(_choice_container)

	_advance_button = Button.new()
	_advance_button.text = "Continue [Space / A]"
	_advance_button.custom_minimum_size = Vector2(220, 44)
	dv.add_child(_advance_button)

	# Lunchbox #01 Modal
	_note_modal = PanelContainer.new()
	_note_modal.set_anchors_preset(Control.PRESET_CENTER)
	_note_modal.custom_minimum_size = Vector2(740, 440)
	_note_modal.position = Vector2(-370, -220)
	_note_modal.theme = almanac_theme
	hud.add_child(_note_modal)

	var nm := MarginContainer.new()
	nm.add_theme_constant_override("margin_left", 26)
	nm.add_theme_constant_override("margin_right", 26)
	nm.add_theme_constant_override("margin_top", 22)
	nm.add_theme_constant_override("margin_bottom", 22)
	_note_modal.add_child(nm)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 14)
	nm.add_child(nv)

	_note_body_label = RichTextLabel.new()
	_note_body_label.bbcode_enabled = true
	_note_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nv.add_child(_note_body_label)

	_note_close_button = Button.new()
	_note_close_button.text = "Pocket Almanac & Close"
	_note_close_button.custom_minimum_size = Vector2(0, 46)
	nv.add_child(_note_close_button)


func _make_hotspot(label_txt: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = label_txt
	b.position = pos
	b.custom_minimum_size = Vector2(220, 44)
	return b


func _load_sequence_json() -> void:
	var raw_text: String = FileAccess.get_file_as_string(SEQUENCE_JSON_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("nodes"):
		push_error("ColdOpenController: Invalid sequence JSON at %s" % SEQUENCE_JSON_PATH)
		return
	for entry: Dictionary in parsed["nodes"]:
		_nodes_by_id[entry["id"]] = entry


func _configure_initial_stage() -> void:
	WorldLedger.set_flag("cold_open_active", true)
	_minigame_drawer.visible = false
	_note_modal.visible = false
	_flash_rect.modulate.a = 0.0
	_set_peel_progress(0.0)
	_hide_all_hotspots()


func _connect_signals() -> void:
	_advance_button.pressed.connect(_on_advance_pressed)
	_note_close_button.pressed.connect(_on_note_modal_closed)
	_tool_input.tool_driven.connect(func(d: float):
		_spline_map.advance_along_path(d, 180.0)
		if _spline_map.cursor.progress_ratio >= 0.92:
			_complete_active_spline_tutorial()
	)
	_crystal_hotspot.pressed.connect(func(): _resolve_hotspot("spark_touch_01"))
	_owl_hotspot.pressed.connect(func(): _resolve_hotspot("owl_zap_01"))
	_axle_hotspot.pressed.connect(func(): _resolve_hotspot("scout_listen_01"))
	_predecessor_hotspot.pressed.connect(func(): _resolve_hotspot("burial_prompt_01"))


func _play_node(node_id: String) -> void:
	if node_id.is_empty() or not _nodes_by_id.has(node_id):
		return
	_current_node_id = node_id
	var node_data: Dictionary = _nodes_by_id[node_id]

	if node_data.has("ledger_effects"):
		_apply_ledger_effects(node_data["ledger_effects"])

	if node_data.has("action"):
		var halted: bool = await _execute_stage_action(node_data["action"], node_data.get("next", ""))
		if halted:
			return

	_render_dialogue_node(node_data)


func _render_dialogue_node(node_data: Dictionary) -> void:
	_dialogue_panel.visible = true
	for child in _choice_container.get_children():
		child.queue_free()

	var speaker: String = node_data.get("speaker", "NARRATOR")
	var raw_text: String = node_data.get("text", "")
	_speaker_label.text = "" if speaker == "NARRATOR" else speaker

	if speaker == "OWL":
		var formatted: Dictionary = OwlParserScript.format_owl_line(raw_text)
		_dialogue_richtext.text = formatted["bbcode"]
	else:
		_dialogue_richtext.text = raw_text

	var choices: Array = node_data.get("choices", [])
	if choices.is_empty():
		_choice_container.visible = false
		_advance_button.visible = true
		_advance_button.grab_focus()
	else:
		_advance_button.visible = false
		_choice_container.visible = true
		_populate_choices(choices, node_data.get("is_scout_picker", false))


func _populate_choices(choices: Array, is_scout_picker: bool) -> void:
	var first_btn: Button = null
	for c_dict: Dictionary in choices:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var label_text: String = c_dict.get("label", "Continue")
		if is_scout_picker and c_dict.get("scout_id", "") == "spider" and GameState.arachnophobia_mode:
			label_text = c_dict.get("arachnophobia_label", "Moss-Shell Hermit Beetle")
		btn.text = label_text

		btn.pressed.connect(func():
			if c_dict.has("ledger_effects"):
				_apply_ledger_effects(c_dict["ledger_effects"])
			if c_dict.has("scout_id"):
				_register_chosen_scout(c_dict["scout_id"])
			_play_node(c_dict.get("next", ""))
		)
		_choice_container.add_child(btn)
		if first_btn == null:
			first_btn = btn

	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _on_advance_pressed() -> void:
	if _awaiting_external_event:
		return
	var node_data: Dictionary = _nodes_by_id.get(_current_node_id, {})
	var next_id: String = node_data.get("next", "")
	if not next_id.is_empty():
		_play_node(next_id)


func _execute_stage_action(action_id: String, resume_node_id: String) -> bool:
	match action_id:
		"wait_hotspot_crystal":
			_present_hotspot(_crystal_hotspot)
			return true
		"awaken_spark_peel":
			GameState.add_resource(&"crystal_purple", 1)
			WorldLedger.set_flag("spark_awakened", true)
			await _play_eink_flash_and_grid_peel(_crystal_hotspot.global_position, 1.32, 0.75)
			return false
		"close_spark_peel_and_wait_owl":
			await _tween_grid_peel(0.0, 0.4)
			_present_hotspot(_owl_hotspot)
			return true
		"zap_owl_awake":
			await _quick_flash(Color(0.76, 0.62, 0.95, 0.85), 0.18)
			WorldLedger.set_flag("owl_booted", true)
			return false
		"wait_hotspot_axle":
			_present_hotspot(_axle_hotspot)
			return true
		"launch_scout_fetch_tutorial":
			_awaiting_external_event = true
			_pending_next_node_id = resume_node_id
			_dialogue_panel.visible = false
			_start_scout_tutorial_map()
			return true
		"launch_battery_craft_tutorial":
			_awaiting_external_event = true
			_pending_next_node_id = resume_node_id
			_dialogue_panel.visible = false
			await _tween_grid_peel(1.32, 0.45)
			_start_battery_workbench_map()
			return true
		"boot_horse_and_right_wagon":
			await _tween_grid_peel(0.0, 0.35)
			GameState.add_resource(&"zinc", -1)
			GameState.add_resource(&"wire", -1)
			GameState.add_resource(&"crystal_green", -1)
			WorldLedger.set_flag("horse_rebooted", true)
			await _quick_flash(Color(0.92, 0.91, 0.86, 1.0), 0.22)
			_robotic_horse.rotation_degrees = 0.0
			_overturned_wagon.rotation_degrees = 0.0
			return false
		"wait_hotspot_predecessor":
			_present_hotspot(_predecessor_hotspot)
			return true
		"show_lunchbox_cache_modal":
			_awaiting_external_event = true
			_pending_next_node_id = resume_node_id
			_dialogue_panel.visible = false
			_grant_lunchbox_and_starter_stock()
			_predecessor_body.visible = not bool(WorldLedger.get_flag("predecessor_buried", false))
			_note_modal.visible = true
			_note_close_button.grab_focus()
			return true
		"complete_cold_open_to_ironford":
			_transition_to_ironford_day_one()
			return true
	return false


func _hide_all_hotspots() -> void:
	for btn: Button in [_crystal_hotspot, _owl_hotspot, _axle_hotspot, _predecessor_hotspot]:
		btn.visible = false
		btn.disabled = true


func _present_hotspot(target_btn: Button) -> void:
	_awaiting_external_event = true
	_dialogue_panel.visible = false
	_hide_all_hotspots()
	target_btn.visible = true
	target_btn.disabled = false
	target_btn.grab_focus()


func _resolve_hotspot(next_node_id: String) -> void:
	_hide_all_hotspots()
	_awaiting_external_event = false
	_play_node(next_node_id)


func _register_chosen_scout(scout_id: String) -> void:
	WorldLedger.set_flag("selected_scout_id", scout_id)
	match scout_id:
		"spider": GameState.selected_scout = "Giant Spider"
		"opossum": GameState.selected_scout = "Opossum"
		"crow": GameState.selected_scout = "Crow"
		"ferret": GameState.selected_scout = "Ferret"


func _start_scout_tutorial_map() -> void:
	_spline_mode = "SCOUT"
	_minigame_drawer.visible = true
	_spline_map.reset_path(Vector2(-180, 40))
	var fetch_curve := Curve2D.new()
	fetch_curve.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(95, -25))
	fetch_curve.add_point(Vector2(260, -50), Vector2(-60, 15), Vector2.ZERO)
	_spline_map.append_curve(fetch_curve, 0.0, false)


func _start_battery_workbench_map() -> void:
	_spline_mode = "BATTERY"
	_minigame_drawer.visible = true
	_spline_map.reset_path(Vector2(-160, 60))
	var craft_curve := Curve2D.new()
	craft_curve.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(70, -60))
	craft_curve.add_point(Vector2(240, -100), Vector2(-50, 35), Vector2.ZERO)
	_spline_map.append_curve(craft_curve, 0.0, false)


func _complete_active_spline_tutorial() -> void:
	if not _awaiting_external_event:
		return
	if _spline_mode == "SCOUT":
		GameState.add_resource(&"zinc", 2)
		GameState.add_resource(&"wire", 2)
		GameState.add_resource(&"crystal_green", 2)
	_minigame_drawer.visible = false
	_awaiting_external_event = false
	_play_node(_pending_next_node_id)


func _grant_lunchbox_and_starter_stock() -> void:
	WorldLedger.set_flag("almanac_unlocked", true)
	WorldLedger.set_flag("lunchbox_01_recovered", true)
	GameState.stamps_cents += 65
	_note_body_label.text = (
		"[b]CRUMPLED MARGIN NOTE (LUNCHBOX #01)[/b]\n\n"
		+ "If anyone off the postal circuit finds this tin—do NOT take my schedule straight to Director Vance.\n\n"
		+ "The south bridge wasn't washed out by winter tides, and Miremont's quarantine carts aren't stopping at the clinic. "
		+ "Keep the Owl wound. Do not let anyone open his head."
	)


func _on_note_modal_closed() -> void:
	_note_modal.visible = false
	_awaiting_external_event = false
	_play_node(_pending_next_node_id)


func _apply_ledger_effects(effects: Dictionary) -> void:
	var flags_dict: Dictionary = effects.get("flags", {})
	for k: String in flags_dict.keys():
		WorldLedger.set_flag(k, flags_dict[k])
	var p_delta: int = int(effects.get("people_delta", 0))
	var m_delta: int = int(effects.get("money_delta", 0))
	GameState.people_vs_money_score += (p_delta - m_delta)


func _transition_to_ironford_day_one() -> void:
	GameState.active_location_id = &"ironford_foundry_gate"
	GameState.set_phase(GameState.Phase.MAP)


func _play_eink_flash_and_grid_peel(world_origin: Vector2, target_peel: float, duration: float) -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	var origin_uv := Vector2(
		clampf(world_origin.x / maxf(1.0, vp_size.x), 0.0, 1.0),
		clampf(world_origin.y / maxf(1.0, vp_size.y), 0.0, 1.0)
	)
	var mat := _grid_peel_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("peel_origin_uv", origin_uv)
	await _quick_flash(Color(0.11, 0.12, 0.10, 1.0), 0.14)
	await _tween_grid_peel(target_peel, duration)


func _tween_grid_peel(target_val: float, duration: float) -> void:
	var mat := _grid_peel_rect.material as ShaderMaterial
	if mat == null:
		return
	var raw_val: Variant = mat.get_shader_parameter("peel_progress")
	var current_val: float = float(raw_val) if raw_val != null else 0.0
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("peel_progress", v), current_val, target_val, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished


func _quick_flash(flash_color: Color, duration: float) -> void:
	_flash_rect.color = flash_color
	_flash_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_flash_rect, "modulate:a", 0.0, duration)
	await tw.finished


func _set_peel_progress(val: float) -> void:
	var mat := _grid_peel_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("peel_progress", val)

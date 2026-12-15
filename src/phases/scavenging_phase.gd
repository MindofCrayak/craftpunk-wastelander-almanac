extends Control
## Tactile Potion-Craft-style Scout Scavenging Phase.
## Works cleanly both standalone AND embedded inside WagonHubPhase's ↓ Scout Station.
## Dedicated _map_canvas and _compass_dial Controls guarantee proper Z-order and responsive sizing.

var _scout_pos: Vector2 = Vector2(180, 360)
var _scout_vel: Vector2 = Vector2.ZERO
var _heading_rad: float = 0.0
var _trail_points: PackedVector2Array = PackedVector2Array()

## Tactile instrument state (speed, style, repetition)
var _pump_timestamps: Array[float] = []
var _whistle_charge: float = 0.0
var _dial_dragging: bool = false
var _lure_target_type: String = "Crystal" ## "Part", "Material", "Crystal"

## Map caches, hazards & Spook Meter
var _caches: Array[Dictionary] = []
var _crystal_nodes: Array[Node2D] = []
var _hazards: Array[Vector2] = []
var _spook: float = 0.0
var _hazard_cd: float = 0.0
var _run_finished: bool = false
var _run_haul: Dictionary = {} ## StringName -> int

var _ping_radius: float = 0.0
var _ping_alpha: float = 0.0

var _map_canvas: Control
var _compass_dial: Control
var _status_label: Label
var _pin_ribbon_label: RichTextLabel
var _spook_bar: ProgressBar
var _summary_layer: CenterContainer
var _spline_map: Node2D
var _scout_sprite: Sprite2D
var _lure_buttons: Dictionary = {}
var _caches_initialized: bool = false


func _ready() -> void:
	_build_ui()
	_build_scout_cursor_sprite()
	PinboardTracker.pinboard_updated.connect(_refresh_pin_ribbon)
	call_deferred("_init_map_entities")


func _init_map_entities() -> void:
	if _caches_initialized or _map_canvas == null:
		return
	_caches_initialized = true
	var sz: Vector2 = _get_map_size()
	_scout_pos = Vector2(maxf(80.0, sz.x * 0.14), sz.y * 0.50)
	_hazards = [
		Vector2(sz.x * 0.42, sz.y * 0.36),
		Vector2(sz.x * 0.64, sz.y * 0.66),
		Vector2(sz.x * 0.78, sz.y * 0.28),
	]
	if _spline_map != null:
		_spline_map.reset_path(_scout_pos)
	if _scout_sprite != null:
		_scout_sprite.position = _scout_pos
	_trail_points.clear()
	_trail_points.append(_scout_pos)
	_spawn_caches()
	_map_canvas.queue_redraw()
	_compass_dial.queue_redraw()


func _get_map_size() -> Vector2:
	if _map_canvas != null and _map_canvas.size.x > 100.0 and _map_canvas.size.y > 100.0:
		return _map_canvas.size
	return Vector2(1180.0, 760.0)


func _build_scout_cursor_sprite() -> void:
	if _map_canvas == null:
		return
	var scout_name: String = GameState.get_display_scout_name()
	var tex_path: String = "res://assets/cutouts/scout_crow_harness.png"
	match scout_name:
		"Opossum": tex_path = "res://assets/cutouts/scout_opossum.png"
		"Ferret": tex_path = "res://assets/cutouts/scout_ferret.png"
		"Giant Spider": tex_path = "res://assets/cutouts/scout_spider.png"
		"Tiny Brass Crab": tex_path = "res://assets/cutouts/scout_beetle.png"
	var s_tex: Texture2D = TextureCache.load_asset_texture(tex_path)
	if s_tex == null:
		return
	_scout_sprite = Sprite2D.new()
	_scout_sprite.texture = s_tex
	var s_scale: float = 68.0 / maxf(1.0, float(s_tex.get_height()))
	_scout_sprite.scale = Vector2(s_scale, s_scale)
	_scout_sprite.position = _scout_pos
	_scout_sprite.z_index = 6
	var cutout_mat := ShaderMaterial.new()
	cutout_mat.shader = load("res://src/shaders/torn_paper_cutout.gdshader")
	_scout_sprite.material = cutout_mat
	_map_canvas.add_child(_scout_sprite)


func _spawn_caches() -> void:
	for n in _crystal_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_crystal_nodes.clear()
	_caches.clear()

	var sz: Vector2 = _get_map_size()
	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var pool: Array[StringName] = [&"wire", &"filament", &"crystal_green", &"crystal_blue"]
	if loc != null and not loc.available_resources.is_empty():
		pool = loc.available_resources
	var night_mult: float = CalendarSystem.get_crystal_yield_multiplier()
	var crystal_shader: Shader = load("res://src/shaders/crystal_photoreal.gdshader")

	for i in range(7):
		var res_id: StringName = pool[i % pool.size()]
		var item: ResourceItem = CraftingDB.get_resource(res_id)
		var cat_str := "Material"
		var col := Color(0.84, 0.82, 0.78, 1.0)
		var amt: int = 2
		if item != null:
			if item.category == ResourceItem.Category.PART:
				cat_str = "Part"
			elif item.category == ResourceItem.Category.CRYSTAL:
				cat_str = "Crystal"
				col = item.resonance_color
				amt = roundi(2.0 * night_mult)

		var pos := Vector2(
			randf_range(sz.x * 0.22, sz.x - 70.0),
			randf_range(64.0, sz.y - 64.0)
		)

		var c_node: Node2D = null
		if cat_str == "Crystal":
			var tex_path: String = "res://assets/crystals/%s.jpg" % String(res_id)
			var c_tex: Texture2D = TextureCache.load_asset_texture(tex_path)
			if c_tex != null:
				var spr := Sprite2D.new()
				spr.texture = c_tex
				spr.position = pos
				spr.scale = Vector2(0.055, 0.055)
				var add_mat := CanvasItemMaterial.new()
				add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				spr.material = add_mat
				c_node = spr
			else:
				var poly := Polygon2D.new()
				poly.polygon = PackedVector2Array([Vector2(0, -18), Vector2(14, 0), Vector2(0, 18), Vector2(-14, 0)])
				poly.position = pos
				poly.color = col
				var c_mat := ShaderMaterial.new()
				c_mat.shader = crystal_shader
				c_mat.set_shader_parameter("crystal_tint", col)
				poly.material = c_mat
				c_node = poly
			c_node.visible = CalendarSystem.is_night_run
			_map_canvas.add_child(c_node)
			_crystal_nodes.append(c_node)

		_caches.append({
			"pos": pos,
			"type": cat_str,
			"id": res_id,
			"amount": amt,
			"color": col,
			"collected": false,
			"node": c_node,
		})


func _build_ui() -> void:
	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 16)
	outer_margin.add_theme_constant_override("margin_right", 16)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(outer_margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	outer_margin.add_child(hbox)

	# --- LEFT: Framed Void Map Canvas (draws on top of its own dark parchment backing!) ---
	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 2.15
	hbox.add_child(map_frame)

	var map_pad := MarginContainer.new()
	map_pad.add_theme_constant_override("margin_left", 10)
	map_pad.add_theme_constant_override("margin_right", 10)
	map_pad.add_theme_constant_override("margin_top", 10)
	map_pad.add_theme_constant_override("margin_bottom", 10)
	map_frame.add_child(map_pad)

	_map_canvas = Control.new()
	_map_canvas.size_flags_horizontal = SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.draw.connect(_draw_void_map)
	map_pad.add_child(_map_canvas)

	var SplineScene: PackedScene = preload("res://src/components/spatial_spline_map.tscn")
	_spline_map = SplineScene.instantiate()
	_spline_map.position = Vector2.ZERO
	_map_canvas.add_child(_spline_map)

	# --- RIGHT: Tactile Scout Control Desk ---
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	hbox.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var title := Label.new()
	title.text = "SCOUT: %s — %s" % [GameState.get_display_scout_name().to_upper(), loc.display_name if loc != null else "Void"]
	title.add_theme_font_size_override("font_size", 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title)

	var spook_lbl := Label.new()
	spook_lbl.text = "Scout Spook Meter (100% triggers safe 75% Recall):"
	vbox.add_child(spook_lbl)
	_spook_bar = ProgressBar.new()
	_spook_bar.max_value = 100.0
	_spook_bar.value = 0.0
	vbox.add_child(_spook_bar)

	var pump_btn := Button.new()
	pump_btn.text = "PUMP BRASS WHISTLE [Tap / Space]"
	pump_btn.custom_minimum_size = Vector2(0, 52)
	pump_btn.pressed.connect(_on_whistle_pumped)
	vbox.add_child(pump_btn)

	var lure_row := HBoxContainer.new()
	lure_row.add_theme_constant_override("separation", 6)
	var lure_lbl := Label.new()
	lure_lbl.text = "Lure Pouch:"
	lure_row.add_child(lure_lbl)
	for lure_opt in ["Crystal", "Part", "Material"]:
		var b := Button.new()
		b.text = lure_opt
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_select_lure.bind(lure_opt))
		lure_row.add_child(b)
		_lure_buttons[lure_opt] = b
	vbox.add_child(lure_row)
	_select_lure("Crystal")

	# Dedicated Interactive Brass Compass Dial (renders cleanly ON TOP of the right panel!)
	var dial_hint := Label.new()
	dial_hint.text = "Compass Dial (Click / Drag to Aim, or Steer with A / D):"
	dial_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(dial_hint)

	_compass_dial = Control.new()
	_compass_dial.custom_minimum_size = Vector2(200, 190)
	_compass_dial.size_flags_horizontal = SIZE_EXPAND_FILL
	_compass_dial.mouse_filter = MOUSE_FILTER_STOP
	_compass_dial.draw.connect(_draw_compass_dial)
	_compass_dial.gui_input.connect(_on_dial_gui_input)
	vbox.add_child(_compass_dial)

	var bell_row := HBoxContainer.new()
	bell_row.add_theme_constant_override("separation", 8)
	var treat_btn := Button.new()
	treat_btn.text = "Vault-Hop (Spring)"
	treat_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	treat_btn.pressed.connect(_on_vault_hop)
	var recall_btn := Button.new()
	recall_btn.text = "Ring Recall Bell (Bank Haul)"
	recall_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	recall_btn.pressed.connect(func(): _finish_run(false))
	bell_row.add_child(treat_btn)
	bell_row.add_child(recall_btn)
	vbox.add_child(bell_row)

	_status_label = Label.new()
	_status_label.text = "Aim the Compass Dial, tap Space / Whistle to surge, and follow pings!"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_label)

	_pin_ribbon_label = RichTextLabel.new()
	_pin_ribbon_label.bbcode_enabled = true
	_pin_ribbon_label.size_flags_vertical = SIZE_EXPAND_FILL
	vbox.add_child(_pin_ribbon_label)
	_refresh_pin_ribbon()

	_summary_layer = CenterContainer.new()
	_summary_layer.set_anchors_preset(PRESET_FULL_RECT)
	_summary_layer.visible = false
	add_child(_summary_layer)


func _select_lure(lure_opt: String) -> void:
	_lure_target_type = lure_opt
	for k in _lure_buttons.keys():
		(_lure_buttons[k] as Button).disabled = (k == lure_opt)


func _on_vault_hop() -> void:
	if _run_finished:
		return
	var hop := Curve2D.new()
	hop.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(60, -45))
	hop.add_point(Vector2(160, 0), Vector2(-60, -45), Vector2.ZERO)
	if _spline_map != null:
		_spline_map.append_curve(hop, _heading_rad, true)
	_scout_vel += Vector2.from_angle(_heading_rad) * 260.0


func _on_dial_gui_input(event: InputEvent) -> void:
	if _run_finished:
		return
	var center: Vector2 = _compass_dial.size * 0.5
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dial_dragging = true
			_heading_rad = (event.position - center).angle()
			_compass_dial.queue_redraw()
			_map_canvas.queue_redraw()
		else:
			_dial_dragging = false
	elif event is InputEventMouseMotion and _dial_dragging:
		_heading_rad = (event.position - center).angle()
		_compass_dial.queue_redraw()
		_map_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _run_finished or not is_visible_in_tree():
		return
	if event.is_action_pressed("interact"):
		_on_whistle_pumped()
		get_viewport().set_input_as_handled()


func _on_whistle_pumped() -> void:
	if _run_finished:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	_pump_timestamps.append(now)
	while _pump_timestamps.size() > 0 and (now - _pump_timestamps[0]) > 1.2:
		_pump_timestamps.remove_at(0)

	var rhythm_mult: float = 1.0 + float(_pump_timestamps.size()) * 0.25
	_whistle_charge = minf(2.5, _whistle_charge + 0.35 * rhythm_mult)
	_scout_vel += Vector2.from_angle(_heading_rad) * (82.0 * rhythm_mult)
	if _spline_map != null:
		var seg := Curve2D.new()
		seg.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(36.0 * rhythm_mult, 0))
		seg.add_point(Vector2(90.0 * rhythm_mult, 0), Vector2(-24.0, 0), Vector2.ZERO)
		_spline_map.append_curve(seg, _heading_rad, false)
		_spline_map.advance_along_path(0.35, 120.0)
	_ping_radius = 12.0
	_ping_alpha = 1.0


func _process(delta: float) -> void:
	if _run_finished or not is_visible_in_tree():
		return
	if not _caches_initialized:
		_init_map_entities()
		return

	# Keyboard / Gamepad steering (A/D or Left/Right)
	var steer: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		steer += 1.0
	if absf(steer) > 0.01:
		_heading_rad = wrapf(_heading_rad + steer * 2.6 * delta, -PI, PI)
		_compass_dial.queue_redraw()

	_hazard_cd = maxf(0.0, _hazard_cd - delta)

	var lure_pull := Vector2.ZERO
	for c in _caches:
		if c["collected"]:
			continue
		var d: float = _scout_pos.distance_to(c["pos"])
		if c["type"] == _lure_target_type and d < 320.0:
			lure_pull += (_scout_pos.direction_to(c["pos"])) * 95.0

	_scout_vel += lure_pull * delta
	_scout_vel = _scout_vel.lerp(Vector2.ZERO, delta * 2.4)
	_whistle_charge = maxf(0.0, _whistle_charge - delta * 0.8)

	var sz: Vector2 = _get_map_size()
	_scout_pos += _scout_vel * delta
	_scout_pos.x = clampf(_scout_pos.x, 24.0, sz.x - 24.0)
	_scout_pos.y = clampf(_scout_pos.y, 24.0, sz.y - 24.0)
	if _scout_sprite != null and is_instance_valid(_scout_sprite):
		_scout_sprite.position = _scout_pos
		_scout_sprite.flip_h = cos(_heading_rad) < 0.0

	if _trail_points.is_empty() or _trail_points[_trail_points.size() - 1].distance_to(_scout_pos) > 12.0:
		_trail_points.append(_scout_pos)

	if _ping_alpha > 0.0:
		_ping_radius += delta * 220.0
		_ping_alpha = maxf(0.0, _ping_alpha - delta * 1.4)

	# Hazard collision: bounce back & raise Spook Meter
	if _hazard_cd <= 0.0:
		for h in _hazards:
			if _scout_pos.distance_to(h) < 34.0:
				_hazard_cd = 0.85
				_scout_vel = (h.direction_to(_scout_pos)) * 220.0
				_spook = minf(100.0, _spook + 28.0 * CalendarSystem.get_hazard_multiplier())
				_spook_bar.value = _spook
				_status_label.text = "Void Hazard! Scout spooked (+Spook)."
				if _spook >= 100.0:
					_finish_run(true)
					return

	# Cache collection & Pinned Radar Ping
	var reveal_range: float = 280.0 if CalendarSystem.is_night_run else 195.0
	for c in _caches:
		if c["collected"]:
			continue
		var dist: float = _scout_pos.distance_to(c["pos"])
		if c["node"] != null and is_instance_valid(c["node"]):
			c["node"].visible = (dist < reveal_range or CalendarSystem.is_night_run)
		if dist < reveal_range and dist >= 36.0 and PinboardTracker.is_resource_pinned(c["id"]):
			_status_label.text = "[Radar Ping] Pinned material nearby: %s!" % String(c["id"])
		if dist < 36.0:
			c["collected"] = true
			if c["node"] != null and is_instance_valid(c["node"]):
				c["node"].visible = false
			var res_id: StringName = c["id"]
			var amt: int = int(c["amount"])
			_run_haul[res_id] = int(_run_haul.get(res_id, 0)) + amt
			_status_label.text = "Found +%d %s! (Ring Recall Bell anytime to bank haul.)" % [amt, String(res_id)]
			_refresh_pin_ribbon()

	_map_canvas.queue_redraw()


func _finish_run(spooked_recall: bool) -> void:
	if _run_finished:
		return
	_run_finished = true
	var keep_mult: float = 0.75 if spooked_recall else 1.0

	var lines := PackedStringArray()
	if spooked_recall:
		lines.append("[b]MAX SPOOK — EMERGENCY RECALL![/b]\nYour Scout bolted safely back to the wagon, keeping 75% of the haul:\n")
	else:
		lines.append("[b]RECALL BELL RUNG — HAUL BANKED![/b]\nYour Scout returned safely with:\n")

	if _run_haul.is_empty():
		lines.append("• (Nothing collected this run)")
	else:
		for res_id in _run_haul:
			var final_amt: int = maxi(1, floori(float(_run_haul[res_id]) * keep_mult))
			GameState.add_resource(res_id, final_amt)
			var item: ResourceItem = CraftingDB.get_resource(res_id)
			lines.append("• +%d %s" % [final_amt, item.display_name if item != null else String(res_id)])
		EventBus.cache_collected.emit(_run_haul)

	for c in _summary_layer.get_children():
		c.queue_free()

	var summary_panel := PanelContainer.new()
	summary_panel.custom_minimum_size = Vector2(560, 360)
	_summary_layer.add_child(summary_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	summary_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.size_flags_vertical = SIZE_EXPAND_FILL
	lbl.text = "\n".join(lines)
	vb.add_child(lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	var again_btn := Button.new()
	again_btn.text = "Run Another Sortie"
	again_btn.pressed.connect(_reset_sortie)
	var map_btn := Button.new()
	map_btn.text = "PNW Map"
	map_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.MAP))
	var craft_btn := Button.new()
	craft_btn.text = "Wagon & Workbench →"
	craft_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.DECORATE))
	btn_row.add_child(again_btn)
	btn_row.add_child(map_btn)
	btn_row.add_child(craft_btn)
	vb.add_child(btn_row)

	_summary_layer.visible = true


func _reset_sortie() -> void:
	_summary_layer.visible = false
	_run_finished = false
	_run_haul.clear()
	_spook = 0.0
	_spook_bar.value = 0.0
	_caches_initialized = false
	_init_map_entities()
	_refresh_pin_ribbon()


func _draw_void_map() -> void:
	var sz: Vector2 = _get_map_size()
	# Dark Fog-of-War Void parchment
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.18, 0.17, 0.15, 0.96))
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), GameState.theme_ink_color, false, 3.0)
	# Folded map crease lines
	_map_canvas.draw_line(Vector2(sz.x * 0.33, 0), Vector2(sz.x * 0.31, sz.y), Color(0.9, 0.85, 0.75, 0.14), 2.0)
	_map_canvas.draw_line(Vector2(sz.x * 0.66, 0), Vector2(sz.x * 0.68, sz.y), Color(0.9, 0.85, 0.75, 0.14), 2.0)
	_map_canvas.draw_line(Vector2(0, sz.y * 0.5), Vector2(sz.x, sz.y * 0.48), Color(0.9, 0.85, 0.75, 0.14), 2.0)

	# Revealed fog trail
	for pt in _trail_points:
		_map_canvas.draw_circle(pt, 56.0, Color(0.84, 0.80, 0.72, 0.22))
	if _trail_points.size() >= 2:
		_map_canvas.draw_polyline(_trail_points, Color(0.88, 0.84, 0.74, 0.85), 3.0)

	# Void hazards (crimson warning rings)
	for h in _hazards:
		_map_canvas.draw_circle(h, 24.0, Color(0.62, 0.18, 0.16, 0.82))
		_map_canvas.draw_arc(h, 28.0, 0.0, TAU, 24, Color(0.92, 0.42, 0.35, 0.75), 2.0)

	# Revealed non-crystal salvage caches
	var reveal_range: float = 280.0 if CalendarSystem.is_night_run else 195.0
	for c in _caches:
		if c["collected"] or c["type"] == "Crystal":
			continue
		if _scout_pos.distance_to(c["pos"]) < reveal_range:
			_map_canvas.draw_circle(c["pos"], 12.0, c["color"])
			_map_canvas.draw_arc(c["pos"], 15.0, 0.0, TAU, 20, Color(0.96, 0.94, 0.86, 0.85), 2.0)

	# Whistle radial ping
	if _ping_alpha > 0.0:
		_map_canvas.draw_arc(_scout_pos, _ping_radius, 0.0, TAU, 36, Color(0.94, 0.90, 0.76, _ping_alpha), 2.5)

	# Scout heading arrow
	_map_canvas.draw_circle(_scout_pos, 10.0, Color(0.95, 0.92, 0.84, 0.85))
	_map_canvas.draw_line(_scout_pos, _scout_pos + Vector2.from_angle(_heading_rad) * 38.0, Color(0.96, 0.44, 0.26, 1.0), 4.0)


func _draw_compass_dial() -> void:
	var center: Vector2 = _compass_dial.size * 0.5
	var radius: float = minf(_compass_dial.size.x, _compass_dial.size.y) * 0.44
	var bezel_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/scout_compass_bezel.png")
	if bezel_tex != null:
		var side: float = radius * 2.1
		_compass_dial.draw_texture_rect(bezel_tex, Rect2(center - Vector2(side * 0.5, side * 0.5), Vector2(side, side)), false)
	else:
		_compass_dial.draw_circle(center, radius, Color(0.22, 0.20, 0.18, 1.0))
		_compass_dial.draw_arc(center, radius, 0.0, TAU, 48, Color(0.88, 0.84, 0.74, 1.0), 3.0)
	_compass_dial.draw_line(center, center + Vector2.from_angle(_heading_rad) * (radius * 0.78), Color(0.92, 0.32, 0.20, 1.0), 5.0)
	_compass_dial.draw_circle(center, 7.0, Color(0.95, 0.90, 0.78, 1.0))


func _refresh_pin_ribbon() -> void:
	if _pin_ribbon_label == null:
		return
	if PinboardTracker.pinned_entries.is_empty():
		_pin_ribbon_label.text = "[i]Margin Pinboard empty. Paperclip Civic Builds or Orders to track here.[/i]"
		return
	var lines := PackedStringArray(["[b]MARGIN PINBOARD RIBBON[/b]"])
	for p in PinboardTracker.pinned_entries:
		lines.append("• [b]%s[/b]" % p["title"])
		var costs: Dictionary = p["costs"]
		for res_id in costs.keys():
			var need: int = int(costs[res_id])
			var have: int = GameState.get_resource_count(res_id) + int(_run_haul.get(res_id, 0))
			var tick := " ✓" if have >= need else ""
			lines.append("   %s: %d / %d%s" % [String(res_id), have, need, tick])
	_pin_ribbon_label.text = "\n".join(lines)

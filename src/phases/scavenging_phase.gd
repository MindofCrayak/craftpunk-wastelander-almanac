extends Control
## Tactile Potion-Craft-style Scout Scavenging Phase.
## Speed, style, and repetition on the Whistle Pump, Compass Dial, and Lure Pouch
## drive the Scout's spline/vector traversal across a wrinkled, annotated Void map.

const MAP_ORIGIN := Vector2(120, 120)
const MAP_SIZE := Vector2(1140, 840)

var _scout_pos: Vector2 = Vector2(240, 520)
var _scout_vel: Vector2 = Vector2.ZERO
var _heading_rad: float = 0.0
var _trail_points: PackedVector2Array = PackedVector2Array()

## Tactile instrument state (speed, style, repetition)
var _pump_timestamps: Array[float] = []
var _whistle_charge: float = 0.0
var _dial_dragging: bool = false
var _dial_center: Vector2 = Vector2(1580, 410)
var _lure_target_type: String = "Crystal" ## "Part", "Material", "Crystal"

## Map caches, hazards & Spook Meter
var _caches: Array[Dictionary] = []
var _crystal_nodes: Array[Node2D] = []
var _hazards: Array[Vector2] = [Vector2(540, 420), Vector2(780, 620), Vector2(920, 320)]
var _spook: float = 0.0
var _hazard_cd: float = 0.0
var _run_finished: bool = false
var _run_haul: Dictionary = {} ## StringName -> int

var _ping_radius: float = 0.0
var _ping_alpha: float = 0.0
var _status_label: Label
var _pin_ribbon_label: RichTextLabel
var _spook_bar: ProgressBar
var _summary_panel: PanelContainer
var _spline_map: Node2D
var _scout_sprite: Sprite2D


func _ready() -> void:
	_build_ui()
	var SplineScene: PackedScene = preload("res://src/components/spatial_spline_map.tscn")
	_spline_map = SplineScene.instantiate()
	_spline_map.position = Vector2.ZERO
	add_child(_spline_map)
	_spline_map.reset_path(_scout_pos)
	_build_scout_cursor_sprite()
	_spawn_caches()
	_trail_points.append(_scout_pos)
	PinboardTracker.pinboard_updated.connect(_refresh_pin_ribbon)


func _build_scout_cursor_sprite() -> void:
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
	var s_scale: float = 64.0 / maxf(1.0, float(s_tex.get_height()))
	_scout_sprite.scale = Vector2(s_scale, s_scale)
	_scout_sprite.position = _scout_pos
	_scout_sprite.z_index = 6
	var cutout_mat := ShaderMaterial.new()
	cutout_mat.shader = load("res://src/shaders/torn_paper_cutout.gdshader")
	_scout_sprite.material = cutout_mat
	add_child(_scout_sprite)


func _spawn_caches() -> void:
	for n in _crystal_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_crystal_nodes.clear()
	_caches.clear()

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
			randf_range(MAP_ORIGIN.x + 150.0, MAP_ORIGIN.x + MAP_SIZE.x - 80.0),
			randf_range(MAP_ORIGIN.y + 80.0, MAP_ORIGIN.y + MAP_SIZE.y - 80.0)
		)

		var c_node: Node2D = null
		if cat_str == "Crystal":
			var tex_path: String = "res://assets/crystals/%s.jpg" % String(res_id)
			var c_tex: Texture2D = TextureCache.load_asset_texture(tex_path)
			if c_tex != null:
				var spr := Sprite2D.new()
				spr.texture = c_tex
				spr.position = pos
				spr.scale = Vector2(0.06, 0.06)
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
			add_child(c_node)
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
	var map_paper := PanelContainer.new()
	map_paper.position = MAP_ORIGIN - Vector2(14, 14)
	map_paper.custom_minimum_size = MAP_SIZE + Vector2(28, 28)
	var matte_mat := ShaderMaterial.new()
	matte_mat.shader = load("res://src/shaders/cutout_material.gdshader")
	matte_mat.set_shader_parameter("glossiness", 0.08)
	matte_mat.set_shader_parameter("paper_grain", 0.06)
	map_paper.material = matte_mat
	add_child(map_paper)

	var panel := PanelContainer.new()
	panel.position = Vector2(1310, 80)
	panel.custom_minimum_size = Vector2(550, 900)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var title := Label.new()
	title.text = "SCOUT: %s — %s" % [GameState.get_display_scout_name().to_upper(), loc.display_name if loc != null else "Void"]
	title.add_theme_font_size_override("font_size", 22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title)

	var spook_lbl := Label.new()
	spook_lbl.text = "Scout Spook Meter (Max 100% triggers safe 75% Recall):"
	vbox.add_child(spook_lbl)
	_spook_bar = ProgressBar.new()
	_spook_bar.max_value = 100.0
	_spook_bar.value = 0.0
	vbox.add_child(_spook_bar)

	var pump_btn := Button.new()
	pump_btn.text = "PUMP BRASS WHISTLE [Tap / Space]"
	pump_btn.custom_minimum_size = Vector2(0, 58)
	pump_btn.pressed.connect(_on_whistle_pumped)
	vbox.add_child(pump_btn)

	var lure_row := HBoxContainer.new()
	var lure_lbl := Label.new()
	lure_lbl.text = "Lure Pouch:"
	lure_row.add_child(lure_lbl)
	for lure_opt in ["Crystal", "Part", "Material"]:
		var b := Button.new()
		b.text = lure_opt
		b.pressed.connect(func(): _lure_target_type = lure_opt)
		lure_row.add_child(b)
	vbox.add_child(lure_row)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 200)
	vbox.add_child(spacer)

	var bell_row := HBoxContainer.new()
	var treat_btn := Button.new()
	treat_btn.text = "Vault-Hop (Spring)"
	treat_btn.pressed.connect(func():
		var hop := Curve2D.new()
		hop.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(60, -45))
		hop.add_point(Vector2(160, 0), Vector2(-60, -45), Vector2.ZERO)
		if _spline_map != null:
			_spline_map.append_curve(hop, _heading_rad, true)
		_scout_vel += Vector2.from_angle(_heading_rad) * 260.0
	)
	var recall_btn := Button.new()
	recall_btn.text = "Ring Recall Bell (Bank Haul)"
	recall_btn.pressed.connect(func(): _finish_run(false))
	bell_row.add_child(treat_btn)
	bell_row.add_child(recall_btn)
	vbox.add_child(bell_row)

	_status_label = Label.new()
	_status_label.text = "Drag-spin the Compass Dial above, pump Whistle to surge, and follow radial pings!"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_label)

	_pin_ribbon_label = RichTextLabel.new()
	_pin_ribbon_label.bbcode_enabled = true
	_pin_ribbon_label.size_flags_vertical = SIZE_EXPAND_FILL
	vbox.add_child(_pin_ribbon_label)
	_refresh_pin_ribbon()


func _input(event: InputEvent) -> void:
	if _run_finished:
		return
	if event.is_action_pressed("interact"):
		_on_whistle_pumped()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.distance_to(_dial_center) <= 95.0:
			_dial_dragging = true
		elif not event.pressed:
			_dial_dragging = false
	elif event is InputEventMouseMotion and _dial_dragging:
		var prev_angle: float = (event.position - event.relative - _dial_center).angle()
		var next_angle: float = (event.position - _dial_center).angle()
		var delta_a: float = wrapf(next_angle - prev_angle, -PI, PI)
		_heading_rad = wrapf(_heading_rad + delta_a, -PI, PI)


func _on_whistle_pumped() -> void:
	if _run_finished:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	_pump_timestamps.append(now)
	while _pump_timestamps.size() > 0 and (now - _pump_timestamps[0]) > 1.2:
		_pump_timestamps.remove_at(0)

	var rhythm_mult: float = 1.0 + float(_pump_timestamps.size()) * 0.25
	_whistle_charge = minf(2.5, _whistle_charge + 0.35 * rhythm_mult)
	_scout_vel += Vector2.from_angle(_heading_rad) * (75.0 * rhythm_mult)
	if _spline_map != null:
		var seg := Curve2D.new()
		seg.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(36.0 * rhythm_mult, 0))
		seg.add_point(Vector2(90.0 * rhythm_mult, 0), Vector2(-24.0, 0), Vector2.ZERO)
		_spline_map.append_curve(seg, _heading_rad, false)
		_spline_map.advance_along_path(0.35, 120.0)
	_ping_radius = 12.0
	_ping_alpha = 1.0


func _process(delta: float) -> void:
	if _run_finished:
		return
	_hazard_cd = maxf(0.0, _hazard_cd - delta)

	var lure_pull := Vector2.ZERO
	for c in _caches:
		if c["collected"]:
			continue
		var d: float = _scout_pos.distance_to(c["pos"])
		if c["type"] == _lure_target_type and d < 320.0:
			lure_pull += (_scout_pos.direction_to(c["pos"])) * 90.0

	_scout_vel += lure_pull * delta
	_scout_vel = _scout_vel.lerp(Vector2.ZERO, delta * 2.4)
	_whistle_charge = maxf(0.0, _whistle_charge - delta * 0.8)

	_scout_pos += _scout_vel * delta
	_scout_pos.x = clampf(_scout_pos.x, MAP_ORIGIN.x + 20.0, MAP_ORIGIN.x + MAP_SIZE.x - 20.0)
	_scout_pos.y = clampf(_scout_pos.y, MAP_ORIGIN.y + 20.0, MAP_ORIGIN.y + MAP_SIZE.y - 20.0)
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
	var reveal_range: float = 280.0 if CalendarSystem.is_night_run else 185.0
	for c in _caches:
		if c["collected"]:
			continue
		var dist: float = _scout_pos.distance_to(c["pos"])
		if c["node"] != null and is_instance_valid(c["node"]):
			c["node"].visible = (dist < reveal_range or CalendarSystem.is_night_run)
		if dist < reveal_range and dist >= 34.0 and PinboardTracker.is_resource_pinned(c["id"]):
			_status_label.text = "[Radar Ping] Pinned material nearby: %s!" % String(c["id"])
		if dist < 34.0:
			c["collected"] = true
			if c["node"] != null and is_instance_valid(c["node"]):
				c["node"].visible = false
			var res_id: StringName = c["id"]
			var amt: int = int(c["amount"])
			_run_haul[res_id] = int(_run_haul.get(res_id, 0)) + amt
			_status_label.text = "Found +%d %s! (Ring Recall Bell anytime to bank haul.)" % [amt, String(res_id)]
			_refresh_pin_ribbon()

	queue_redraw()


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

	_summary_panel = PanelContainer.new()
	_summary_panel.set_anchors_preset(PRESET_CENTER)
	_summary_panel.custom_minimum_size = Vector2(560, 380)
	_summary_panel.position = Vector2(-280, -190)
	add_child(_summary_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	_summary_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.size_flags_vertical = SIZE_EXPAND_FILL
	lbl.text = "\n".join(lines)
	vb.add_child(lbl)

	var btn_row := HBoxContainer.new()
	var map_btn := Button.new()
	map_btn.text = "Return to PNW Map"
	map_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.MAP))
	var craft_btn := Button.new()
	craft_btn.text = "Go to Workbench / Decorate →"
	craft_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.DECORATE))
	btn_row.add_child(map_btn)
	btn_row.add_child(craft_btn)
	vb.add_child(btn_row)


func _draw() -> void:
	draw_rect(Rect2(MAP_ORIGIN, MAP_SIZE), Color(0.20, 0.18, 0.16, 0.94))
	draw_rect(Rect2(MAP_ORIGIN, MAP_SIZE), GameState.theme_ink_color, false, 3.0)
	draw_line(MAP_ORIGIN + Vector2(MAP_SIZE.x * 0.33, 0), MAP_ORIGIN + Vector2(MAP_SIZE.x * 0.31, MAP_SIZE.y), Color(0.9, 0.85, 0.75, 0.12), 2.0)
	draw_line(MAP_ORIGIN + Vector2(0, MAP_SIZE.y * 0.5), MAP_ORIGIN + Vector2(MAP_SIZE.x, MAP_SIZE.y * 0.48), Color(0.9, 0.85, 0.75, 0.12), 2.0)

	for pt in _trail_points:
		draw_circle(pt, 56.0, Color(0.82, 0.79, 0.72, 0.22))
	if _trail_points.size() >= 2:
		draw_polyline(_trail_points, Color(0.85, 0.82, 0.75, 0.8), 3.0)

	for h in _hazards:
		draw_circle(h, 24.0, Color(0.55, 0.18, 0.16, 0.80))

	var reveal_range: float = 280.0 if CalendarSystem.is_night_run else 185.0
	for c in _caches:
		if c["collected"] or c["type"] == "Crystal":
			continue
		if _scout_pos.distance_to(c["pos"]) < reveal_range:
			draw_circle(c["pos"], 12.0, c["color"])

	if _ping_alpha > 0.0:
		draw_arc(_scout_pos, _ping_radius, 0.0, TAU, 36, Color(0.92, 0.88, 0.74, _ping_alpha), 2.5)

	draw_circle(_scout_pos, 13.0, Color(0.95, 0.92, 0.84, 1.0))
	draw_line(_scout_pos, _scout_pos + Vector2.from_angle(_heading_rad) * 28.0, Color(0.95, 0.92, 0.84, 1.0), 3.0)

	var bezel_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/scout_compass_bezel.png")
	if bezel_tex != null:
		draw_texture_rect(bezel_tex, Rect2(_dial_center - Vector2(88, 88), Vector2(176, 176)), false)
	else:
		draw_circle(_dial_center, 82.0, Color(0.22, 0.20, 0.18, 1.0))
		draw_arc(_dial_center, 82.0, 0.0, TAU, 48, Color(0.88, 0.84, 0.74, 1.0), 3.0)
	draw_line(_dial_center, _dial_center + Vector2.from_angle(_heading_rad) * 68.0, Color(0.92, 0.35, 0.22, 1.0), 5.0)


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

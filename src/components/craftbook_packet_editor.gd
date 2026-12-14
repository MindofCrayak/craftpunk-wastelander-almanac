class_name CraftbookPacketEditor
extends PanelContainer
## Vector/SVG Manifestation Packet Editor with 5 presets, X-symmetry,
## Geometry2D triangulation safety, procedural twine/seal, and SubViewport baking.

signal packet_design_committed(recipe_uid: String, baked_texture: ImageTexture, svg_markup: String)
signal editor_cancelled()

const CANVAS_SIZE := Vector2(192.0, 192.0)
const CENTER_X: float = 96.0
const GRID_STEP: float = 8.0
const HANDLE_PICK_RADIUS: float = 14.0

const HULL_PRESETS: Dictionary = {
	"book_wrap": [
		Vector2(38, 22), Vector2(96, 18), Vector2(154, 22),
		Vector2(160, 96), Vector2(154, 170), Vector2(96, 174),
		Vector2(38, 170), Vector2(32, 96)
	],
	"round_bowl": [
		Vector2(26, 74), Vector2(96, 68), Vector2(166, 74),
		Vector2(156, 128), Vector2(130, 162), Vector2(96, 170),
		Vector2(62, 162), Vector2(36, 128)
	],
	"tin_can": [
		Vector2(48, 28), Vector2(96, 22), Vector2(144, 28),
		Vector2(148, 96), Vector2(144, 166), Vector2(96, 172),
		Vector2(48, 166), Vector2(44, 96)
	],
	"apothecary_jar": [
		Vector2(68, 20), Vector2(124, 20), Vector2(130, 44),
		Vector2(156, 72), Vector2(152, 164), Vector2(96, 172),
		Vector2(40, 164), Vector2(36, 72), Vector2(62, 44)
	],
	"origami_pouch": [
		Vector2(96, 16), Vector2(162, 68), Vector2(146, 168),
		Vector2(96, 176), Vector2(46, 168), Vector2(30, 68)
	],
	"crystal_twine": [
		Vector2(96, 14), Vector2(148, 52), Vector2(164, 112),
		Vector2(132, 172), Vector2(60, 172), Vector2(28, 112),
		Vector2(44, 52)
	]
}

const PAPER_SWATCHES: PackedStringArray = [
	"#dfd7c5", "#c8d1c5", "#d6c4b0", "#2a2d2b", "#88b8b2"
]
const PAPER_NAMES: PackedStringArray = [
	"Newsprint", "Moss", "Kraft", "Charcoal", "Teal"
]
const SEAL_SWATCHES: Array[Dictionary] = [
	{ "name": "Green", "hex": "#4e9a65" },
	{ "name": "Blue", "hex": "#3d85a8" },
	{ "name": "Purple", "hex": "#7c4aa8" },
	{ "name": "Red", "hex": "#b83b3b" },
]

var _design_viewport: SubViewport
var _viewport_container: SubViewportContainer
var _grid_backdrop: ColorRect
var _container_poly: Polygon2D
var _twine_overlay: Node2D
var _ink_outline: Line2D
var _handles_overlay: Node2D
var _recipe_name_edit: LineEdit
var _shelf_preview_rects: Array[TextureRect] = []

var _active_recipe_uid: String = ""
var _contains_red: bool = false
var hull_points: PackedVector2Array = PackedVector2Array()
var paper_hex: String = "#dfd7c5"
var crystal_seal_hex: String = "#4e9a65"
var show_twine_wrap: bool = true
var symmetry_mirror_x: bool = true
var snap_to_grid: bool = false

var selected_vertex_idx: int = 0
var _dragging_vertex: bool = false
var _invalid_drag_flash: float = 0.0


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(1060, 560)
	var ThemeBuilderScript: GDScript = preload("res://src/ui/almanac_theme.gd")
	theme = ThemeBuilderScript.call("build_theme")
	_build_ui()
	apply_hull_preset("book_wrap")


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var main_split := HBoxContainer.new()
	main_split.add_theme_constant_override("separation", 20)
	margin.add_child(main_split)

	# Left: 192x192 Logical Vector Design Space scaled 2.5x
	_viewport_container = SubViewportContainer.new()
	_viewport_container.custom_minimum_size = Vector2(480, 480)
	_viewport_container.stretch = true
	main_split.add_child(_viewport_container)

	_design_viewport = SubViewport.new()
	_design_viewport.size = Vector2i(192, 192)
	_design_viewport.transparent_bg = true
	_viewport_container.add_child(_design_viewport)

	_grid_backdrop = ColorRect.new()
	_grid_backdrop.size = CANVAS_SIZE
	_grid_backdrop.color = Color(0.14, 0.19, 0.17, 1.0)
	_design_viewport.add_child(_grid_backdrop)

	var packet_canvas := Node2D.new()
	_design_viewport.add_child(packet_canvas)

	_container_poly = Polygon2D.new()
	packet_canvas.add_child(_container_poly)

	_twine_overlay = Node2D.new()
	_twine_overlay.draw.connect(_draw_twine_and_seal)
	packet_canvas.add_child(_twine_overlay)

	_ink_outline = Line2D.new()
	_ink_outline.closed = true
	_ink_outline.width = 3.5
	_ink_outline.joint_mode = Line2D.LINE_JOINT_ROUND
	_ink_outline.default_color = Color(0.12, 0.13, 0.11)
	packet_canvas.add_child(_ink_outline)

	_handles_overlay = Node2D.new()
	_handles_overlay.draw.connect(_draw_handles_overlay)
	packet_canvas.add_child(_handles_overlay)

	# Right: Presets, Swatches, Twine & Seal
	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 12)
	main_split.add_child(right_vbox)

	var title := Label.new()
	title.text = "CRAFTBOOK VECTOR / SVG PACKET DESIGNER"
	title.add_theme_font_size_override("font_size", 20)
	right_vbox.add_child(title)

	var preset_lbl := Label.new()
	preset_lbl.text = "Container Silhouette Presets (Drag vertices on left; Shift = Snap):"
	preset_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(preset_lbl)

	var preset_grid := GridContainer.new()
	preset_grid.columns = 3
	preset_grid.add_theme_constant_override("h_separation", 8)
	preset_grid.add_theme_constant_override("v_separation", 8)
	for p_key in ["book_wrap", "round_bowl", "tin_can", "apothecary_jar", "origami_pouch", "crystal_twine"]:
		var b := Button.new()
		b.text = p_key.capitalize()
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func(): apply_hull_preset(p_key); _refresh_live_shelf_preview())
		preset_grid.add_child(b)
	right_vbox.add_child(preset_grid)

	var swatch_row := HBoxContainer.new()
	swatch_row.add_theme_constant_override("separation", 6)
	var sw_lbl := Label.new()
	sw_lbl.text = "Paper:"
	swatch_row.add_child(sw_lbl)
	for i in range(PAPER_SWATCHES.size()):
		var b := Button.new()
		b.text = PAPER_NAMES[i]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(set_paper_swatch.bind(i))
		swatch_row.add_child(b)
	right_vbox.add_child(swatch_row)

	var seal_row := HBoxContainer.new()
	seal_row.add_theme_constant_override("separation", 6)
	var seal_lbl := Label.new()
	seal_lbl.text = "Crystal Seal:"
	seal_row.add_child(seal_lbl)
	for s_info in SEAL_SWATCHES:
		var sb := Button.new()
		sb.text = s_info["name"]
		sb.size_flags_horizontal = SIZE_EXPAND_FILL
		var hex_val: String = s_info["hex"]
		sb.pressed.connect(func():
			crystal_seal_hex = hex_val
			_twine_overlay.queue_redraw()
			_refresh_live_shelf_preview()
		)
		seal_row.add_child(sb)
	right_vbox.add_child(seal_row)

	var opt_row := HBoxContainer.new()
	var sym_btn := CheckButton.new()
	sym_btn.text = "X-Symmetry"
	sym_btn.button_pressed = symmetry_mirror_x
	sym_btn.toggled.connect(func(v: bool): symmetry_mirror_x = v; _handles_overlay.queue_redraw())
	var twine_btn := CheckButton.new()
	twine_btn.text = "Twine & Seal"
	twine_btn.button_pressed = show_twine_wrap
	twine_btn.toggled.connect(func(v: bool): show_twine_wrap = v; _twine_overlay.queue_redraw())
	opt_row.add_child(sym_btn)
	opt_row.add_child(twine_btn)
	right_vbox.add_child(opt_row)

	_recipe_name_edit = LineEdit.new()
	_recipe_name_edit.placeholder_text = "Custom Packet Label..."
	right_vbox.add_child(_recipe_name_edit)

	var prev_lbl := Label.new()
	prev_lbl.text = "Shelf Stack Preview:"
	right_vbox.add_child(prev_lbl)

	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 12)
	for _i in range(3):
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(64, 64)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview_row.add_child(tr)
		_shelf_preview_rects.append(tr)
	right_vbox.add_child(preview_row)

	var btn_row := HBoxContainer.new()
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(func(): visible = false; editor_cancelled.emit())
	var seal_btn := Button.new()
	seal_btn.text = "Seal & Bake Packet Texture →"
	seal_btn.pressed.connect(commit_and_bake_packet)
	btn_row.add_child(cancel_btn)
	btn_row.add_child(seal_btn)
	right_vbox.add_child(btn_row)


func open_for_blueprint(bp_id: StringName, title: String, contains_red: bool = false) -> void:
	_active_recipe_uid = String(bp_id)
	_contains_red = contains_red
	_recipe_name_edit.text = title
	crystal_seal_hex = "#b83b3b" if _contains_red else "#4e9a65"
	visible = true
	_sync_polygon_visuals()
	_refresh_live_shelf_preview()


func apply_hull_preset(preset_key: String) -> void:
	if not HULL_PRESETS.has(preset_key):
		return
	hull_points.clear()
	for pt: Vector2 in HULL_PRESETS[preset_key]:
		hull_points.append(pt)
	selected_vertex_idx = 0
	_sync_polygon_visuals()


func set_paper_swatch(swatch_idx: int) -> void:
	paper_hex = PAPER_SWATCHES[clampi(swatch_idx, 0, PAPER_SWATCHES.size() - 1)]
	_container_poly.color = Color.html(paper_hex)
	_refresh_live_shelf_preview()


func try_move_vertex(idx: int, target_pos: Vector2) -> bool:
	if idx < 0 or idx >= hull_points.size():
		return false
	var clamped := Vector2(
		clampf(target_pos.x, 10.0, CANVAS_SIZE.x - 10.0),
		clampf(target_pos.y, 10.0, CANVAS_SIZE.y - 10.0)
	)
	if snap_to_grid:
		clamped = clamped.snapped(Vector2(GRID_STEP, GRID_STEP))

	var candidate: PackedVector2Array = hull_points.duplicate()
	var old_pt: Vector2 = candidate[idx]
	candidate[idx] = clamped

	if symmetry_mirror_x:
		var mirror_idx: int = _find_mirrored_vertex_index(idx, old_pt)
		if mirror_idx != -1 and mirror_idx != idx:
			candidate[mirror_idx] = Vector2(CANVAS_SIZE.x - clamped.x, clamped.y)
		elif absf(old_pt.x - CENTER_X) < 3.0:
			candidate[idx].x = CENTER_X

	if Geometry2D.triangulate_polygon(candidate).is_empty():
		_invalid_drag_flash = 0.25
		_handles_overlay.queue_redraw()
		return false

	hull_points = candidate
	_sync_polygon_visuals()
	return true


func _find_mirrored_vertex_index(source_idx: int, source_pt: Vector2) -> int:
	var expected_mirror := Vector2(CANVAS_SIZE.x - source_pt.x, source_pt.y)
	for i in range(hull_points.size()):
		if i != source_idx and hull_points[i].distance_to(expected_mirror) <= 10.0:
			return i
	return -1


func _sync_polygon_visuals() -> void:
	_container_poly.polygon = hull_points
	_container_poly.color = Color.html(paper_hex)
	_ink_outline.points = hull_points
	_twine_overlay.queue_redraw()
	_handles_overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		visible = false
		editor_cancelled.emit()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var local_pt: Vector2 = _screen_to_canvas(event.global_position)
		if event.pressed:
			for i in range(hull_points.size()):
				if hull_points[i].distance_to(local_pt) <= HANDLE_PICK_RADIUS:
					selected_vertex_idx = i
					_dragging_vertex = true
					_handles_overlay.queue_redraw()
					break
		else:
			if _dragging_vertex:
				_dragging_vertex = false
				_refresh_live_shelf_preview()
	elif event is InputEventMouseMotion and _dragging_vertex:
		snap_to_grid = Input.is_key_pressed(KEY_SHIFT)
		try_move_vertex(selected_vertex_idx, _screen_to_canvas(event.global_position))


func _process(delta: float) -> void:
	if not visible:
		return
	if _invalid_drag_flash > 0.0:
		_invalid_drag_flash = maxf(0.0, _invalid_drag_flash - delta)
		_handles_overlay.queue_redraw()


func _draw_twine_and_seal() -> void:
	if not show_twine_wrap or hull_points.size() < 3:
		return
	var bounds := Rect2(hull_points[0], Vector2.ZERO)
	for pt: Vector2 in hull_points:
		bounds = bounds.expand(pt)
	var center: Vector2 = bounds.get_center()
	var twine_col := Color(0.46, 0.36, 0.24, 0.95)
	_twine_overlay.draw_line(Vector2(bounds.position.x + 4, center.y), Vector2(bounds.end.x - 4, center.y), twine_col, 2.5)
	_twine_overlay.draw_line(Vector2(center.x, bounds.position.y + 4), Vector2(center.x, bounds.end.y - 4), twine_col, 2.5)
	_twine_overlay.draw_circle(center, 11.0, Color.html(crystal_seal_hex))
	_twine_overlay.draw_arc(center, 11.0, 0.0, TAU, 24, Color(0.12, 0.12, 0.11), 2.0)


func _draw_handles_overlay() -> void:
	# Subtle drafting grid over the 192x192 design canvas
	for gx in range(16, int(CANVAS_SIZE.x), 16):
		_handles_overlay.draw_line(Vector2(gx, 0), Vector2(gx, CANVAS_SIZE.y), Color(0.75, 0.88, 0.80, 0.12), 1.0)
	for gy in range(16, int(CANVAS_SIZE.y), 16):
		_handles_overlay.draw_line(Vector2(0, gy), Vector2(CANVAS_SIZE.x, gy), Color(0.75, 0.88, 0.80, 0.12), 1.0)
	if symmetry_mirror_x:
		_handles_overlay.draw_dashed_line(Vector2(CENTER_X, 0), Vector2(CENTER_X, CANVAS_SIZE.y), Color(0.6, 0.8, 0.7, 0.35), 1.5, 4.0)
	for i in range(hull_points.size()):
		var is_sel: bool = (i == selected_vertex_idx)
		var col := Color(0.95, 0.55, 0.2) if (_invalid_drag_flash > 0.0 and is_sel) else (Color(0.95, 0.92, 0.82) if is_sel else Color(0.45, 0.72, 0.62))
		_handles_overlay.draw_circle(hull_points[i], 5.5 if is_sel else 3.8, col)


func export_to_svg_string() -> String:
	var pts_str_arr := PackedStringArray()
	for pt: Vector2 in hull_points:
		pts_str_arr.append("%.1f,%.1f" % [pt.x, pt.y])
	return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192"><polygon points="%s" fill="%s" stroke="#1f211c" stroke-width="3.5"/></svg>' % [" ".join(pts_str_arr), paper_hex]


func commit_and_bake_packet() -> void:
	var baked_tex: ImageTexture = await _capture_clean_canvas_texture()
	var svg_markup: String = export_to_svg_string()
	if not _active_recipe_uid.is_empty():
		TextureCache.register_texture(_active_recipe_uid, baked_tex)
		packet_design_committed.emit(_active_recipe_uid, baked_tex, svg_markup)
	visible = false


func _refresh_live_shelf_preview() -> void:
	var preview_tex: ImageTexture = await _capture_clean_canvas_texture()
	for slot_rect: TextureRect in _shelf_preview_rects:
		slot_rect.texture = preview_tex


func _capture_clean_canvas_texture() -> ImageTexture:
	_grid_backdrop.visible = false
	_handles_overlay.visible = false
	_design_viewport.transparent_bg = true
	await RenderingServer.frame_post_draw
	var img: Image = _design_viewport.get_texture().get_image()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_grid_backdrop.visible = true
	_handles_overlay.visible = true
	return tex


func _screen_to_canvas(global_screen_pos: Vector2) -> Vector2:
	var local_in_container: Vector2 = global_screen_pos - _viewport_container.global_position
	var scale_ratio := Vector2(
		CANVAS_SIZE.x / maxf(1.0, _viewport_container.size.x),
		CANVAS_SIZE.y / maxf(1.0, _viewport_container.size.y)
	)
	return local_in_container * scale_ratio

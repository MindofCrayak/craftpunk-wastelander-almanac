class_name LocationStreetview
extends Node2D
## Pannable, searchable 4-layer collaged streetview for each Town location:
## Layer 0: Sky & Landscape -> Layer 1: Buildings -> Layer 2: Objects -> Layer 3: People (6-8 FPS stop-motion).

signal clue_inspected(source_name: String, clue_text: String)

const MAX_PAN_X := 150.0
const PARALLAX_FACTORS := [0.18, 0.42, 0.72, 0.95]

var _location: LocationData
var _layers: Array[Node2D] = []
var _pan_offset_x: float = 0.0
var _target_pan_x: float = 0.0
var _dragging: bool = false
var _inspected_indices: Array[int] = []


func setup(loc: LocationData) -> void:
	_location = loc
	_inspected_indices.clear()
	_rebuild_layers()


func _ready() -> void:
	for i in range(4):
		var layer_node := Node2D.new()
		layer_node.z_index = i
		add_child(layer_node)
		_layers.append(layer_node)
	if _location != null:
		_rebuild_layers()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if event.pressed:
			if event.position.x < 1020.0:
				_dragging = true
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_target_pan_x = clampf(_target_pan_x + event.relative.x, -MAX_PAN_X, MAX_PAN_X)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		_target_pan_x = 0.0


func _process(delta: float) -> void:
	var right_x: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(right_x) > 0.20:
		_target_pan_x = clampf(_target_pan_x - right_x * 260.0 * delta, -MAX_PAN_X, MAX_PAN_X)
	_pan_offset_x = lerpf(_pan_offset_x, _target_pan_x, delta * 8.0)
	for i in range(_layers.size()):
		_layers[i].position.x = _pan_offset_x * PARALLAX_FACTORS[i]


func _rebuild_layers() -> void:
	if _layers.size() < 4 or _location == null:
		return
	for l in _layers:
		for c in l.get_children():
			c.queue_free()

	var cutout_shader: Shader = load("res://src/shaders/cutout_material.gdshader")
	var matte_mat := ShaderMaterial.new()
	matte_mat.shader = cutout_shader
	matte_mat.set_shader_parameter("glossiness", 0.14)

	var gloss_mat := ShaderMaterial.new()
	gloss_mat.shader = cutout_shader
	gloss_mat.set_shader_parameter("glossiness", 0.78)

	# --- LAYER 0: Printed & Folded Street Panorama + Locked CivicPhotoPatch ---
	var pano_path: String = "res://assets/maps/ironford_streetview_bg.jpg"
	var loc_str: String = String(_location.id)
	if loc_str.contains("miremont") or loc_str.contains("bazaar"):
		pano_path = "res://assets/maps/bazaar_streetview_bg.jpg"
	elif loc_str.contains("bastion") or loc_str.contains("school"):
		pano_path = "res://assets/maps/schoolhouse_streetview_bg.jpg"
	elif loc_str.contains("void") or loc_str.contains("gas"):
		pano_path = "res://assets/maps/gas_station_streetview_bg.jpg"
	var bg_tex: Texture2D = TextureCache.load_asset_texture(pano_path)
	if bg_tex != null:
		var bg_spr := Sprite2D.new()
		bg_spr.texture = bg_tex
		bg_spr.position = Vector2(0, -40)
		bg_spr.scale = Vector2(0.85, 0.85)
		var preset_path := "res://data/materials/street_ironford_xerox.tres"
		if _location.city_name == "Miremont":
			preset_path = "res://data/materials/street_miremont_postcard.tres"
		elif _location.city_name == "Bastion Sol":
			preset_path = "res://data/materials/street_bastion_glossy.tres"
		elif _location.city_name == "Outer Void":
			preset_path = "res://data/materials/street_void_atlas.tres"
		bg_spr.material = load(preset_path)
		_layers[0].add_child(bg_spr)

		var PatchScript: GDScript = preload("res://src/components/civic_photo_patch.gd")
		var ferry_patch: Node2D = PatchScript.new()
		ferry_patch.building_id = &"ironford_ferry_terminal"
		ferry_patch.position = Vector2(210, -130)
		_layers[0].add_child(ferry_patch)
	else:
		var sky_strip := Polygon2D.new()
		sky_strip.polygon = PackedVector2Array([Vector2(-650, -360), Vector2(650, -360), Vector2(650, 40), Vector2(-650, 40)])
		sky_strip.color = Color(0.76, 0.78, 0.74, 0.65)
		sky_strip.material = matte_mat
		_layers[0].add_child(sky_strip)

	var horizon := Polygon2D.new()
	horizon.polygon = PackedVector2Array([
		Vector2(-650, 40), Vector2(-380, -35), Vector2(-120, 10),
		Vector2(180, -45), Vector2(440, 0), Vector2(650, -20),
		Vector2(650, 180), Vector2(-650, 180),
	])
	horizon.color = Color(0.46, 0.44, 0.40, 0.85)
	horizon.material = matte_mat
	_layers[0].add_child(horizon)

	# --- LAYER 1: Buildings (Archetype-specific collage silhouettes) ---
	_build_archetype_buildings(matte_mat, gloss_mat)

	# --- LAYER 2: Searchable Objects ---
	var obj_count: int = _location.searchable_clues.size()
	for idx in range(obj_count):
		var t: float = 0.5 if obj_count == 1 else float(idx) / float(obj_count - 1)
		var obj_x: float = lerpf(-390.0, 260.0, t)
		var obj_btn := Button.new()
		obj_btn.text = "[Inspect Detail %d]" % (idx + 1)
		obj_btn.position = Vector2(obj_x, -210)
		obj_btn.material = gloss_mat
		var clue_txt: String = _location.searchable_clues[idx]
		obj_btn.pressed.connect(func():
			if not _inspected_indices.has(idx):
				_inspected_indices.append(idx)
			clue_inspected.emit("Streetview Detail", clue_txt)
		)
		_layers[2].add_child(obj_btn)

	# --- LAYER 3: People (6-8 FPS Stop-Motion Paper-Doll NPCs) ---
	var torn_shader: Shader = load("res://src/shaders/torn_paper_cutout.gdshader")
	var npc_textures: Dictionary = {
		"Hector": TextureCache.load_asset_texture("res://assets/cutouts/npc_hector_morales.png"),
		"Barb": TextureCache.load_asset_texture("res://assets/cutouts/npc_barb_lindholm.png"),
		"Nadia": TextureCache.load_asset_texture("res://assets/cutouts/npc_nadia_okafor.png"),
		"Benny": TextureCache.load_asset_texture("res://assets/cutouts/npc_old_benny.png"),
		"Sal": TextureCache.load_asset_texture("res://assets/cutouts/npc_sal_brennan.png"),
	}
	var npc_count: int = _location.resident_npcs.size()
	for npc_i in range(npc_count):
		var npc_name: String = _location.resident_npcs[npc_i]
		var rig := PaperDollRig.new()
		var t_npc: float = 0.5 if npc_count == 1 else float(npc_i) / float(npc_count - 1)
		var npc_x: float = lerpf(-370.0, 350.0, t_npc)
		rig.position = Vector2(npc_x, -40.0)
		rig.target_fps = 7.0

		var matched_tex: Texture2D = null
		for key_name: String in npc_textures.keys():
			if npc_name.contains(key_name) and npc_textures[key_name] != null:
				matched_tex = npc_textures[key_name]
				break

		if matched_tex != null:
			var spr := Sprite2D.new()
			spr.texture = matched_tex
			var target_scale: float = 128.0 / maxf(1.0, float(matched_tex.get_height()))
			spr.scale = Vector2(target_scale, target_scale)
			var torn_mat := ShaderMaterial.new()
			torn_mat.shader = torn_shader
			spr.material = torn_mat
			rig.add_child(spr)
		else:
			var body := Polygon2D.new()
			body.polygon = PackedVector2Array([Vector2(-22, 60), Vector2(22, 60), Vector2(18, -28), Vector2(-18, -28)])
			body.color = Color(0.28 + 0.12 * float(npc_i), 0.24, 0.22, 1.0)
			body.material = matte_mat
			rig.add_child(body)

			var head := Polygon2D.new()
			head.polygon = PackedVector2Array([Vector2(-14, -30), Vector2(14, -30), Vector2(12, -58), Vector2(-12, -58)])
			head.color = Color(0.86, 0.80, 0.72, 1.0)
			head.material = gloss_mat
			rig.add_child(head)

		var tag := Button.new()
		tag.text = npc_name
		tag.position = Vector2(-70, -96)
		tag.pressed.connect(func():
			clue_inspected.emit(npc_name, "\"Keeping an eye on that wagon of yours, newcomer.\"")
		)
		rig.add_child(tag)
		_layers[3].add_child(rig)


func _build_archetype_buildings(matte_mat: ShaderMaterial, gloss_mat: ShaderMaterial) -> void:
	var arch: String = _location.archetype
	var b1 := Polygon2D.new()
	var b2 := Polygon2D.new()

	match arch:
		"bazaar":
			b1.polygon = PackedVector2Array([Vector2(-460, 120), Vector2(-460, -140), Vector2(-180, -180), Vector2(-140, 120)])
			b1.color = Color(0.74, 0.42, 0.28, 0.95)
			b2.polygon = PackedVector2Array([Vector2(140, 120), Vector2(160, -160), Vector2(460, -130), Vector2(460, 120)])
			b2.color = Color(0.32, 0.52, 0.56, 0.95)
		"school":
			b1.polygon = PackedVector2Array([Vector2(-420, 120), Vector2(-420, -170), Vector2(-120, -170), Vector2(-120, 120)])
			b1.color = Color(0.58, 0.28, 0.24, 0.95)
			b2.polygon = PackedVector2Array([Vector2(120, 120), Vector2(120, -210), Vector2(210, -250), Vector2(300, -210), Vector2(300, 120)])
			b2.color = Color(0.64, 0.34, 0.28, 0.95)
		"gas_station":
			b1.polygon = PackedVector2Array([Vector2(-460, -120), Vector2(420, -140), Vector2(420, -85), Vector2(-460, -70)])
			b1.color = Color(0.76, 0.62, 0.26, 0.95)
			b2.polygon = PackedVector2Array([Vector2(-280, 120), Vector2(-280, -70), Vector2(-230, -70), Vector2(-230, 120)])
			b2.color = Color(0.34, 0.32, 0.30, 0.95)
		_: # trade_sector / foundry_gate
			b1.polygon = PackedVector2Array([Vector2(-480, 120), Vector2(-480, -200), Vector2(-260, -200), Vector2(-260, 120)])
			b1.color = Color(0.30, 0.30, 0.32, 0.95)
			b2.polygon = PackedVector2Array([Vector2(180, 120), Vector2(180, -230), Vector2(280, -230), Vector2(280, 120)])
			b2.color = Color(0.36, 0.34, 0.32, 0.95)

	b1.material = matte_mat
	b2.material = gloss_mat
	_layers[1].add_child(b1)
	_layers[1].add_child(b2)

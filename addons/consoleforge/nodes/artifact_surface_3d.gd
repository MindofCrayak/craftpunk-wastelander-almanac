class_name ArtifactSurface3D
extends MeshInstance3D
## ConsoleForge v8.0 — Optional 3D World-Space Diegetic Surface.
## Manages a SubViewport with dirty-flag redraw culling (UPDATE_WHEN_VISIBLE / UPDATE_ONCE)
## and forwards RayCast3D UV hits cleanly to an embedded ArtifactCanvas2D.

@export_file("*.json") var station_path: String = ""
@export var resolution: Vector2i = Vector2i(1024, 688)
@export var enable_crt_shader: bool = false

var sub_viewport: SubViewport
var canvas_2d: ArtifactCanvas2D
var _material: StandardMaterial3D

func _ready() -> void:
	sub_viewport = SubViewport.new()
	sub_viewport.name = "ArtifactSubViewport"
	sub_viewport.size = resolution
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	sub_viewport.transparent_bg = false
	add_child(sub_viewport)

	canvas_2d = ArtifactCanvas2D.new()
	canvas_2d.name = "ArtifactCanvas2D"
	canvas_2d.station_path = station_path
	canvas_2d.auto_load = not station_path.is_empty()
	canvas_2d.dirty_changed.connect(_request_redraw)
	sub_viewport.add_child(canvas_2d)

	_material = StandardMaterial3D.new()
	_material.albedo_texture = sub_viewport.get_texture()
	_material.emission_enabled = true
	_material.emission_texture = sub_viewport.get_texture()
	_material.emission_energy_multiplier = 0.65
	material_override = _material
	_request_redraw()

func _request_redraw() -> void:
	if sub_viewport != null and is_visible_in_tree():
		sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

## Forward a world-space RayCast3D UV hit (0..1, 0..1) into the SubViewport as a mouse event.
func forward_uv_click(uv: Vector2, pressed: bool = true) -> void:
	if sub_viewport == null:
		return
	var pos := Vector2(clampf(uv.x, 0.0, 1.0) * float(resolution.x), clampf(uv.y, 0.0, 1.0) * float(resolution.y))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	sub_viewport.push_input(ev)
	_request_redraw()

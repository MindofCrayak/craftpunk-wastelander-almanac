class_name SpatialSplineMap
extends Node2D
## Shared Curve2D + PathFollow2D spatial spline engine for both Scout Harness & Workbench Drafting.
## Implements seam-handle preservation, cursor-pinned line slicing, airborne vault windows,
## and reversible SubViewport Fog-of-War (CLEAR_MODE_ONCE).

signal hazard_hit(area: Area2D)
signal tool_driven(delta_float: float)

@export var fog_size: Vector2i = Vector2i(1140, 840)

@onready var active_path: Path2D = $ActivePath
@onready var preview_line: Line2D = $ActivePath/PreviewLine
@onready var cursor: PathFollow2D = $ActivePath/Cursor
@onready var hazard_detector: Area2D = $ActivePath/Cursor/HazardDetector
@onready var cursor_visual: Polygon2D = $ActivePath/Cursor/CursorVisual
@onready var fog_viewport: SubViewport = $FogViewport
@onready var fog_brush_layer: Node2D = $FogViewport/BrushLayer

var airborne_segments: Array[Vector2] = []


func _ready() -> void:
	if active_path.curve == null:
		active_path.curve = Curve2D.new()
	if fog_viewport != null:
		fog_viewport.size = fog_size
		fog_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	if hazard_detector != null:
		hazard_detector.area_entered.connect(func(area: Area2D): hazard_hit.emit(area))


func reset_path(start_pos: Vector2) -> void:
	airborne_segments.clear()
	active_path.position = Vector2.ZERO
	var c := Curve2D.new()
	c.add_point(start_pos)
	active_path.curve = c
	cursor.progress = 0.0
	_update_preview_line()
	stamp_fog(start_pos, 64.0, true)


func append_curve(new_curve: Curve2D, angle_rad: float = 0.0, is_vault: bool = false) -> void:
	if new_curve == null or new_curve.point_count == 0:
		return
	var main_curve: Curve2D = active_path.curve
	var start_len: float = main_curve.get_baked_length()
	var anchor := Vector2.ZERO

	if main_curve.point_count > 0:
		var last_idx: int = main_curve.point_count - 1
		anchor = main_curve.get_point_position(last_idx)
		# Preserve outgoing Bezier handle at the seam so chained curves don't kink
		main_curve.set_point_out(last_idx, new_curve.get_point_out(0).rotated(angle_rad))
	else:
		main_curve.add_point(
			new_curve.get_point_position(0).rotated(angle_rad),
			Vector2.ZERO,
			new_curve.get_point_out(0).rotated(angle_rad)
		)

	for i in range(1, new_curve.point_count):
		main_curve.add_point(
			anchor + new_curve.get_point_position(i).rotated(angle_rad),
			new_curve.get_point_in(i).rotated(angle_rad),
			new_curve.get_point_out(i).rotated(angle_rad)
		)

	if is_vault:
		airborne_segments.append(Vector2(start_len, main_curve.get_baked_length()))
	_update_preview_line()


func advance_along_path(normalized_input_delta: float, speed_scale: float = 120.0) -> void:
	var max_len: float = active_path.curve.get_baked_length()
	cursor.progress = clampf(cursor.progress + normalized_input_delta * speed_scale, 0.0, max_len)
	var airborne: bool = _is_cursor_airborne(cursor.progress)
	if hazard_detector != null:
		hazard_detector.monitoring = not airborne
	if cursor_visual != null:
		cursor_visual.scale = Vector2(1.35, 1.35) if airborne else Vector2.ONE
	stamp_fog(cursor.position, 58.0, true)
	_update_preview_line()
	tool_driven.emit(normalized_input_delta)


func apply_radial_pull(attractor_global_pos: Vector2, pull_strength: float) -> void:
	var cursor_pos: Vector2 = cursor.global_position
	if cursor_pos.distance_to(attractor_global_pos) > pull_strength:
		var dir: Vector2 = (attractor_global_pos - cursor_pos).normalized()
		active_path.global_position += dir * pull_strength


func stamp_fog(local_pos: Vector2, radius: float, reveal: bool = true) -> void:
	if fog_brush_layer == null:
		return
	var stamp := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	stamp.polygon = pts
	stamp.position = local_pos
	stamp.color = Color(1.0, 1.0, 1.0, 0.25) if reveal else Color(0.0, 0.0, 0.0, 0.45)
	fog_brush_layer.add_child(stamp)
	# Keep brush layer lean
	if fog_brush_layer.get_child_count() > 140:
		fog_brush_layer.get_child(0).queue_free()


func _is_cursor_airborne(current_dist: float) -> bool:
	for seg in airborne_segments:
		if current_dist >= seg.x and current_dist <= seg.y:
			return true
	return false


func _update_preview_line() -> void:
	var baked: PackedVector2Array = active_path.curve.get_baked_points()
	if baked.size() < 2:
		preview_line.points = PackedVector2Array()
		return
	var split_idx: int = clampi(int(ceil(cursor.progress_ratio * (baked.size() - 1))), 1, baked.size() - 1)
	var remaining := PackedVector2Array([cursor.position])
	remaining.append_array(baked.slice(split_idx))
	preview_line.points = remaining

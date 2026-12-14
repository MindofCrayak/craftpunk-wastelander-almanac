extends CanvasLayer
## Autoload PaperTransition: crumples the current screen into a paper ball,
## executes a scene/phase swap underneath, and unfurls the new page flat.

signal transition_midpoint_reached()
signal transition_finished()

var _crumple_rect: ColorRect
var _is_busy: bool = false


func _ready() -> void:
	layer = 95
	_crumple_rect = ColorRect.new()
	_crumple_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crumple_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crumple_rect.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/shaders/paper_ball_unfurl.gdshader")
	_crumple_rect.material = mat
	add_child(_crumple_rect)
	_set_shader_params(0.0, 0.0, 0.0)


func transition_with_callback(midpoint_action: Callable) -> void:
	if _is_busy:
		if midpoint_action.is_valid():
			midpoint_action.call()
		return
	_is_busy = true
	_crumple_rect.visible = true
	_crumple_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var mat := _crumple_rect.material as ShaderMaterial

	var tw_in := create_tween().set_parallel(true)
	tw_in.tween_method(func(v: float): mat.set_shader_parameter("crumple_progress", v), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_in.tween_method(func(v: float): mat.set_shader_parameter("wrinkle_memory", v), 0.0, 1.0, 0.30)
	tw_in.tween_method(func(v: float): mat.set_shader_parameter("tape_progress", v), 0.0, 1.0, 0.20).set_delay(0.10)
	await tw_in.finished

	if midpoint_action.is_valid():
		midpoint_action.call()
	transition_midpoint_reached.emit()
	await get_tree().process_frame

	var tw_out := create_tween()
	tw_out.tween_method(func(v: float): mat.set_shader_parameter("tape_progress", v), 1.0, 0.0, 0.12)
	tw_out.tween_method(func(v: float): mat.set_shader_parameter("crumple_progress", v), 1.0, 0.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_out.tween_method(func(v: float): mat.set_shader_parameter("wrinkle_memory", v), 1.0, 0.0, 0.22)
	await tw_out.finished

	_set_shader_params(0.0, 0.0, 0.0)
	_crumple_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crumple_rect.visible = false
	_is_busy = false
	transition_finished.emit()


func _set_shader_params(crumple: float, tape: float, wrinkle: float) -> void:
	var mat := _crumple_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("crumple_progress", crumple)
		mat.set_shader_parameter("tape_progress", tape)
		mat.set_shader_parameter("wrinkle_memory", wrinkle)

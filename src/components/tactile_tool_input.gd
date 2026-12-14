class_name TactileToolInput
extends Node2D
## Unified Mouse + Day-1 Controller Crank/Trigger adapter.
## Emits normalized 0.0 -> 1.0 work deltas for both Workbench cranks and Scout dials.

signal tool_driven(normalized_delta: float)

enum ToolMode { ROTARY_CRANK, ANALOG_PUMP }

@export var mode: ToolMode = ToolMode.ROTARY_CRANK
@export var stick_deadzone: float = 0.22
@export var pump_action: StringName = &"interact"

var _is_mouse_dragging: bool = false
var _prev_mouse_angle: float = 0.0
var _prev_stick_angle: float = 0.0
var _stick_engaged: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if mode != ToolMode.ROTARY_CRANK:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_mouse_dragging = event.pressed
		if _is_mouse_dragging:
			_prev_mouse_angle = (get_global_mouse_position() - global_position).angle()
	elif event is InputEventMouseMotion and _is_mouse_dragging:
		var curr_angle: float = (get_global_mouse_position() - global_position).angle()
		var delta_angle: float = angle_difference(_prev_mouse_angle, curr_angle)
		_prev_mouse_angle = curr_angle
		if delta_angle > 0.0:
			rotation += delta_angle
			tool_driven.emit(delta_angle / TAU)


func _process(delta: float) -> void:
	if mode == ToolMode.ROTARY_CRANK:
		var stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		)
		if stick.length() >= stick_deadzone:
			var curr_angle: float = stick.angle()
			if _stick_engaged:
				var delta_angle: float = angle_difference(_prev_stick_angle, curr_angle)
				if delta_angle > 0.0:
					rotation += delta_angle
					tool_driven.emit(delta_angle / TAU)
			_prev_stick_angle = curr_angle
			_stick_engaged = true
		else:
			_stick_engaged = false
	else:
		var strength: float = Input.get_action_strength(pump_action)
		if strength > 0.05:
			tool_driven.emit(strength * delta)

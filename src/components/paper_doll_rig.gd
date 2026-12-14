class_name PaperDollRig
extends Node2D
## Animates child joint nodes at a stop-motion 6-8 FPS cadence for magazine-cutout motion.

@export var target_fps: float = 7.0
@export var sway_amplitude_deg: float = 4.0
@export var bob_amplitude_px: float = 3.0

var _accum: float = 0.0
var _step_time: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	_base_y = position.y


func _process(delta: float) -> void:
	_accum += delta
	var frame_duration: float = 1.0 / maxf(1.0, target_fps)
	if _accum < frame_duration:
		return
	_accum -= frame_duration
	_step_time += frame_duration

	rotation_degrees = sin(_step_time * 3.2) * sway_amplitude_deg
	position.y = _base_y + absf(sin(_step_time * 3.2)) * -bob_amplitude_px

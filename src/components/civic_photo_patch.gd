class_name CivicPhotoPatch
extends Node2D
## Glued-on paper cutout patch locked to the printed street photo layer.
## Shows Sharpie-defaced derelict slips before rebuild, then plays a tactile slap-on
## and masking-tape tween when a Civic Rebuild stage or Option A/B/C vision is active.

@export var building_id: StringName = &"ironford_ferry_terminal"

var _patch_card: PanelContainer
var _patch_label: Label
var _tape_tl: ColorRect
var _tape_br: ColorRect


func _ready() -> void:
	_build_visual()
	PinboardTracker.pinboard_updated.connect(_on_pinboard_updated)
	refresh_visual_patch(false)


func _on_pinboard_updated() -> void:
	refresh_visual_patch(true)


func _build_visual() -> void:
	# Soft 4px paper contact shadow
	var shadow := ColorRect.new()
	shadow.position = Vector2(-92, -32)
	shadow.size = Vector2(192, 72)
	shadow.color = Color(0.06, 0.06, 0.05, 0.38)
	add_child(shadow)

	_patch_card = PanelContainer.new()
	_patch_card.position = Vector2(-96, -36)
	_patch_card.custom_minimum_size = Vector2(192, 72)
	add_child(_patch_card)

	_patch_label = Label.new()
	_patch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_patch_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_patch_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patch_card.add_child(_patch_label)

	# Translucent beige masking-tape corners
	_tape_tl = ColorRect.new()
	_tape_tl.position = Vector2(-104, -40)
	_tape_tl.size = Vector2(36, 12)
	_tape_tl.rotation_degrees = -28.0
	_tape_tl.color = Color(0.92, 0.87, 0.71, 0.88)
	add_child(_tape_tl)

	_tape_br = ColorRect.new()
	_tape_br.position = Vector2(68, 28)
	_tape_br.size = Vector2(36, 12)
	_tape_br.rotation_degrees = -28.0
	_tape_br.color = Color(0.92, 0.87, 0.71, 0.88)
	add_child(_tape_br)


func refresh_visual_patch(animate_if_new: bool) -> void:
	if not PinboardTracker.civic_projects.has(building_id):
		visible = false
		return
	visible = true
	var bldg: Resource = PinboardTracker.civic_projects[building_id]
	var state_token := "derelict"
	var show_tape := false

	if bldg.current_stage >= bldg.stages.size():
		state_token = "complete"
		show_tape = true
		if bldg.is_adaptive_reuse and bldg.rebuilt_choice_id != "":
			var chosen: Dictionary = bldg.option_choices[bldg.rebuilt_choice_id]
			_patch_label.text = "[REBUILT] " + String(chosen["title"])
		else:
			_patch_label.text = "[RESTORED] " + bldg.display_name
	elif bldg.is_adaptive_reuse and bldg.rebuilt_choice_id != "":
		state_token = "charter_" + bldg.rebuilt_choice_id
		show_tape = true
		_patch_label.text = "BLUEPRINT TAPED: Option %s" % bldg.rebuilt_choice_id
	elif bldg.current_stage > 0:
		state_token = "stage_%d" % bldg.current_stage
		show_tape = true
		_patch_label.text = "SCAFFOLDING: Stage %d" % (bldg.current_stage + 1)
	else:
		_patch_label.text = "CLOSED BY VANCE\n[Derelict — See Civic Tab]"

	_tape_tl.visible = show_tape
	_tape_br.visible = show_tape

	var seen_key := "patch_seen_" + String(building_id)
	var last_seen := String(WorldLedger.get_flag(seen_key, "derelict"))
	if show_tape and last_seen != state_token:
		WorldLedger.set_flag(seen_key, state_token)
		if animate_if_new:
			_play_slap_and_tape_tween()


func _play_slap_and_tape_tween() -> void:
	scale = Vector2(1.18, 1.18)
	rotation_degrees = randf_range(-4.5, 4.5)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.14)
	tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation_degrees", randf_range(-1.4, 1.4), 0.24)

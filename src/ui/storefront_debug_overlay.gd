class_name StorefrontDebugOverlay
extends CanvasLayer
## Developer Economy Telemetry HUD (F3 Toggle | Shift+F3 Interactive Cheats).
## Enforces MOUSE_FILTER_IGNORE when cheats are hidden so it never blocks clicks.

const MAX_LOG_LINES: int = 12

var _root_panel: PanelContainer
var _modifiers_richtext: RichTextLabel
var _shelves_richtext: RichTextLabel
var _trace_log_richtext: RichTextLabel
var _cheat_toolbar: HBoxContainer

var _trace_buffer: Array[String] = []
var _refresh_accum: float = 0.0
var _interactive_cheats_enabled: bool = false
var _get_telemetry_cb: Callable


func _ready() -> void:
	layer = 90
	add_to_group("economy_debug_overlay")
	visible = false
	_build_ui()
	_set_overlay_mouse_passthrough(true)


func set_telemetry_provider(cb: Callable) -> void:
	_get_telemetry_cb = cb


func _build_ui() -> void:
	_root_panel = PanelContainer.new()
	_root_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_root_panel.offset_left = 40
	_root_panel.offset_right = -40
	_root_panel.offset_top = 64
	_root_panel.offset_bottom = 440
	add_child(_root_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	_root_panel.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	m.add_child(vbox)

	var top_split := HBoxContainer.new()
	top_split.add_theme_constant_override("separation", 16)
	vbox.add_child(top_split)

	_modifiers_richtext = RichTextLabel.new()
	_modifiers_richtext.bbcode_enabled = true
	_modifiers_richtext.custom_minimum_size = Vector2(540, 140)
	_modifiers_richtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_split.add_child(_modifiers_richtext)

	_shelves_richtext = RichTextLabel.new()
	_shelves_richtext.bbcode_enabled = true
	_shelves_richtext.custom_minimum_size = Vector2(540, 140)
	_shelves_richtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_split.add_child(_shelves_richtext)

	_trace_log_richtext = RichTextLabel.new()
	_trace_log_richtext.bbcode_enabled = true
	_trace_log_richtext.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_trace_log_richtext)

	_cheat_toolbar = HBoxContainer.new()
	var rep_minus := Button.new()
	rep_minus.text = "Trust -1"
	rep_minus.pressed.connect(func(): GameState.ironford_trust = maxi(0, GameState.ironford_trust - 1); _refresh_telemetry())
	var rep_plus := Button.new()
	rep_plus.text = "Trust +1"
	rep_plus.pressed.connect(func(): GameState.ironford_trust += 1; _refresh_telemetry())
	var sub_plus := Button.new()
	sub_plus.text = "+5 Subscribers"
	sub_plus.pressed.connect(func(): GameState.subscribers += 5; _refresh_telemetry())
	_cheat_toolbar.add_child(rep_minus)
	_cheat_toolbar.add_child(rep_plus)
	_cheat_toolbar.add_child(sub_plus)
	vbox.add_child(_cheat_toolbar)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if event.shift_pressed:
			visible = true
			_interactive_cheats_enabled = not _interactive_cheats_enabled
			_set_overlay_mouse_passthrough(not _interactive_cheats_enabled)
		else:
			visible = not visible
			if not visible:
				_interactive_cheats_enabled = false
				_set_overlay_mouse_passthrough(true)
		_refresh_telemetry()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.25:
		_refresh_accum = 0.0
		_refresh_telemetry()


func record_decision_trace(category: String, detail: String) -> void:
	var color_hex: String = "#a8d5ba"
	match category:
		"WALK_AWAY", "REC_TIMEOUT":
			color_hex = "#e07a5f"
		"REC_SOLVER":
			color_hex = "#c3a6ff"
		"PASS_BY":
			color_hex = "#9aa5a0"
	var stamp: String = "D%d" % CalendarSystem.day
	_trace_buffer.push_front("[color=%s][%s | %s][/color] %s" % [color_hex, stamp, category, detail])
	if _trace_buffer.size() > MAX_LOG_LINES:
		_trace_buffer.resize(MAX_LOG_LINES)
	if visible:
		_trace_log_richtext.text = "[b]DECISION & SOLVER TRACE[/b]\n" + "\n".join(_trace_buffer)


func _refresh_telemetry() -> void:
	var data: Dictionary = _get_telemetry_cb.call() if _get_telemetry_cb.is_valid() else {}
	var hype_rem: float = float(data.get("hype_timer", 0.0))
	var markup: float = float(data.get("markup", 1.0))
	var dilation: float = float(data.get("dilation", 1.0))

	_modifiers_richtext.text = (
		"[b]STOREFRONT TELEMETRY (F3 Toggle | Shift+F3 Cheats)[/b]\n"
		+ "• Ironford Trust: [b]%d[/b] | Markup: [b]%.2fx[/b] | Dilation: [b]%.2fx[/b]\n" % [GameState.ironford_trust, markup, dilation]
		+ "• Crowd Hype: [b]%s[/b] | Foot Traffic Bonus: [b]+%.0f%%[/b]\n" % [
			("%.1fs" % hype_rem) if hype_rem > 0.0 else "Inactive",
			GameState.get_total_foot_traffic_bonus() * 100.0,
		]
		+ "• People vs Money: [b]%+d[/b] | Subscribers: [b]%d[/b]" % [GameState.people_vs_money_score, GameState.subscribers]
	)

	var shelf_lines := PackedStringArray(["[b]LIVE SHELF STOCK & APPEAL[/b]"])
	for i in range(GameState.MAX_SHELF_SLOTS):
		var bp_id: StringName = GameState.shelf_slots[i]
		if bp_id == &"":
			shelf_lines.append("Slot %d: [color=#888888]Empty[/color]" % (i + 1))
			continue
		var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
		var stock: int = GameState.get_crafted_count(bp_id)
		var decor_mult: float = GameState.get_decor_genre_multiplier(bp.genre) if bp != null else 1.0
		shelf_lines.append("Slot %d [%s] Stock:%d | Price:%d¢ | Decor:%.2fx" % [
			i + 1, bp.display_name if bp != null else String(bp_id), stock,
			roundi(float(bp.base_price) * markup * decor_mult) if bp != null else 0, decor_mult
		])
	_shelves_richtext.text = "\n".join(shelf_lines)
	_trace_log_richtext.text = "[b]DECISION & SOLVER TRACE[/b]\n" + "\n".join(_trace_buffer)


func _set_overlay_mouse_passthrough(ignore_input: bool) -> void:
	_cheat_toolbar.visible = not ignore_input
	var mode: Control.MouseFilter = Control.MOUSE_FILTER_IGNORE if ignore_input else Control.MOUSE_FILTER_PASS
	_root_panel.mouse_filter = mode
	_modifiers_richtext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelves_richtext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace_log_richtext.mouse_filter = Control.MOUSE_FILTER_IGNORE

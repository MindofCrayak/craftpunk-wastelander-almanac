class_name ArtifactCanvas2D
extends Control
## ConsoleForge v8.0 — Native Pure-GDScript 2D Pull-Out Overlay Renderer.
## Renders Schema 3.0 .station.json artifacts natively via Godot Control nodes.
## First-class Pixel Art + Modern Lighting support (TEXTURE_FILTER_NEAREST, NinePatchRect,
## pixel-snapped transforms, canvas_items compatible for PointLight2D / bloom).
## Zero WebViews, zero external dependencies.

signal card_selected(card_id: String, card_data: Dictionary)
signal deck_updated(zone: String, items: Array)
signal cassette_inserted(cassette_id: String, app_id: String)
signal attachment_toggled(port_id: String, part_id: String, plugged: bool)
signal clue_discovered(clue_id: String, detail: String)
signal drawer_toggled(drawer_id: String, is_open: bool, is_locked: bool)
signal message_sent(sender: String, text: String)
signal action_triggered(widget_id: String, command: String, payload: Dictionary)
signal audio_cue_requested(cue_id: String, widget_id: String)
signal dirty_changed()

@export_file("*.json") var station_path: String = ""
@export var auto_load: bool = true
@export var motion_enabled: bool = true
@export var clean_reader_hotkey: Key = KEY_R

var station: Dictionary = {}
var active_layer: String = "L1"
var signal_bus: CFSignalBus = CFSignalBus.new()
var inventory: CFInventoryStore = CFInventoryStore.new()
var rule_engine: CFRuleEngine
var clean_reader: CFCleanReaderOverlay
var live_messages: Array[String] = []
var focus_order: Array[String] = []

var _stage_root: Control
var _controls_by_id: Dictionary = {}
var _drawer_states: Dictionary = {}
var _scroll_offsets: Dictionary = {}
var _dirty: bool = true

func _ready() -> void:
	rule_engine = CFRuleEngine.new(signal_bus)
	rule_engine.motion_enabled = motion_enabled
	signal_bus.signal_published.connect(_on_signal_published)
	inventory.attachment_changed.connect(_on_attachment_changed)
	inventory.cassette_changed.connect(_on_cassette_changed)
	inventory.inventory_changed.connect(_mark_dirty)

	_stage_root = Control.new()
	_stage_root.name = "StageRoot"
	add_child(_stage_root)

	clean_reader = CFCleanReaderOverlay.new()
	clean_reader.name = "CleanReaderOverlay"
	add_child(clean_reader)

	if auto_load and not station_path.is_empty():
		load_station_file(station_path)

func _process(delta: float) -> void:
	if rule_engine != null:
		rule_engine.tick(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == clean_reader_hotkey:
			toggle_clean_reader()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and clean_reader.visible:
			clean_reader.visible = false
			get_viewport().set_input_as_handled()

func load_station_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		push_error("ConsoleForge: station file not found: " + path)
		return ERR_FILE_NOT_FOUND
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_error("ConsoleForge: invalid JSON in " + path)
		return ERR_PARSE_ERROR
	load_station_dict(parsed)
	return OK

func load_station_dict(data: Dictionary) -> void:
	station = data.duplicate(true)
	signal_bus.reset()
	inventory.reset(station.get("inventory", []))
	rule_engine.configure(station.get("rules", []), station.get("macros", []))
	_drawer_states.clear()
	_scroll_offsets.clear()

	# Pixel + Modern Lighting support: enforce TEXTURE_FILTER_NEAREST & pixel-snapped transforms
	var is_pixel: bool = str(station.get("renderStyle", "smooth")) == "pixel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	_stage_root.texture_filter = texture_filter

	var vp: Dictionary = station.get("viewports", {}).get("desktop", { "w": 468, "h": 840 })
	var sz := Vector2(float(vp.get("w", 468)), float(vp.get("h", 840)))
	custom_minimum_size = sz
	_stage_root.size = sz

	_rebuild_layer(active_layer)
	_mark_dirty()

func toggle_clean_reader() -> void:
	if not clean_reader.visible:
		clean_reader.populate(station, inventory, live_messages)
	clean_reader.visible = not clean_reader.visible

func push_live_message(sender: String, text: String) -> void:
	live_messages.append("%s: %s" % [sender, text])
	signal_bus.publish("webhook.message", false, "webhook")
	signal_bus.publish("webhook.message", true, "webhook")
	signal_bus.publish("webhook.last_text", text, "webhook")
	message_sent.emit(sender, text)
	_mark_dirty()
	_rebuild_layer(active_layer)

func insert_cassette_by_class(cassette_class: String) -> bool:
	var tape: Dictionary = inventory.get_by_id(cassette_class)
	if tape.is_empty():
		tape = CFPartRegistry.create_part_instance(cassette_class)
	else:
		tape = inventory.take(cassette_class)
	var ok: bool = inventory.insert_cassette(tape, signal_bus)
	if ok:
		audio_cue_requested.emit("heavy_clunk", "cassette_bay")
		_rebuild_layer(active_layer)
	return ok

func toggle_attachment(port_id: String, part_class: String) -> bool:
	if inventory.plugged_ports.has(port_id):
		var ok_unplug: bool = inventory.plug_port(port_id, {}, signal_bus)
		if ok_unplug:
			audio_cue_requested.emit("cover_flip", port_id)
			_rebuild_layer(active_layer)
		return ok_unplug
	var part: Dictionary = inventory.get_by_id(part_class)
	if part.is_empty():
		part = CFPartRegistry.create_part_instance(part_class)
	else:
		part = inventory.take(part_class)
	var ok_plug: bool = inventory.plug_port(port_id, part, signal_bus)
	if ok_plug:
		audio_cue_requested.emit("heavy_clunk", port_id)
		_rebuild_layer(active_layer)
	return ok_plug

func _rebuild_layer(layer_id: String) -> void:
	for child in _stage_root.get_children():
		child.queue_free()
	_controls_by_id.clear()

	var layer: Dictionary = station.get("layers", {}).get(layer_id, {})
	var is_pixel: bool = str(station.get("renderStyle", "smooth")) == "pixel"

	# Chassis / Enclosure Panel
	var chassis := Panel.new()
	chassis.name = "Chassis"
	chassis.set_anchors_preset(Control.PRESET_FULL_RECT)
	chassis.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.14), Color(0.27, 0.90, 0.82), 2, 0 if is_pixel else 10))
	_stage_root.add_child(chassis)

	var widgets: Array = layer.get("widgets", [])
	for w in widgets:
		if not (w is Dictionary):
			continue
		var ctrl: Control = _build_widget(w, is_pixel)
		if ctrl == null:
			continue
		var r: Dictionary = w.get("rect", { "x": 0, "y": 0, "w": 120, "h": 48 })
		ctrl.position = Vector2(roundf(float(r.get("x", 0))), roundf(float(r.get("y", 0))))
		ctrl.size = Vector2(roundf(float(r.get("w", 120))), roundf(float(r.get("h", 48))))
		ctrl.texture_filter = texture_filter
		_stage_root.add_child(ctrl)
		_controls_by_id[str(w.get("id", ""))] = ctrl

	focus_order = CFFocusGraph.wire_controls(widgets, _controls_by_id)
	if not focus_order.is_empty() and _controls_by_id.has(focus_order[0]):
		_controls_by_id[focus_order[0]].grab_focus()
	_mark_dirty()

func _build_widget(w: Dictionary, is_pixel: bool) -> Control:
	var wtype: String = str(w.get("type", ""))
	var wid: String = str(w.get("id", "widget"))
	var radius: int = 0 if is_pixel else 6

	if wtype in ["nameplate", "digital_label"]:
		var pnl := PanelContainer.new()
		pnl.add_theme_stylebox_override("panel", _make_panel_style(Color.from_string(str(w.get("bgSolid", "#45e6d2")), Color(0.27, 0.90, 0.82)), Color(0.05, 0.08, 0.10), 1, radius))
		var lbl := Label.new()
		lbl.text = str(w.get("text", w.get("displayName", wid)))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color.from_string(str(w.get("fg", "#061414")), Color(0.03, 0.08, 0.08)))
		pnl.add_child(lbl)
		return pnl

	if wtype in ["button", "toggle_switch", "guarded_toggle", "estop"]:
		var btn := Button.new()
		btn.text = str(w.get("label", w.get("displayName", wid)))
		btn.toggle_mode = bool(w.get("toggle", wtype == "toggle_switch"))
		btn.pressed.connect(func() -> void:
			audio_cue_requested.emit(str(w.get("audioCueId", "relay_click")), wid)
			if w.has("emits") and w["emits"] is Array:
				signal_bus.publish_many(w["emits"], btn.button_pressed if btn.toggle_mode else true, wid)
			var cmd: String = str(w.get("action", {}).get("hudCommand", wid.to_upper()))
			action_triggered.emit(wid, cmd, { "pressed": btn.button_pressed })
		)
		return btn

	if wtype in ["thumbwheel", "slider", "stepper_rocker", "radial_dial"]:
		var box := HBoxContainer.new()
		var dec := Button.new(); dec.text = "◀"
		var val_lbl := Label.new(); val_lbl.text = str(w.get("displayName", "WHEEL")); val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var inc := Button.new(); inc.text = "▶"
		var ch: String = str(w.get("channel", wid))
		var step_fn := func(delta: int) -> void:
			var cur: int = int(signal_bus.get_channel(ch, 0)) + delta
			signal_bus.set_channel(ch, cur)
			val_lbl.text = "%s: %d" % [str(w.get("label", ch)).to_upper(), cur]
			audio_cue_requested.emit("key_tick", wid)
			action_triggered.emit(wid, "NAV_STEP", { "channel": ch, "delta": delta, "value": cur })
		dec.pressed.connect(func() -> void: step_fn.call(-1))
		inc.pressed.connect(func() -> void: step_fn.call(1))
		box.add_child(dec); box.add_child(val_lbl); box.add_child(inc)
		return box

	if wtype == "nav_pad":
		var grid := GridContainer.new()
		grid.columns = 3
		for entry in [["", ""], ["▲", "up"], ["", ""], ["◀", "left"], [str(w.get("okLabel", "OK")), "ok"], ["▶", "right"], ["", ""], ["▼", "down"], ["", ""]]:
			if entry[0] == "":
				grid.add_child(Control.new())
			else:
				var b := Button.new()
				b.text = entry[0]
				var dir: String = entry[1]
				b.pressed.connect(func() -> void:
					audio_cue_requested.emit("key_tick", wid)
					action_triggered.emit(wid, "DPAD_" + dir.to_upper(), { "dir": dir })
				)
				grid.add_child(b)
		return grid

	if wtype == "radio_bank":
		var hb := HBoxContainer.new()
		var labels: Array = w.get("labels", ["A", "B", "C"])
		var ch: String = str(w.get("channel", wid))
		for idx in range(labels.size()):
			var tb := Button.new()
			tb.text = str(labels[idx])
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.pressed.connect(func() -> void:
				signal_bus.set_channel(ch, idx, str(labels[idx]))
				audio_cue_requested.emit("key_tick", wid)
				action_triggered.emit(wid, "TAB_SELECT", { "channel": ch, "index": idx, "label": str(labels[idx]) })
			)
			hb.add_child(tb)
		return hb

	if wtype == "inventory_grid":
		var pnl := PanelContainer.new()
		pnl.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.11), Color(0.27, 0.90, 0.82), 2, radius))
		var vb := VBoxContainer.new()
		pnl.add_child(vb)
		var hdr := Label.new()
		hdr.text = "%s (%d items)" % [str(w.get("displayName", "BAG / DECK")), inventory.items.size()]
		vb.add_child(hdr)
		var grid := GridContainer.new()
		grid.columns = int(w.get("cols", 3))
		vb.add_child(grid)
		for it in inventory.items:
			var iid: String = str(it.get("itemId", it.get("id", "")))
			var zone: String = str(inventory.zone_map.get(iid, "BAG"))
			var cb := Button.new()
			cb.text = "%s\n[%s]" % [str(it.get("name", iid)), zone]
			cb.pressed.connect(func() -> void:
				card_selected.emit(iid, it)
				if bool(w.get("binderMode", false)):
					var next_zone: String = "BINDER" if zone == "BAG" else ("DECK" if zone == "BINDER" else "BAG")
					inventory.move_to_zone(iid, next_zone)
					deck_updated.emit(next_zone, inventory.items_in_zone(next_zone))
					audio_cue_requested.emit("heavy_clunk", wid)
					_rebuild_layer(active_layer)
			)
			grid.add_child(cb)
		return pnl

	if wtype == "desk_drawer":
		var st: Dictionary = _drawer_states.get(wid, { "open": bool(w.get("startOpen", false)), "locked": bool(w.get("locked", false)) })
		_drawer_states[wid] = st
		var btn := Button.new()
		btn.text = "%s [%s]" % [str(w.get("label", "DESK DRAWER")), "LOCKED" if st["locked"] else ("OPEN" if st["open"] else "CLOSED")]
		btn.pressed.connect(func() -> void:
			if st["locked"]:
				var key_id: String = str(w.get("lockKeyId", ""))
				if (not key_id.is_empty() and not inventory.get_by_id(key_id).is_empty()) or bool(signal_bus.get_topic(str(w.get("unlockTopic", "")), false)):
					st["locked"] = false
					signal_bus.publish("drawer." + wid + ".unlocked", true, wid)
				else:
					audio_cue_requested.emit("deny", wid)
					return
			st["open"] = not bool(st["open"])
			signal_bus.publish("drawer." + wid + ".open", st["open"], wid)
			drawer_toggled.emit(wid, st["open"], st["locked"])
			audio_cue_requested.emit("heavy_clunk" if st["open"] else "cover_flip", wid)
			_rebuild_layer(active_layer)
		)
		return btn

	if wtype == "port_socket":
		var port_cls: String = str(w.get("portClass", "usb_c"))
		var plugged: Dictionary = inventory.plugged_ports.get(wid, {})
		var btn := Button.new()
		btn.text = "%s: %s" % [str(w.get("label", wid)), str(plugged.get("label", "EMPTY"))]
		btn.pressed.connect(func() -> void:
			if not plugged.is_empty():
				inventory.plug_port(wid, {}, signal_bus)
			else:
				for it in inventory.items:
					if CFPartRegistry.part_fits_socket(it, port_cls):
						var taken: Dictionary = inventory.take(str(it.get("itemId", it.get("id", ""))))
						inventory.plug_port(wid, taken, signal_bus)
						break
			_rebuild_layer(active_layer)
		)
		return btn

	# Display / Book / Scroll / Ledger / WebhookFeed / DeskCubby / Keypad fallback panel
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.10, 0.13), Color(0.24, 0.39, 0.48), 2, radius))
	var rlbl := Label.new()
	rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rlbl.text = str(w.get("customHeader", w.get("header", w.get("title", w.get("displayName", wid)))))
	panel.add_child(rlbl)
	return panel

func _make_panel_style(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(6)
	return s

func _on_signal_published(_topic: String, _value: Variant) -> void:
	if rule_engine != null:
		rule_engine.evaluate()
	_mark_dirty()

func _on_attachment_changed(port_id: String, part_id: String, plugged: bool) -> void:
	attachment_toggled.emit(port_id, part_id, plugged)
	if plugged and part_id == "att_uv_card_scanner":
		clue_discovered.emit("uv_watermark", "UV Card-Authenticator revealed genuine Cryptid holographic seal.")

func _on_cassette_changed(cassette_id: String, app_id: String) -> void:
	cassette_inserted.emit(cassette_id, app_id)

func _mark_dirty() -> void:
	_dirty = true
	dirty_changed.emit()

func consume_dirty() -> bool:
	var was: bool = _dirty
	_dirty = false
	return was

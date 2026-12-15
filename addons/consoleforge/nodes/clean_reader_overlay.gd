class_name CFCleanReaderOverlay
extends PanelContainer
## ConsoleForge v8.0 — Native Godot 4 Clean Reader Hybrid Accessibility Overlay.
## PanelContainer + RichTextLabel + font-scale slider (16..38px), toggled via R or API.

signal closed()

var _title_label: Label
var _size_slider: HSlider
var _size_value: Label
var _rich_text: RichTextLabel
var _font_px: int = 22

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.08, 0.96)
	style.border_color = Color(0.27, 0.90, 0.82, 0.85)
	style.set_border_width_all(2)
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	vbox.add_child(bar)

	_title_label = Label.new()
	_title_label.text = "CLEAN READER"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_color_override("font_color", Color(0.27, 0.90, 0.82))
	bar.add_child(_title_label)

	var lbl := Label.new()
	lbl.text = "Text Size:"
	bar.add_child(lbl)

	_size_slider = HSlider.new()
	_size_slider.min_value = 16
	_size_slider.max_value = 38
	_size_slider.step = 2
	_size_slider.value = _font_px
	_size_slider.custom_minimum_size = Vector2(120, 24)
	_size_slider.value_changed.connect(_on_size_changed)
	bar.add_child(_size_slider)

	_size_value = Label.new()
	_size_value.text = "%dpx" % _font_px
	bar.add_child(_size_value)

	var close_btn := Button.new()
	close_btn.text = "Close (R / Esc)"
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	bar.add_child(close_btn)

	_rich_text = RichTextLabel.new()
	_rich_text.bbcode_enabled = true
	_rich_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rich_text.add_theme_font_size_override("normal_font_size", _font_px)
	_rich_text.add_theme_font_size_override("bold_font_size", _font_px + 2)
	vbox.add_child(_rich_text)

func _on_size_changed(val: float) -> void:
	_font_px = int(val)
	_size_value.text = "%dpx" % _font_px
	_rich_text.add_theme_font_size_override("normal_font_size", _font_px)
	_rich_text.add_theme_font_size_override("bold_font_size", _font_px + 2)

func populate(station: Dictionary, inventory: CFInventoryStore, live_messages: Array[String] = []) -> void:
	var title: String = str(station.get("title", "Artifact"))
	_title_label.text = "CLEAN READER — " + title
	var bb: PackedStringArray = []
	bb.append("[b][color=#45e6d2]%s[/color][/b] (%s)\n" % [title, str(station.get("archetype", "console"))])

	var layers: Dictionary = station.get("layers", {})
	var l1: Dictionary = layers.get("L1", {})
	for w in l1.get("widgets", []):
		if not (w is Dictionary):
			continue
		var wtype: String = str(w.get("type", ""))
		var wname: String = str(w.get("displayName", w.get("title", w.get("label", w.get("id", "Widget")))))
		if wtype == "book_spread":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b]" % wname)
			for pg in w.get("pages", []):
				bb.append("• %s: %s" % [str(pg.get("title", "Page")), "[MISSING PAGE]" if bool(pg.get("missing", false)) else str(pg.get("body", ""))])
		elif wtype == "scroll_letter":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b]\n%s" % [str(w.get("heading", wname)), str(w.get("body", ""))])
		elif wtype == "ledger_table":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b]" % wname)
			for row in w.get("rows", []):
				bb.append("• %s | %s | %s [%s]" % [str(row.get("id", "")), str(row.get("name", "")), str(row.get("amount", "")), str(row.get("stamp", ""))])
		elif wtype == "desk_drawer":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b] (%s)" % [wname, "LOCKED" if bool(w.get("locked", false)) else "UNLOCKED"])
			for it in w.get("items", []):
				bb.append("• %s — %s" % [str(it.get("name", it.get("label", "Item"))), str(it.get("lore", ""))])
		elif wtype == "desk_cubby":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b]" % str(w.get("header", wname)))
			for sl in w.get("slots", []):
				var it: Variant = sl.get("item", null)
				var desc: String = str(it.get("name", "Item")) if it is Dictionary else "Empty"
				bb.append("• %s: %s" % [str(sl.get("label", "Slot")), desc])
		elif wtype == "webhook_feed":
			bb.append("\n[b][color=#ffb02e]%s[/color][/b]" % str(w.get("header", wname)))
			for m in w.get("messages", []):
				bb.append("• %s: %s" % [str(m.get("sender", "MSG")), str(m.get("text", ""))])
		elif wtype == "nameplate" and not str(w.get("text", "")).is_empty():
			bb.append("• [b]%s[/b]" % str(w.get("text", "")))

	if not live_messages.is_empty():
		bb.append("\n[b][color=#45e6d2]LIVE MESSAGES[/color][/b]")
		for lm in live_messages:
			bb.append("• %s" % lm)

	if inventory != null and not inventory.items.is_empty():
		bb.append("\n[b][color=#45e6d2]INVENTORY & CARDS[/color][/b]")
		for it in inventory.items:
			bb.append("• %s (x%d) — %s" % [str(it.get("name", it.get("id", "Item"))), int(it.get("qty", 1)), str(it.get("lore", ""))])

	_rich_text.text = "\n".join(bb)

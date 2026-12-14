class_name AlmanacPrimerReader
extends VBoxContainer
## Flag-aware Primer page binder for the front section of the Wastelander Almanac.

const PRIMER_JSON_PATH: String = "res://data/almanac/almanac_primer.json"
const OwlParserScript: GDScript = preload("res://src/components/owl_dialogue_parser.gd")

var _headline_label: Label
var _body_richtext: RichTextLabel
var _fine_print_label: Label
var _margin_box: VBoxContainer
var _page_counter_label: Label

var _pages: Array = []
var _page_idx: int = 0


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_build_ui()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRIMER_JSON_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_pages = parsed.get("pages", [])
	render_page(0)
	EventBus.inventory_changed.connect(_on_refresh_primer)
	EventBus.ledger_flag_set.connect(_on_ledger_flag_set)


func _on_refresh_primer() -> void:
	render_page(_page_idx)


func _on_ledger_flag_set(_k: String, _v: Variant) -> void:
	render_page(_page_idx)


func _build_ui() -> void:
	var top_split := HBoxContainer.new()
	top_split.add_theme_constant_override("separation", 18)
	top_split.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(top_split)

	var woodcut_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/almanac_cover_woodcut.jpg")
	if woodcut_tex != null:
		var art_rect := TextureRect.new()
		art_rect.texture = woodcut_tex
		art_rect.custom_minimum_size = Vector2(240, 320)
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_split.add_child(art_rect)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 10)
	top_split.add_child(text_col)

	_headline_label = Label.new()
	_headline_label.add_theme_font_size_override("font_size", 24)
	text_col.add_child(_headline_label)

	_body_richtext = RichTextLabel.new()
	_body_richtext.bbcode_enabled = true
	_body_richtext.size_flags_vertical = SIZE_EXPAND_FILL
	text_col.add_child(_body_richtext)

	_fine_print_label = Label.new()
	_fine_print_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(_fine_print_label)

	var margin_hdr := Label.new()
	margin_hdr.text = "Handwritten Margin Notes:"
	add_child(margin_hdr)

	_margin_box = VBoxContainer.new()
	_margin_box.add_theme_constant_override("separation", 6)
	add_child(_margin_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	var prev_btn := Button.new()
	prev_btn.text = "← Prev Page [Q]"
	prev_btn.pressed.connect(func(): render_page((_page_idx - 1 + maxi(1, _pages.size())) % maxi(1, _pages.size())))
	_page_counter_label = Label.new()
	_page_counter_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_page_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next_btn := Button.new()
	next_btn.text = "Next Page [E] →"
	next_btn.pressed.connect(func(): render_page((_page_idx + 1) % maxi(1, _pages.size())))
	footer.add_child(prev_btn)
	footer.add_child(_page_counter_label)
	footer.add_child(next_btn)
	add_child(footer)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("almanac_next"):
		render_page((_page_idx + 1) % maxi(1, _pages.size()))
	elif event.is_action_pressed("almanac_prev"):
		render_page((_page_idx - 1 + maxi(1, _pages.size())) % maxi(1, _pages.size()))


func render_page(index: int) -> void:
	if _pages.is_empty():
		return
	_page_idx = clampi(index, 0, _pages.size() - 1)
	var p: Dictionary = _pages[_page_idx]

	_headline_label.text = p.get("headline", "")
	_body_richtext.text = p.get("body_bbcode", "")
	_fine_print_label.text = p.get("fine_print", "")
	_page_counter_label.text = "Primer %d / %d" % [_page_idx + 1, _pages.size()]

	for child in _margin_box.get_children():
		child.queue_free()

	for note: Dictionary in p.get("margin_notes", []):
		var req_flag: String = note.get("required_flag", "")
		if req_flag.is_empty() or bool(WorldLedger.get_flag(req_flag, false)):
			var lbl := RichTextLabel.new()
			lbl.bbcode_enabled = true
			lbl.fit_content = true
			var raw_note: String = note.get("note_text", "")
			if note.get("author", "") == "OWL":
				raw_note = OwlParserScript.format_owl_line(raw_note)["bbcode"]
			lbl.text = "[color=%s][i]— %s (%s)[/i][/color]" % [note.get("ink_hex", "#333333"), raw_note, note.get("author", "")]
			_margin_box.add_child(lbl)

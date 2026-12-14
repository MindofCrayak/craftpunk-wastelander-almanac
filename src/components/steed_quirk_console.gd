class_name SteedQuirkConsole
extends VBoxContainer
## Pacific-Drive-style 3-tumbler Quirk Diagnostic Console for the Robotic Horse.

const OwlParserScript: GDScript = preload("res://src/components/owl_dialogue_parser.gd")

const STIMULUS_LABELS: PackedStringArray = [
	"When Postal Horn Pulled",
	"When Brake Lever Applied",
	"When Forehead Lamp Toggled",
	"When Hitch Winch Engaged"
]
const PART_LABELS: PackedStringArray = [
	"Left Ear Servo",
	"Tail Plume Coil",
	"Forehead Optic Shutter",
	"Fetlock Shock Springs"
]
const SYMPTOM_LABELS: PackedStringArray = [
	"Twitches Jauntily",
	"Sparks Blue Arc",
	"Winks in Morse Code",
	"Hums a 3/4 Waltz"
]

var _quirk_catalog: Array[Dictionary] = [
	{
		"id": "horn_twitches_left_ear",
		"title": "Polite Greeting Twitch",
		"stim": 0, "part": 0, "sym": 0,
		"cost_id": &"springs",
		"owl": "Crossed horn wire in the < Pinna/Ear > servo. Harmless, if slightly ridiculous."
	},
	{
		"id": "brakes_spark_blue_tail",
		"title": "Static Tail Plume",
		"stim": 1, "part": 1, "sym": 1,
		"cost_id": &"wire",
		"owl": "Brake friction bleeds static out the < Croup/Tailplane >. Kids in Ironford adore it."
	},
	{
		"id": "headlight_winks_on_bumps",
		"title": "Postal Morse Shutter",
		"stim": 2, "part": 2, "sym": 2,
		"cost_id": &"filament",
		"owl": "The headlamp shutter is blinking old < Postal/Almanac > routing codes."
	}
]

var _active_quirks: Dictionary = {
	"horn_twitches_left_ear": { "identified": false, "pinned_as_charm": false }
}

var _stim_opt: OptionButton
var _part_opt: OptionButton
var _sym_opt: OptionButton
var _remark_label: RichTextLabel
var _list_box: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var hdr := Label.new()
	hdr.text = "STEED QUIRK DIAGNOSTIC BENCH (Pacific Drive Style)"
	hdr.add_theme_font_size_override("font_size", 18)
	add_child(hdr)

	var test_row := HBoxContainer.new()
	for i in range(STIMULUS_LABELS.size()):
		var b := Button.new()
		b.text = "Test: " + STIMULUS_LABELS[i].replace("When ", "")
		var stim_idx: int = i
		b.pressed.connect(func(): _fire_test(stim_idx))
		test_row.add_child(b)
	add_child(test_row)

	var tumbler_row := HBoxContainer.new()
	_stim_opt = OptionButton.new()
	_part_opt = OptionButton.new()
	_sym_opt = OptionButton.new()
	for s in STIMULUS_LABELS: _stim_opt.add_item(s)
	for p in PART_LABELS: _part_opt.add_item(p)
	for sym in SYMPTOM_LABELS: _sym_opt.add_item(sym)
	var verify_btn := Button.new()
	verify_btn.text = "Diagnose Quirk"
	verify_btn.pressed.connect(_verify_diagnosis)
	tumbler_row.add_child(_stim_opt)
	tumbler_row.add_child(_part_opt)
	tumbler_row.add_child(_sym_opt)
	tumbler_row.add_child(verify_btn)
	add_child(tumbler_row)

	_remark_label = RichTextLabel.new()
	_remark_label.bbcode_enabled = true
	_remark_label.custom_minimum_size = Vector2(0, 44)
	_remark_label.text = "[i]Pull a test switch above to observe any crossed-wire quirks, then match the 3 tumblers.[/i]"
	add_child(_remark_label)

	_list_box = VBoxContainer.new()
	add_child(_list_box)


func _fire_test(stim_idx: int) -> void:
	for q in _quirk_catalog:
		if _active_quirks.has(q["id"]) and int(q["stim"]) == stim_idx:
			_remark_label.text = "[b]Observed Symptom:[/b] %s → [b]%s[/b] %s!" % [
				STIMULUS_LABELS[stim_idx], PART_LABELS[q["part"]], SYMPTOM_LABELS[q["sym"]]
			]
			return
	_remark_label.text = "Clean mechanical response on that circuit. Try another test switch."


func _verify_diagnosis() -> void:
	for q in _quirk_catalog:
		var qid: String = q["id"]
		if not _active_quirks.has(qid) or bool(_active_quirks[qid]["identified"]):
			continue
		if int(q["stim"]) == _stim_opt.selected and int(q["part"]) == _part_opt.selected and int(q["sym"]) == _sym_opt.selected:
			_active_quirks[qid]["identified"] = true
			_remark_label.text = "[b]Owl:[/b] " + OwlParserScript.format_owl_line(q["owl"])["bbcode"]
			_refresh()
			return
	_remark_label.text = "No fault matches those three tumblers. Test the switches carefully!"


func _refresh() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	for q in _quirk_catalog:
		var qid: String = q["id"]
		if not _active_quirks.has(qid) or not bool(_active_quirks[qid]["identified"]):
			continue
		var pinned: bool = bool(_active_quirks[qid]["pinned_as_charm"])
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		lbl.text = "%s (%s)" % [q["title"], "PINNED CHARM +3% Tips" if pinned else "Identified"]
		var charm_btn := Button.new()
		charm_btn.text = "Unpin Charm" if pinned else "Keep as Charm"
		charm_btn.pressed.connect(func():
			_active_quirks[qid]["pinned_as_charm"] = not pinned
			_refresh()
		)
		var fix_btn := Button.new()
		fix_btn.text = "Tune Out (-1 %s)" % String(q["cost_id"])
		fix_btn.pressed.connect(func():
			if GameState.get_resource_count(q["cost_id"]) > 0:
				GameState.add_resource(q["cost_id"], -1)
				_active_quirks.erase(qid)
				_remark_label.text = "Coupling tightened! Quirk tuned out."
				_refresh()
		)
		row.add_child(lbl)
		row.add_child(charm_btn)
		row.add_child(fix_btn)
		_list_box.add_child(row)

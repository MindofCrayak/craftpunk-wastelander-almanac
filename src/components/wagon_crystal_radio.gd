class_name WagonCrystalRadio
extends PanelContainer
## Diegetic Wagon Crystal-Radio Tuner (86.0 - 109.0 MHz).
## Builds RadioSpeaker & RadioStatic AudioServer DSP buses and supports presets + scroll tuning.

signal station_locked(station_id: String, frequency_mhz: float)
signal owl_radio_remark(raw_owl_line: String)

const FREQ_MIN_MHZ: float = 86.0
const FREQ_MAX_MHZ: float = 109.0
const LOCK_BANDWIDTH_MHZ: float = 1.35
const DETENT_PULL_RADIUS_MHZ: float = 0.38
const PHANTOM_CHOIR_FREQ: float = 99.9

const STATIONS: Array[Dictionary] = [
	{
		"id": "noir_jazz_40s", "freq": 88.5,
		"title": "88.5 MHz — 40s Noir Jazz",
		"owl_line": "Finally, civilized < Brass/Syncopation >. Almost makes one forget the mud outside."
	},
	{
		"id": "cascadia_grunge_90s", "freq": 94.3,
		"title": "94.3 MHz — 90s Cascadia Grunge",
		"owl_line": "Must they < Shred/Distort > every chord? Suits Ironford, I suppose."
	},
	{
		"id": "hendrix_psychedelic", "freq": 101.7,
		"title": "101.7 MHz — Puget Electric Riffs",
		"owl_line": "High-voltage < Feedback/Sorcery >. Conductive for workbench splines."
	},
	{
		"id": "pure_pnw_rain", "freq": 107.9,
		"title": "107.9 MHz — Pure PNW Rain",
		"owl_line": "Just rain on waxed canvas and my own < Escapement/Thoughts >. Ideal."
	}
]

var _frequency_band: Control
var _readout_label: Label
var _cabin_lpf: AudioEffectLowPassFilter

var current_freq_mhz: float = 88.5
var active_station_id: String = "noir_jazz_40s"
var squall_interference: float = 0.0


func _ready() -> void:
	_ensure_radio_buses()
	_build_ui()
	current_freq_mhz = float(WorldLedger.get_flag("crystal_radio_freq_mhz", 88.5))
	_apply_tuning(true)


func _ensure_radio_buses() -> void:
	var r_idx: int = AudioServer.get_bus_index("RadioSpeaker")
	if r_idx == -1:
		AudioServer.add_bus()
		r_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(r_idx, "RadioSpeaker")
		AudioServer.set_bus_send(r_idx, "Master")
		var bpf := AudioEffectBandPassFilter.new()
		bpf.cutoff_hz = 1450.0
		bpf.resonance = 0.42
		AudioServer.add_bus_effect(r_idx, bpf)
		var drive := AudioEffectDistortion.new()
		drive.mode = AudioEffectDistortion.MODE_ATAN
		drive.drive = 0.14
		AudioServer.add_bus_effect(r_idx, drive)
		_cabin_lpf = AudioEffectLowPassFilter.new()
		_cabin_lpf.cutoff_hz = 7200.0
		AudioServer.add_bus_effect(r_idx, _cabin_lpf)

	if AudioServer.get_bus_index("RadioStatic") == -1:
		AudioServer.add_bus()
		var s_idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(s_idx, "RadioStatic")
		AudioServer.set_bus_send(s_idx, "Master")


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	m.add_child(vbox)

	_readout_label = Label.new()
	_readout_label.text = "88.5 MHz — 40s Noir Jazz"
	vbox.add_child(_readout_label)

	_frequency_band = Control.new()
	_frequency_band.custom_minimum_size = Vector2(300, 22)
	_frequency_band.draw.connect(_draw_frequency_needle)
	vbox.add_child(_frequency_band)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for st: Dictionary in STATIONS:
		var btn := Button.new()
		btn.text = "%.1f" % float(st["freq"])
		var target_f: float = float(st["freq"])
		btn.pressed.connect(func():
			current_freq_mhz = target_f
			_apply_tuning(false)
		)
		row.add_child(btn)
	vbox.add_child(row)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			current_freq_mhz = clampf(current_freq_mhz + 0.35, FREQ_MIN_MHZ, FREQ_MAX_MHZ)
			_apply_tuning(false)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			current_freq_mhz = clampf(current_freq_mhz - 0.35, FREQ_MIN_MHZ, FREQ_MAX_MHZ)
			_apply_tuning(false)


func set_wagon_interior_focus(is_inside_cabin: bool) -> void:
	if _cabin_lpf != null:
		create_tween().tween_property(_cabin_lpf, "cutoff_hz", 7400.0 if is_inside_cabin else 3100.0, 0.35)


func _apply_tuning(silent_boot: bool) -> void:
	_frequency_band.queue_redraw()
	var strongest_id: String = ""
	var strongest_lock: float = 0.0
	for st: Dictionary in STATIONS:
		var dist: float = absf(current_freq_mhz - float(st["freq"]))
		var lock: float = clampf(1.0 - (dist / LOCK_BANDWIDTH_MHZ), 0.0, 1.0)
		if lock > strongest_lock:
			strongest_lock = lock
			strongest_id = st["id"]

	var night_active: bool = CalendarSystem.is_night_run or squall_interference > 0.2
	var pirate_lock: float = clampf(1.0 - (absf(current_freq_mhz - PHANTOM_CHOIR_FREQ) / 0.85), 0.0, 1.0) if night_active else 0.0

	if pirate_lock > 0.65:
		_readout_label.text = "99.9 MHz — [VOID CHOIR CARRIER]"
	elif strongest_lock >= 0.80:
		for st: Dictionary in STATIONS:
			if st["id"] == strongest_id:
				_readout_label.text = st["title"]
				if active_station_id != strongest_id:
					active_station_id = strongest_id
					WorldLedger.set_flag("crystal_radio_station_id", active_station_id)
					WorldLedger.set_flag("crystal_radio_freq_mhz", snappedf(current_freq_mhz, 0.1))
					if not silent_boot:
						_play_detent_click()
						station_locked.emit(active_station_id, current_freq_mhz)
						owl_radio_remark.emit(st["owl_line"])
				break
	else:
		_readout_label.text = "%.1f MHz — [Shortwave Static...]" % current_freq_mhz


func _play_detent_click() -> void:
	var click_path := "res://assets/audio/radio_detent.ogg"
	var stream: AudioStream = null
	if ResourceLoader.exists(click_path):
		stream = load(click_path)
	elif FileAccess.file_exists(click_path):
		stream = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(click_path))
	if stream != null:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = -5.0
		p.finished.connect(p.queue_free)
		add_child(p)
		p.play()


func _draw_frequency_needle() -> void:
	var w: float = _frequency_band.size.x
	var h: float = _frequency_band.size.y
	var plate_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/radio_dial_plate.jpg")
	if plate_tex != null:
		_frequency_band.draw_texture_rect(plate_tex, Rect2(Vector2.ZERO, _frequency_band.size), false)
	else:
		_frequency_band.draw_rect(Rect2(Vector2.ZERO, _frequency_band.size), Color(0.14, 0.16, 0.14, 0.92))
	for st: Dictionary in STATIONS:
		var x_pip: float = remap(float(st["freq"]), FREQ_MIN_MHZ, FREQ_MAX_MHZ, 10.0, w - 10.0)
		_frequency_band.draw_line(Vector2(x_pip, h * 0.5), Vector2(x_pip, h - 3.0), Color(0.76, 0.72, 0.58), 2.0)
	var x_needle: float = remap(current_freq_mhz, FREQ_MIN_MHZ, FREQ_MAX_MHZ, 10.0, w - 10.0)
	_frequency_band.draw_line(Vector2(x_needle, 2.0), Vector2(x_needle, h - 2.0), Color(0.55, 0.88, 0.68), 2.5)

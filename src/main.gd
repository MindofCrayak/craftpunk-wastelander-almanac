extends Node
## Main hub controller: swaps active game phase via PaperTransition,
## drives the back-most e-ink drafting layer, weather rig, crystal radio, and Almanac overlay.

const PHASE_SCENES := {
	GameState.Phase.COLD_OPEN: "res://src/phases/cold_open_phase.tscn",
	GameState.Phase.MAP: "res://src/phases/town_region_map.tscn",
	GameState.Phase.DECORATE: "res://src/phases/wagon_hub_phase.tscn",
	GameState.Phase.STOREFRONT: "res://src/phases/wagon_hub_phase.tscn",
	GameState.Phase.SCAVENGING: "res://src/phases/scavenging_phase.tscn",
	GameState.Phase.LEDGER: "res://src/phases/ledger_phase.tscn",
}

var _phase_host: Control
var _active_phase_node: Node
var _almanac: CanvasLayer
var _hud_label: Label
var _drafting_bg_rect: ColorRect
var _weather_rig: CanvasLayer
var _crystal_radio: PanelContainer
var _sfx_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_build_root()
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.item_sold.connect(_on_item_sold)
	EventBus.item_crafted.connect(_on_item_crafted)
	EventBus.shelf_updated.connect(_on_shelf_updated)
	EventBus.decor_updated.connect(_on_decor_updated)
	EventBus.inventory_changed.connect(_refresh_hud)
	EventBus.theme_colors_updated.connect(_apply_theme_colors)

	_apply_theme_colors()
	_load_phase(GameState.current_phase)
	_refresh_hud()


func _build_root() -> void:
	# Back-most layer: E-Ink "Drafting" Art Background
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)

	_drafting_bg_rect = ColorRect.new()
	_drafting_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drafting_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = load("res://src/shaders/e_ink_drafting_bg.gdshader")
	_drafting_bg_rect.material = bg_mat
	bg_layer.add_child(_drafting_bg_rect)

	var ThemeBuilderScript: GDScript = preload("res://src/ui/almanac_theme.gd")
	var almanac_theme: Theme = ThemeBuilderScript.call("build_theme")

	var world_layer := CanvasLayer.new()
	world_layer.layer = 0
	add_child(world_layer)

	_phase_host = Control.new()
	_phase_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_phase_host.theme = almanac_theme
	world_layer.add_child(_phase_host)

	# Top HUD Bar (above weather shader so text remains razor-sharp)
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 15
	add_child(hud_layer)

	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0, 50)
	bar.theme = almanac_theme
	var hud_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/hud_banner_strip.jpg")
	if hud_tex != null:
		var sbt := StyleBoxTexture.new()
		sbt.texture = hud_tex
		bar.add_theme_stylebox_override("panel", sbt)
	hud_layer.add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	bar.add_child(hbox)

	_hud_label = Label.new()
	_hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_hud_label)

	var radio_btn := Button.new()
	radio_btn.text = "Radio"
	radio_btn.pressed.connect(_toggle_radio)
	hbox.add_child(radio_btn)

	var almanac_btn := Button.new()
	almanac_btn.text = "Almanac [Tab]"
	almanac_btn.pressed.connect(_toggle_almanac)
	hbox.add_child(almanac_btn)

	# Fuzzy-Green PNW Weather Controller & Diegetic Crystal Radio
	var WeatherScript: GDScript = preload("res://src/components/pnw_weather_controller.gd")
	var RadioScript: GDScript = preload("res://src/components/wagon_crystal_radio.gd")
	_weather_rig = WeatherScript.new()
	add_child(_weather_rig)

	_crystal_radio = RadioScript.new()
	_crystal_radio.visible = false
	_crystal_radio.position = Vector2(20, 56)
	hud_layer.add_child(_crystal_radio)
	_weather_rig.call("set_crystal_radio", _crystal_radio)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)

	# Diegetic Almanac Overlay
	var almanac_scene: PackedScene = load("res://src/ui/almanac_overlay.tscn")
	_almanac = almanac_scene.instantiate()
	add_child(_almanac)


func _toggle_radio() -> void:
	_crystal_radio.visible = not _crystal_radio.visible


func _toggle_almanac() -> void:
	_almanac.call("toggle")


func _on_day_ended(_d: int, _m: int, _s: String) -> void:
	_refresh_hud()


func _on_item_sold(_id: StringName, _p: int) -> void:
	_refresh_hud()
	_play_sfx("res://assets/audio/coin_sale.ogg")


func _on_item_crafted(_id: StringName) -> void:
	_play_sfx("res://assets/audio/craft_snap.ogg")


func _on_shelf_updated() -> void:
	_play_sfx("res://assets/audio/shelf_tick.ogg")


func _on_decor_updated() -> void:
	_play_sfx("res://assets/audio/ui_click.ogg")


func _play_sfx(res_path: String) -> void:
	if _sfx_player == null:
		return
	var stream: AudioStream = _sfx_cache.get(res_path, null)
	if stream == null:
		if ResourceLoader.exists(res_path):
			stream = load(res_path)
		elif FileAccess.file_exists(res_path):
			stream = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(res_path))
		if stream != null:
			_sfx_cache[res_path] = stream
	if stream != null:
		_sfx_player.stream = stream
		_sfx_player.play()


func _on_phase_changed(new_phase: int) -> void:
	if PaperTransition != null:
		PaperTransition.transition_with_callback(func():
			_load_phase(new_phase)
			_refresh_hud()
		)
	else:
		_load_phase(new_phase)
		_refresh_hud()


func _load_phase(phase_id: int) -> void:
	if _active_phase_node != null:
		_active_phase_node.queue_free()
		_active_phase_node = null
	var path: String = PHASE_SCENES.get(phase_id, "")
	if path == "":
		return
	var packed: PackedScene = load(path)
	if packed != null:
		_active_phase_node = packed.instantiate()
		_phase_host.add_child(_active_phase_node)


func _apply_theme_colors() -> void:
	var mat: ShaderMaterial = _drafting_bg_rect.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("paper_color", GameState.theme_paper_color)
	mat.set_shader_parameter("ink_color", GameState.theme_ink_color)


func _refresh_hud() -> void:
	_hud_label.text = (
		"  %s M%d D%d (%s)  |  %s  |  Stamps: %s  |  Ironford Trust: %d  |  Subs: %d  |  Scout: %s"
		% [
			CalendarSystem.get_season_name(),
			CalendarSystem.month,
			CalendarSystem.day,
			CalendarSystem.get_weather_name(),
			CalendarSystem.get_tide_state_name(),
			GameState.format_stamps(GameState.stamps_cents),
			GameState.ironford_trust,
			GameState.subscribers,
			GameState.get_display_scout_name(),
		]
	)

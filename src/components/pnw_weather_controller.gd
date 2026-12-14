class_name PNWWeatherController
extends CanvasLayer
## Fuzzy-Green PNW Weather Controller: drives pnw_fuzzy_weather.gdshader,
## GPUParticles2D rain, AudioServer WeatherCanvas/WeatherExterior DSP buses, and storefront modifiers.

signal weather_transitioned(new_weather: int, storefront_modifiers: Dictionary)

enum WeatherState {
	CEDAR_SUNBREAK = 0,
	PUGET_DRIZZLE = 1,
	SHIPYARD_SALT_FOG = 2,
	CRYSTAL_SQUALL = 3
}

const WEATHER_PROFILES: Dictionary = {
	WeatherState.CEDAR_SUNBREAK: {
		"rain_ratio": 0.0, "fog_density": 0.14, "moss_tint_strength": 0.24, "wind_slant": 0.04, "squall_glow": 0.0,
		"radio_interference": 0.0, "customer_walk_rush": 1.0, "unprotected_patience_mult": 1.05, "genre_demand_bonus": {}
	},
	WeatherState.PUGET_DRIZZLE: {
		"rain_ratio": 0.58, "fog_density": 0.34, "moss_tint_strength": 0.42, "wind_slant": 0.16, "squall_glow": 0.0,
		"radio_interference": 0.04, "customer_walk_rush": 1.22, "unprotected_patience_mult": 0.88, "genre_demand_bonus": { "DOMESTIC": 0.25 }
	},
	WeatherState.SHIPYARD_SALT_FOG: {
		"rain_ratio": 0.12, "fog_density": 0.74, "moss_tint_strength": 0.36, "wind_slant": 0.06, "squall_glow": 0.05,
		"radio_interference": 0.08, "customer_walk_rush": 0.90, "unprotected_patience_mult": 1.15, "genre_demand_bonus": { "TRADE": 0.15, "MAGIC": 0.20 }
	},
	WeatherState.CRYSTAL_SQUALL: {
		"rain_ratio": 1.0, "fog_density": 0.56, "moss_tint_strength": 0.48, "wind_slant": 0.38, "squall_glow": 0.65,
		"radio_interference": 0.42, "customer_walk_rush": 1.35, "unprotected_patience_mult": 0.78, "genre_demand_bonus": { "ADVENTURE": 0.30, "MAGIC": 0.25 }
	}
}

var _moss_overlay: ColorRect
var _rain_particles: GPUParticles2D
var _exterior_lpf: AudioEffectLowPassFilter
var _radio_ref: Control

var current_weather: WeatherState = WeatherState.PUGET_DRIZZLE
var is_inside_wagon_cabin: bool = true


func _ready() -> void:
	layer = 8
	_build_nodes()
	_ensure_weather_buses()

	EventBus.day_ended.connect(_on_day_ended)
	EventBus.phase_changed.connect(_on_phase_changed)

	apply_weather_state(roll_weather_for_day(CalendarSystem.get_total_day(), CalendarSystem.season_index), true)


func set_crystal_radio(radio: Control) -> void:
	_radio_ref = radio


func _build_nodes() -> void:
	_moss_overlay = ColorRect.new()
	_moss_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_moss_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/shaders/pnw_fuzzy_weather.gdshader")
	_moss_overlay.material = mat
	add_child(_moss_overlay)

	_rain_particles = GPUParticles2D.new()
	_rain_particles.position = Vector2(960, -20)
	_rain_particles.amount = 140
	_rain_particles.lifetime = 1.6
	var p_mat := ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_mat.emission_box_extents = Vector3(980.0, 12.0, 1.0)
	p_mat.direction = Vector3(-0.22, 1.0, 0.0)
	p_mat.spread = 3.5
	p_mat.initial_velocity_min = 680.0
	p_mat.initial_velocity_max = 860.0
	p_mat.gravity = Vector3(0.0, 320.0, 0.0)
	_rain_particles.process_material = p_mat
	_rain_particles.emitting = true
	add_child(_rain_particles)


func _ensure_weather_buses() -> void:
	if AudioServer.get_bus_index("WeatherCanvas") == -1:
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "WeatherCanvas")
		AudioServer.set_bus_send(idx, "Master")
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 2900.0
		AudioServer.add_bus_effect(idx, lpf)

	var ext_idx: int = AudioServer.get_bus_index("WeatherExterior")
	if ext_idx == -1:
		AudioServer.add_bus()
		ext_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(ext_idx, "WeatherExterior")
		AudioServer.set_bus_send(ext_idx, "Master")
		_exterior_lpf = AudioEffectLowPassFilter.new()
		_exterior_lpf.cutoff_hz = 2400.0
		AudioServer.add_bus_effect(ext_idx, _exterior_lpf)


func roll_weather_for_day(abs_day: int, season_idx: int) -> WeatherState:
	var hash_roll: int = (abs_day * 37 + season_idx * 13) % 10
	if season_idx == 1:
		return WeatherState.CEDAR_SUNBREAK if hash_roll <= 4 else (WeatherState.PUGET_DRIZZLE if hash_roll <= 7 else WeatherState.SHIPYARD_SALT_FOG)
	elif season_idx == 3:
		return WeatherState.PUGET_DRIZZLE if hash_roll <= 5 else (WeatherState.SHIPYARD_SALT_FOG if hash_roll <= 8 else WeatherState.CRYSTAL_SQUALL)
	return WeatherState.PUGET_DRIZZLE if hash_roll <= 4 else (WeatherState.SHIPYARD_SALT_FOG if hash_roll <= 7 else WeatherState.CEDAR_SUNBREAK)


func apply_weather_state(next_state: WeatherState, instant: bool = false) -> void:
	current_weather = next_state
	var p: Dictionary = WEATHER_PROFILES[current_weather]
	if _radio_ref != null and "squall_interference" in _radio_ref:
		_radio_ref.squall_interference = float(p["radio_interference"])

	var dur: float = 0.05 if instant else 1.4
	var mat := _moss_overlay.material as ShaderMaterial
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_rain_particles, "amount_ratio", float(p["rain_ratio"]), dur)
	if mat != null:
		for pair in [
			["rain_intensity", float(p["rain_ratio"])],
			["fog_density", float(p["fog_density"])],
			["moss_warmth", float(p["moss_tint_strength"])],
			["wind_slant", float(p["wind_slant"])],
			["squall_shimmer", float(p["squall_glow"])],
		]:
			var u_name: String = pair[0]
			var target_val: float = pair[1]
			var cur_raw: Variant = mat.get_shader_parameter(u_name)
			var cur_val: float = float(cur_raw) if cur_raw != null else target_val
			tw.tween_method(func(v: float): mat.set_shader_parameter(u_name, v), cur_val, target_val, dur)

	weather_transitioned.emit(int(current_weather), get_storefront_weather_modifiers())


func set_cabin_perspective(inside_wagon: bool) -> void:
	is_inside_wagon_cabin = inside_wagon
	if _radio_ref != null and _radio_ref.has_method("set_wagon_interior_focus"):
		_radio_ref.call("set_wagon_interior_focus", inside_wagon)
	if _exterior_lpf != null:
		create_tween().tween_property(_exterior_lpf, "cutoff_hz", 1850.0 if inside_wagon else 7800.0, 0.35)


func get_storefront_weather_modifiers() -> Dictionary:
	var p: Dictionary = WEATHER_PROFILES[current_weather]
	return {
		"weather_id": int(current_weather),
		"walk_rush_mult": float(p["customer_walk_rush"]),
		"patience_mult": float(p["unprotected_patience_mult"]),
		"genre_demand_bonus": (p["genre_demand_bonus"] as Dictionary).duplicate()
	}


func _on_day_ended(_new_day: int, _m: int, _s: String) -> void:
	apply_weather_state(roll_weather_for_day(CalendarSystem.get_total_day(), CalendarSystem.season_index), false)


func _on_phase_changed(new_phase: int) -> void:
	if new_phase == GameState.Phase.DECORATE or new_phase == GameState.Phase.COLD_OPEN:
		set_cabin_perspective(true)
	else:
		set_cabin_perspective(false)

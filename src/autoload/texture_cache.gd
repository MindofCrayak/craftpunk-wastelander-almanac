extends Node
## Lightweight runtime texture cache for baked SVG/collage Manifestation Packets.

var _cache: Dictionary = {} ## String (recipe_uid or cache_key) -> ImageTexture
var _custom_textures: Dictionary = {} ## String (recipe_uid) -> ImageTexture
var _fallback_tex: ImageTexture


func _ready() -> void:
	var img := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	img.load_svg_from_string(
		'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 192">'
		+ '<polygon points="38,22 154,22 154,170 38,170" fill="#dfd7c5" stroke="#1f211c" stroke-width="4"/>'
		+ '</svg>'
	)
	_fallback_tex = ImageTexture.create_from_image(img)


func register_texture(key: String, tex: ImageTexture) -> void:
	_custom_textures[key] = tex
	EventBus.shelf_updated.emit()


func get_texture(key: String) -> Texture2D:
	return _custom_textures.get(key, _fallback_tex)


func load_asset_texture(res_path: String) -> Texture2D:
	if _cache.has(res_path):
		return _cache[res_path]
	# 1. Standard Godot resource loader (works in exported Web .pck & desktop builds)
	if ResourceLoader.exists(res_path):
		var loaded: Resource = load(res_path)
		if loaded is Texture2D:
			_cache[res_path] = loaded
			return loaded
	# 2. Direct res:// buffer fallback (works in Web .pck and headless CLI before editor import)
	if FileAccess.file_exists(res_path):
		var img := Image.new()
		var err: Error = ERR_CANT_OPEN
		if res_path.ends_with(".svg"):
			err = img.load_svg_from_string(FileAccess.get_file_as_string(res_path))
		elif res_path.ends_with(".png"):
			err = img.load_png_from_buffer(FileAccess.get_file_as_bytes(res_path))
		elif res_path.ends_with(".jpg") or res_path.ends_with(".jpeg"):
			err = img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(res_path))
		if err == OK:
			var tex := ImageTexture.create_from_image(img)
			_cache[res_path] = tex
			return tex
	return null


func get_packet_texture(key: String, preset: String = "book_wrap", accent: Color = Color(0.24, 0.72, 0.36, 1.0)) -> Texture2D:
	if _custom_textures.has(key):
		return _custom_textures[key]
	var cache_key := "%s_%s_%s" % [key, preset, accent.to_html(false)]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var tex: ImageTexture = _bake_procedural_packet(preset, accent)
	_cache[cache_key] = tex
	return tex


func _bake_procedural_packet(preset: String, accent: Color) -> ImageTexture:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var paper := Color(0.90, 0.86, 0.78, 1.0)
	var ink := Color(0.14, 0.13, 0.12, 1.0)
	var clay := Color(0.76, 0.56, 0.42, 1.0)
	var glass := Color(0.78, 0.88, 0.90, 0.92)

	for y in range(4, 44):
		for x in range(4, 44):
			if preset == "round_bowl":
				# Wide rounded stoneware/ceramic bowl silhouette
				var dx: float = (float(x) - 24.0) / 18.0
				var dy: float = (float(y) - 26.0) / 13.0
				var d2: float = dx * dx + dy * dy
				if y >= 18 and d2 <= 1.0:
					var is_rim: bool = (y <= 21 or d2 >= 0.80)
					img.set_pixel(x, y, ink if d2 >= 0.88 else (accent if y <= 22 else clay))
				elif y >= 14 and y < 18 and absf(float(x) - 24.0) <= 16.0:
					img.set_pixel(x, y, accent if y >= 16 else ink)
			elif preset == "apothecary_jar":
				# Corked tall apothecary jar silhouette
				var in_neck: bool = (y >= 6 and y <= 14 and abs(x - 24) <= 6)
				var in_body: bool = (y > 14 and y <= 41 and abs(x - 24) <= 13)
				if in_neck:
					img.set_pixel(x, y, Color(0.55, 0.38, 0.24, 1.0) if y <= 10 else ink)
				elif in_body:
					var is_edge: bool = (abs(x - 24) >= 12 or y >= 40 or y == 15)
					var is_label: bool = (y >= 24 and y <= 33 and abs(x - 24) <= 8)
					img.set_pixel(x, y, ink if is_edge else (accent if is_label else glass))
			elif preset == "crystal_twine":
				if abs(x - 24) + abs(y - 24) <= 19:
					var is_edge: bool = (abs(x - 24) + abs(y - 24) >= 18)
					img.set_pixel(x, y, ink if is_edge else (accent if abs(x - 24) <= 3 or abs(y - 24) <= 3 else paper))
			else:
				if x >= 8 and x <= 39 and y >= 6 and y <= 41:
					var is_border := (x == 8 or x == 39 or y == 6 or y == 41)
					if preset == "tin_can" and (y < 11 or y > 36):
						img.set_pixel(x, y, ink if is_border else Color(0.70, 0.72, 0.74, 1.0))
					elif is_border:
						img.set_pixel(x, y, ink)
					elif abs(y - 24) <= 4 or abs(x - 24) <= 2:
						img.set_pixel(x, y, accent)
					else:
						img.set_pixel(x, y, paper)

	return ImageTexture.create_from_image(img)

shader_type canvas_item;
// ConsoleForge v8.0 — Native Godot 4 CRT Post-Processing Shader (Respects Motion OFF via motion_enabled).

uniform float scanline_strength : hint_range(0.0, 1.0) = 0.22;
uniform float scanline_density : hint_range(120.0, 900.0) = 360.0;
uniform float curvature : hint_range(0.0, 0.25) = 0.06;
uniform float vignette : hint_range(0.0, 1.0) = 0.28;
uniform float motion_enabled : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	vec2 offset = abs(uv.yx) * curvature;
	uv = uv + uv * offset * offset;
	uv = uv * 0.5 + 0.5;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.02, 0.03, 0.04, 1.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		float scan = sin(uv.y * scanline_density * 3.14159) * 0.5 + 0.5;
		col.rgb *= mix(1.0, 0.78 + 0.22 * scan, scanline_strength);
		float flick = 1.0 + motion_enabled * 0.015 * sin(TIME * 24.0);
		col.rgb *= flick;
		float d = length(UV - vec2(0.5));
		col.rgb *= clamp(1.0 - d * d * vignette * 2.4, 0.25, 1.0);
		COLOR = col;
	}
}

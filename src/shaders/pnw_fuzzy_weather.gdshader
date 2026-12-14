shader_type canvas_item;

uniform float rain_intensity : hint_range(0.0, 1.0) = 0.5;
uniform float fog_density : hint_range(0.0, 1.0) = 0.34;
uniform float moss_warmth : hint_range(0.0, 1.0) = 0.42;
uniform float wind_slant : hint_range(-0.6, 0.6) = 0.16;
uniform float squall_shimmer : hint_range(0.0, 1.0) = 0.0;

uniform vec4 fuzzy_moss_color : source_color = vec4(0.24, 0.38, 0.28, 1.0);
uniform vec4 salt_fog_color : source_color = vec4(0.77, 0.83, 0.78, 1.0);
uniform vec4 squall_violet_color : source_color = vec4(0.54, 0.40, 0.74, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i + vec2(0.0, 0.0)), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm_fog(vec2 uv) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(uv);
		uv = uv * 2.03 + vec2(11.7, 5.3);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 fog_uv_near = UV * vec2(3.2, 1.8) + vec2(TIME * 0.035, -TIME * 0.008);
	vec2 fog_uv_far = UV * vec2(1.7, 1.1) - vec2(TIME * 0.018, 0.0);
	float fog_field = fbm_fog(fog_uv_near) * 0.6 + fbm_fog(fog_uv_far) * 0.4;
	float vertical_pocket = smoothstep(0.15, 0.95, UV.y) * 0.75 + (1.0 - smoothstep(0.0, 0.35, UV.y)) * 0.45;
	float fog_alpha = clamp(fog_field * vertical_pocket * fog_density, 0.0, 0.68);

	float edge_vignette = smoothstep(0.22, 0.88, distance(UV, vec2(0.5, 0.52)));
	float moss_alpha = edge_vignette * moss_warmth * 0.42;

	vec2 slanted_uv = vec2(UV.x - UV.y * wind_slant, UV.y);
	vec2 streak_grid = slanted_uv * vec2(92.0, 5.5) + vec2(0.0, -TIME * 11.5);
	float col_seed = hash12(vec2(floor(streak_grid.x), 7.0));
	float drop_wave = fract(streak_grid.y + col_seed * 6.0);
	float thin_line = 1.0 - smoothstep(0.0, 0.14, abs(fract(streak_grid.x) - 0.5));
	float streak_mask = thin_line * smoothstep(0.72, 0.98, drop_wave) * step(1.0 - rain_intensity * 0.85, col_seed);

	vec2 spore_uv = UV * 24.0 + vec2(sin(TIME * 0.7) * 0.6, -TIME * 0.9);
	float spore_spark = smoothstep(0.94, 0.995, value_noise(spore_uv)) * squall_shimmer;

	vec3 base_tint = mix(fuzzy_moss_color.rgb, salt_fog_color.rgb, clamp(fog_alpha / max(0.01, fog_alpha + moss_alpha), 0.0, 1.0));
	base_tint = mix(base_tint, squall_violet_color.rgb, spore_spark * 0.75);
	base_tint += vec3(streak_mask * 0.28);

	float total_alpha = clamp(fog_alpha + moss_alpha + streak_mask * 0.24 * rain_intensity + spore_spark * 0.35, 0.0, 0.78);
	COLOR = vec4(base_tint, total_alpha);
}

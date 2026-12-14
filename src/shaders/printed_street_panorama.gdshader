shader_type canvas_item;

group_uniforms print_tone;
uniform vec4 paper_light_color : source_color = vec4(0.89, 0.87, 0.80, 1.0);
uniform vec4 ink_dark_color : source_color = vec4(0.12, 0.14, 0.12, 1.0);
uniform vec4 moss_shadow_color : source_color = vec4(0.19, 0.30, 0.21, 1.0);
uniform float desaturation : hint_range(0.0, 1.0) = 0.82;
uniform float contrast : hint_range(0.5, 2.2) = 1.18;
uniform float shadow_lift : hint_range(0.0, 0.25) = 0.06;
uniform float moss_grade_strength : hint_range(0.0, 1.0) = 0.45;

group_uniforms halftone_and_xerox;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.48;
uniform float halftone_dot_px : hint_range(2.0, 16.0) = 4.5;
uniform float paper_grain_strength : hint_range(0.0, 0.35) = 0.11;
uniform float roller_streak_strength : hint_range(0.0, 0.35) = 0.10;
uniform float lens_barrel_warp : hint_range(0.0, 0.12) = 0.025;

group_uniforms almanac_folds_and_damp;
uniform int fold_panels : hint_range(1, 12) = 6;
uniform float fold_crease_strength : hint_range(0.0, 1.0) = 0.65;
uniform float fold_kink_px : hint_range(0.0, 6.0) = 2.0;
uniform float damp_bottom_strength : hint_range(0.0, 0.85) = 0.22;
uniform vec4 damp_stain_color : source_color = vec4(0.32, 0.38, 0.31, 1.0);

varying vec4 v_modulate;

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

vec2 apply_streetview_warp(vec2 uv, float strength) {
	if (strength <= 0.0001) {
		return uv;
	}
	vec2 c = uv * 2.0 - 1.0;
	float norm = 1.0 / (1.0 + strength * 0.65);
	vec2 warped = c * (1.0 + strength * dot(c, c)) * norm;
	return clamp(warped * 0.5 + 0.5, vec2(0.001), vec2(0.999));
}

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 uv = apply_streetview_warp(UV, lens_barrel_warp);

	float panel_coord = uv.x * float(max(1, fold_panels));
	float panel_frac = fract(panel_coord);
	float dist_to_fold = min(panel_frac, 1.0 - panel_frac);
	float inner_mask = smoothstep(0.015, 0.04, uv.x) * smoothstep(0.015, 0.04, 1.0 - uv.x);
	float fold_mask = float(fold_panels > 1) * inner_mask;

	float fold_slope = (step(0.5, panel_frac) * 2.0 - 1.0);
	float crease_narrow = (1.0 - smoothstep(0.0, 0.022, dist_to_fold)) * fold_mask;
	float crease_bevel = (1.0 - smoothstep(0.0, 0.055, dist_to_fold)) * fold_mask;

	vec2 folded_uv = uv;
	folded_uv.y = clamp(folded_uv.y + crease_narrow * fold_kink_px * TEXTURE_PIXEL_SIZE.y * fold_slope, 0.001, 0.999);

	vec4 src = texture(TEXTURE, folded_uv);
	vec2 px_pos = folded_uv * tex_size;

	float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	float contrasted = clamp((luma - 0.5) * contrast + 0.5, 0.0, 1.0);
	float lifted_luma = mix(shadow_lift, 1.0, contrasted);

	vec3 mono_print = mix(ink_dark_color.rgb, paper_light_color.rgb, lifted_luma);
	vec3 graded_rgb = mix(src.rgb * paper_light_color.rgb, mono_print, desaturation);

	float moss_band = smoothstep(0.02, 0.28, lifted_luma) * (1.0 - smoothstep(0.45, 0.85, lifted_luma));
	graded_rgb = mix(graded_rgb, moss_shadow_color.rgb, moss_band * moss_grade_strength);

	float c45 = 0.70710678;
	vec2 rot_px = vec2(px_pos.x * c45 - px_pos.y * c45, px_pos.x * c45 + px_pos.y * c45);
	vec2 dot_cell = fract(rot_px / max(1.5, halftone_dot_px)) - 0.5;
	float dot_radius = clamp((1.0 - lifted_luma) * 0.72, 0.0, 0.72);
	float dot_ink = 1.0 - smoothstep(dot_radius - 0.09, dot_radius + 0.09, length(dot_cell));
	vec3 halftone_rgb = mix(graded_rgb, ink_dark_color.rgb, dot_ink * 0.82);
	graded_rgb = mix(graded_rgb, halftone_rgb, halftone_strength);

	float fine_grain = value_noise(px_pos * 0.42) - 0.5;
	float fiber_clump = value_noise(px_pos * vec2(0.08, 0.24)) - 0.5;
	graded_rgb += vec3((fine_grain * 0.7 + fiber_clump * 0.3) * paper_grain_strength);

	float streak_noise = value_noise(vec2(px_pos.x * 0.045, 3.7)) * value_noise(vec2(px_pos.x * 0.19, 11.2));
	float roller_band = smoothstep(0.48, 0.78, streak_noise) * roller_streak_strength;
	graded_rgb = mix(graded_rgb, ink_dark_color.rgb, roller_band);

	float wear_noise = value_noise(px_pos * vec2(0.35, 0.12));
	graded_rgb += vec3(crease_bevel * fold_slope * 0.09 * fold_crease_strength);
	graded_rgb -= vec3(crease_narrow * 0.14 * fold_crease_strength);
	float toner_flake = crease_narrow * smoothstep(0.42, 0.78, wear_noise) * fold_crease_strength * 0.45;
	graded_rgb = mix(graded_rgb, paper_light_color.rgb, toner_flake);

	if (damp_bottom_strength > 0.001) {
		float wave_line = 0.78 + (value_noise(vec2(uv.x * 9.0, 1.4)) - 0.5) * 0.12;
		float damp_area = smoothstep(wave_line, wave_line + 0.14, uv.y);
		float tide_ring = smoothstep(wave_line - 0.012, wave_line, uv.y) * (1.0 - smoothstep(wave_line, wave_line + 0.018, uv.y));
		graded_rgb = mix(graded_rgb, graded_rgb * damp_stain_color.rgb * 1.45, damp_area * damp_bottom_strength);
		graded_rgb -= vec3(tide_ring * 0.16 * damp_bottom_strength);
	}

	COLOR = vec4(clamp(graded_rgb, vec3(0.0), vec3(1.0)) * v_modulate.rgb, src.a * v_modulate.a);
}

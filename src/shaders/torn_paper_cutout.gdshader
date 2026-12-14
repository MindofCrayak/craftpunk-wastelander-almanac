shader_type canvas_item;

group_uniforms padding_and_border;
uniform float pad_px : hint_range(0.0, 48.0) = 20.0;
uniform float border_width_px : hint_range(0.0, 16.0) = 4.5;
uniform vec4 paper_edge_color : source_color = vec4(0.95, 0.93, 0.87, 1.0);
uniform float deckle_jaggedness : hint_range(0.0, 1.0) = 0.58;
uniform float deckle_frequency : hint_range(0.04, 0.45) = 0.16;
uniform float inner_tear_bleed_px : hint_range(0.0, 3.0) = 0.8;

group_uniforms contact_shadow;
uniform vec2 shadow_offset_px = vec2(4.0, 5.0);
uniform float shadow_softness_px : hint_range(0.5, 14.0) = 4.5;
uniform vec4 shadow_color : source_color = vec4(0.07, 0.09, 0.07, 0.52);

group_uniforms magazine_stock;
uniform float cutout_grain_strength : hint_range(0.0, 0.25) = 0.06;
uniform float magazine_gloss : hint_range(0.0, 0.45) = 0.08;
uniform float edge_fiber_shading : hint_range(0.0, 0.35) = 0.14;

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

float tear_noise(vec2 px_coord) {
	float coarse = value_noise(px_coord * deckle_frequency);
	float fine = value_noise(px_coord * deckle_frequency * 2.85 + vec2(19.4, 7.2));
	return coarse * 0.65 + fine * 0.35;
}

bool in_uv_bounds(vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0;
}

vec4 blend_over(vec4 dst, vec4 src) {
	float out_a = src.a + dst.a * (1.0 - src.a);
	if (out_a <= 0.0001) {
		return vec4(0.0);
	}
	vec3 out_rgb = (src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / out_a;
	return vec4(out_rgb, out_a);
}

void vertex() {
	v_modulate = COLOR;
	VERTEX += (UV - 0.5) * 2.0 * pad_px;
}

void fragment() {
	vec2 expand_scale = vec2(1.0) + TEXTURE_PIXEL_SIZE * (pad_px * 2.0);
	vec2 padded_uv = (UV - 0.5) * expand_scale + 0.5;
	vec2 px_coord = padded_uv / TEXTURE_PIXEL_SIZE;

	// 1. Soft multi-tap contact shadow
	vec2 sh_uv = padded_uv - shadow_offset_px * TEXTURE_PIXEL_SIZE;
	float r_inner = max(0.5, border_width_px * 0.85);
	float r_outer = r_inner + shadow_softness_px;
	float sh_acc = (in_uv_bounds(sh_uv) ? texture(TEXTURE, sh_uv).a : 0.0) * 1.5;
	float weight_sum = 1.5;
	for (int i = 0; i < 4; i++) {
		float ang = float(i) * 1.5707963;
		vec2 tap_uv = sh_uv + vec2(cos(ang), sin(ang)) * r_inner * TEXTURE_PIXEL_SIZE;
		sh_acc += (in_uv_bounds(tap_uv) ? texture(TEXTURE, tap_uv).a : 0.0);
		weight_sum += 1.0;
	}
	for (int j = 0; j < 8; j++) {
		float ang = float(j) * (6.2831853 / 8.0) + 0.3927;
		vec2 tap_uv = sh_uv + vec2(cos(ang), sin(ang)) * r_outer * TEXTURE_PIXEL_SIZE;
		sh_acc += (in_uv_bounds(tap_uv) ? texture(TEXTURE, tap_uv).a : 0.0) * 0.65;
		weight_sum += 0.65;
	}
	float sh_alpha = clamp((sh_acc / weight_sum) * 1.35, 0.0, 1.0);
	vec4 result = vec4(shadow_color.rgb, sh_alpha * shadow_color.a);

	// 2. Torn paper deckle collar
	vec4 art = in_uv_bounds(padded_uv) ? texture(TEXTURE, padded_uv) : vec4(0.0);
	float collar_a = art.a;
	if (collar_a <= 0.95 && border_width_px > 0.05) {
		float n = tear_noise(px_coord);
		float jitter_radius = max(0.5, border_width_px * (1.0 + (n - 0.5) * 2.0 * deckle_jaggedness));
		float max_a = collar_a;
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * (6.2831853 / 12.0);
			vec2 tap_uv = padded_uv + vec2(cos(ang), sin(ang)) * jitter_radius * TEXTURE_PIXEL_SIZE;
			max_a = max(max_a, in_uv_bounds(tap_uv) ? texture(TEXTURE, tap_uv).a : 0.0);
		}
		for (int j = 0; j < 4; j++) {
			float ang = float(j) * 1.5707963 + 0.3927;
			vec2 tap_uv = padded_uv + vec2(cos(ang), sin(ang)) * (jitter_radius * 0.5) * TEXTURE_PIXEL_SIZE;
			max_a = max(max_a, in_uv_bounds(tap_uv) ? texture(TEXTURE, tap_uv).a : 0.0);
		}
		collar_a = smoothstep(0.28, 0.72, max_a);
	}
	if (collar_a > 0.001) {
		float fiber = value_noise(px_coord * 0.55) - 0.5;
		vec3 deckle_rgb = paper_edge_color.rgb + vec3(fiber * edge_fiber_shading);
		result = blend_over(result, vec4(deckle_rgb, collar_a * paper_edge_color.a));
	}

	// 3. Foreground clipped magazine cutout with inner tear bleed & gloss
	if (art.a > 0.001) {
		if (inner_tear_bleed_px > 0.01) {
			float edge_n = tear_noise(px_coord + vec2(31.0, 14.0));
			vec2 uv_p = padded_uv + vec2(inner_tear_bleed_px * edge_n) * TEXTURE_PIXEL_SIZE;
			vec2 uv_m = padded_uv - vec2(inner_tear_bleed_px * edge_n) * TEXTURE_PIXEL_SIZE;
			float erode = (in_uv_bounds(uv_p) ? texture(TEXTURE, uv_p).a : 0.0)
			            * (in_uv_bounds(uv_m) ? texture(TEXTURE, uv_m).a : 0.0);
			art.a *= smoothstep(0.15, 0.85, erode);
		}

		float grain = (value_noise(px_coord * 0.45) - 0.5) * cutout_grain_strength;
		float diag_gloss = exp(-pow((padded_uv.x * 0.7 + padded_uv.y * 0.5) - 0.58, 2.0) * 18.0) * magazine_gloss;
		art.rgb = clamp(art.rgb + vec3(grain + diag_gloss), vec3(0.0), vec3(1.0));
		result = blend_over(result, art);
	}

	COLOR = vec4(result.rgb * v_modulate.rgb, result.a * v_modulate.a);
}

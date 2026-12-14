shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float crumple_progress : hint_range(0.0, 1.0) = 0.0;
uniform float tape_progress : hint_range(0.0, 1.0) = 0.0;
uniform float wrinkle_memory : hint_range(0.0, 1.0) = 0.0;
uniform vec4 desk_backdrop_color : source_color = vec4(0.11, 0.13, 0.11, 1.0);
uniform vec4 paper_back_color : source_color = vec4(0.86, 0.82, 0.73, 1.0);
uniform vec4 tape_color : source_color = vec4(0.92, 0.87, 0.71, 0.94);

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec3 paper_crease_field(vec2 uv, float scale) {
	vec2 n = floor(uv * scale);
	vec2 f = fract(uv * scale);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 best_offset = vec2(0.0);

	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best_offset = o - 0.5;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float ridge = 1.0 - smoothstep(0.0, 0.14, sqrt(d2) - sqrt(d1));
	return vec3(ridge, best_offset);
}

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	vec2 to_center = SCREEN_UV - center;
	float radial_dist = length(to_center);

	vec3 coarse_fold = paper_crease_field(SCREEN_UV, 7.0);
	vec3 fine_crinkle = paper_crease_field(SCREEN_UV * 1.7 + coarse_fold.yz * 0.15, 16.0);
	float crease_ridge = clamp(coarse_fold.x * 0.75 + fine_crinkle.x * 0.45, 0.0, 1.0);

	float ball_radius = mix(0.95, 0.13, pow(crumple_progress, 0.82));
	float jagged_rim = (coarse_fold.y + fine_crinkle.z) * 0.09 * crumple_progress;
	float inside_sheet = 1.0 - smoothstep(ball_radius - 0.015, ball_radius + 0.008, radial_dist + jagged_rim);

	float fold_strength = crumple_progress * 0.16 + wrinkle_memory * 0.025;
	vec2 facet_shift = (coarse_fold.yz * 0.7 + fine_crinkle.yz * 0.3) * fold_strength;
	vec2 pinched_uv = center + to_center / max(0.18, 1.0 - crumple_progress * 0.78) + facet_shift;
	vec2 clamped_uv = clamp(pinched_uv, vec2(0.002), vec2(0.998));

	vec3 scene_rgb = texture(screen_tex, clamped_uv).rgb;

	float back_flap = smoothstep(ball_radius * 0.68, ball_radius * 0.96, radial_dist + jagged_rim) * crumple_progress;
	vec3 paper_rgb = mix(scene_rgb, paper_back_color.rgb, back_flap * 0.85);

	float crease_intensity = max(crumple_progress, wrinkle_memory * 0.55);
	paper_rgb -= vec3(crease_ridge * 0.24 * crease_intensity);
	paper_rgb += vec3(coarse_fold.y * 0.12 * crease_intensity);

	vec4 composed = mix(desk_backdrop_color, vec4(paper_rgb, 1.0), inside_sheet);

	float diag_tl = abs((SCREEN_UV.x + SCREEN_UV.y) - 0.34);
	float diag_br = abs((SCREEN_UV.x + SCREEN_UV.y) - 1.66);
	float tape_band = (1.0 - smoothstep(0.038, 0.042, diag_tl)) * step(SCREEN_UV.x, tape_progress * 0.42)
	                + (1.0 - smoothstep(0.038, 0.042, diag_br)) * step(1.0 - tape_progress * 0.42, SCREEN_UV.x);
	tape_band = clamp(tape_band, 0.0, 1.0);

	COLOR = mix(composed, vec4(tape_color.rgb, 1.0), tape_band * tape_color.a);
}

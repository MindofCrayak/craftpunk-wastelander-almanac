shader_type canvas_item;
// Back-most layer: E-Ink "Drafting" Art Background
// Renders customizable drafting paper, technical grid lines, tick marks, and subtle e-ink grain.

uniform vec4 paper_color : source_color = vec4(0.91, 0.88, 0.81, 1.0);
uniform vec4 ink_color : source_color = vec4(0.14, 0.13, 0.12, 1.0);
uniform float grid_size : hint_range(16.0, 128.0) = 48.0;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.035;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = FRAGCOORD.xy;
	float grain = (hash12(floor(px * 0.5)) - 0.5) * grain_strength;
	vec3 col = paper_color.rgb + vec3(grain);

	// Major and minor drafting grid lines
	vec2 mod_minor = mod(px, grid_size);
	vec2 mod_major = mod(px, grid_size * 4.0);
	float minor_line = step(mod_minor.x, 1.0) + step(mod_minor.y, 1.0);
	float major_line = step(mod_major.x, 1.6) + step(mod_major.y, 1.6);

	col = mix(col, ink_color.rgb, clamp(minor_line * 0.10 + major_line * 0.22, 0.0, 0.35));
	COLOR = vec4(col, 1.0);
}

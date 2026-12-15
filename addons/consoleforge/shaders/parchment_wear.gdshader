shader_type canvas_item;
// ConsoleForge v8.0 — Native Godot 4 Parchment / Manuscript Wear & Edge Burn Shader.

uniform float edge_burn : hint_range(0.0, 1.0) = 0.35;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.08;
uniform vec4 burn_color : source_color = vec4(0.28, 0.17, 0.08, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float n = hash21(floor(UV * 256.0)) - 0.5;
	col.rgb += vec3(n * grain_strength);
	vec2 edge = abs(UV - vec2(0.5)) * 2.0;
	float dist = max(edge.x, edge.y);
	float mask = smoothstep(0.68, 1.0, dist) * edge_burn;
	col.rgb = mix(col.rgb, burn_color.rgb, mask);
	COLOR = col;
}

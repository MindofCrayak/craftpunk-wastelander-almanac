shader_type canvas_item;
// Clipped Magazine & Paper-Doll Cutout Shader
// Supports Matte (newsprint/cardstock) vs. Glossy (magazine sheen) finishes.

uniform float glossiness : hint_range(0.0, 1.0) = 0.65; // 0 = matte paper, 1 = glossy magazine
uniform float paper_grain : hint_range(0.0, 0.1) = 0.03;
uniform vec2 light_dir = vec2(0.45, -0.55);
uniform vec4 edge_paper_color : source_color = vec4(0.95, 0.92, 0.86, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float grain = (hash12(floor(FRAGCOORD.xy)) - 0.5) * paper_grain * (1.0 - glossiness * 0.7);
	vec3 col = tex.rgb + vec3(grain);

	// Subtle glossy magazine specular band across UV
	float sheen_axis = dot(UV - vec2(0.5), normalize(light_dir));
	float sheen = exp(-pow((sheen_axis - 0.12) * 4.5, 2.0)) * glossiness * 0.28;
	col += vec3(sheen);

	// Crisp cut-paper rim near UV edges
	float border = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float cut_edge = 1.0 - smoothstep(0.0, 0.03, border);
	col = mix(col, edge_paper_color.rgb, cut_edge * 0.35);

	COLOR = vec4(col, tex.a);
}

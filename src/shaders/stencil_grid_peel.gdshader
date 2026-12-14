shader_type canvas_item;
// Radial Spark Drafting-Grid Peel transition shader with torn deckle paper edge.

uniform float peel_progress : hint_range(0.0, 1.5) = 0.0;
uniform vec2 peel_origin_uv = vec2(0.5, 0.5);
uniform vec4 grid_bg_color : source_color = vec4(0.13, 0.18, 0.16, 1.0);
uniform vec4 grid_line_color : source_color = vec4(0.68, 0.84, 0.75, 0.45);
uniform float grid_density = 42.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	if (peel_progress <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float dist = distance(UV, peel_origin_uv);
		float tear_jag = (hash12(floor(UV * 64.0)) - 0.5) * 0.10;
		float edge = dist + tear_jag;

		vec2 g = abs(fract(UV * grid_density - 0.5) - 0.5) / fwidth(UV * grid_density);
		float line_alpha = 1.0 - min(min(g.x, g.y), 1.0);
		vec4 drafting_surface = mix(grid_bg_color, grid_line_color, line_alpha);

		float torn_rim = smoothstep(peel_progress - 0.025, peel_progress - 0.005, edge)
		               * (1.0 - smoothstep(peel_progress - 0.005, peel_progress + 0.01, edge));

		float show_grid = 1.0 - smoothstep(peel_progress - 0.01, peel_progress + 0.01, edge);
		vec4 final_col = mix(vec4(0.0), drafting_surface, show_grid);
		final_col = mix(final_col, vec4(0.95, 0.93, 0.88, 1.0), torn_rim);
		COLOR = final_col;
	}
}

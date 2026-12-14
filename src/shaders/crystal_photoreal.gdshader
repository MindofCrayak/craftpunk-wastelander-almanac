shader_type canvas_item;
// Photorealistic Meteor Crystal Shader
// High-contrast faceted speculars + internal iridescent shimmer so crystals pop off the collage.

uniform vec4 crystal_tint : source_color = vec4(0.20, 0.92, 0.42, 1.0);
uniform float pulse_speed : hint_range(0.0, 5.0) = 1.8;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	float angle = atan(centered.y, centered.x);

	// Sharp geometric facets
	float facet = abs(sin(angle * 3.0 + dist * 2.5));
	float core_glow = 1.0 - smoothstep(0.0, 0.95, dist);
	float glint = pow(max(0.0, cos(angle * 2.0 - TIME * pulse_speed)), 8.0) * 0.65;

	vec3 base = crystal_tint.rgb * (0.55 + 0.55 * facet + 0.35 * core_glow);
	vec3 final_col = base + vec3(glint) * (0.6 + 0.4 * crystal_tint.rgb);

	float alpha = texture(TEXTURE, UV).a * COLOR.a;
	COLOR = vec4(final_col, alpha);
}

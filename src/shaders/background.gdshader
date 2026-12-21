shader_type canvas_item;

uniform vec4 color_top : source_color = vec4(0.106, 0.133, 0.220, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.051, 0.071, 0.129, 1.0);
uniform vec4 accent_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform int pattern_mode = 0;
uniform float pattern_alpha : hint_range(0.0, 0.5) = 0.08;

void fragment() {
	vec2 uv = UV;
	float grad_t = smoothstep(0.0, 1.0, uv.y);
	vec3 col = mix(color_top.rgb, color_bottom.rgb, grad_t);

	// Soft radial spotlight behind the container
	float d = distance(uv, vec2(0.5, 0.62));
	col += accent_color.rgb * smoothstep(0.65, 0.0, d) * 0.10;

	float pat = 0.0;
	if (pattern_mode == 0) {
		// Subtle drifting diagonal dots (Slate Studio)
		vec2 p = uv * vec2(12.0, 21.0) + vec2(TIME * 0.08, TIME * 0.04);
		vec2 f = fract(p) - 0.5;
		pat = smoothstep(0.16, 0.06, length(f));
	} else if (pattern_mode == 1) {
		// Synthwave perspective grid lines
		vec2 g = abs(fract(uv * vec2(10.0, 18.0) + vec2(0.0, TIME * 0.12)) - 0.5);
		float line_x = smoothstep(0.47, 0.495, g.x);
		float line_y = smoothstep(0.47, 0.495, g.y);
		pat = max(line_x, line_y) * smoothstep(0.2, 0.95, uv.y);
	} else if (pattern_mode == 2) {
		// Zen paper wash waves
		float wave = sin(uv.y * 28.0 + sin(uv.x * 6.0 + TIME * 0.18) * 1.4);
		pat = smoothstep(0.75, 0.98, wave) * 0.55;
		// Subtle paper grain
		float grain = fract(sin(dot(uv * 320.0, vec2(12.9898, 78.233))) * 43758.5453);
		col += (grain - 0.5) * 0.025;
	} else {
		// Candy bubbles
		vec2 p = uv * vec2(7.0, 12.0) - vec2(0.0, TIME * 0.14);
		vec2 f = fract(p) - 0.5;
		float ring = abs(length(f) - 0.24);
		pat = smoothstep(0.05, 0.01, ring);
	}

	col = mix(col, accent_color.rgb, clamp(pat * pattern_alpha, 0.0, 0.35));
	COLOR = vec4(col, 1.0);
}

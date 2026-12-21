shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform float gloss_strength : hint_range(0.0, 1.0) = 0.42;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.08;
uniform float ice_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	// Sphere normal lighting from top-left
	float z = sqrt(max(0.0, 1.0 - r * r));
	vec3 n = normalize(vec3(p.x, p.y, z));
	vec3 light_dir = normalize(vec3(-0.42, -0.52, 0.74));
	float ndl = max(0.0, dot(n, light_dir));

	// Base shaded body
	vec3 col = base_color.rgb * (0.72 + 0.36 * ndl);

	// Soft fresnel rim
	float rim = pow(1.0 - z, 2.6);
	col += mix(base_color.rgb, vec3(1.0), 0.55) * rim * (rim_strength + glow_strength * 0.65);

	// Specular highlight pill
	vec3 half_v = normalize(light_dir + vec3(0.0, 0.0, 1.0));
	float spec = pow(max(0.0, dot(n, half_v)), 18.0);
	col += vec3(1.0) * spec * gloss_strength;

	// Ice frost overlay
	if (ice_amount > 0.01) {
		vec3 frost = vec3(0.80, 0.96, 1.0);
		float facet = step(0.15, abs(sin(p.x * 5.0 + p.y * 4.0))) * 0.2;
		col = mix(col, frost, ice_amount * (0.38 + facet));
	}

	// Bomb / Magnet warning pulse
	if (pulse_amount > 0.01) {
		col = mix(col, vec3(1.0, 0.28, 0.32), pulse_amount * 0.55);
	}

	float alpha = smoothstep(1.0, 0.965, r);
	COLOR = vec4(col, alpha);
}

shader_type spatial;
render_mode fog_disabled, depth_draw_always;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rock_top_col : source_color = vec3(0.068, 0.105, 0.128);
uniform vec3 rock_deep_col : source_color = vec3(0.015, 0.036, 0.062);
uniform vec3 abyss_black : source_color = vec3(0.01176, 0.04314, 0.07843);

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.05) {
		discard;
	}

	float depth = clamp(-world_pos.y / 28.5, 0.0, 1.0);
	vec3 base_col = mix(rock_top_col, rock_deep_col, smoothstep(0.06, 0.72, depth));
	base_col = mix(base_col, abyss_black * 0.75, smoothstep(0.60, 1.0, depth));

	// Faint organic noise-warped caustic ripples across upper rock pillar near surface (0 to ~9.5m)
	float surf_in = smoothstep(0.05, 0.45, -world_pos.y);
	float surf_out = 1.0 - smoothstep(2.0, 9.5, -world_pos.y);
	float caustic_mask = surf_in * surf_out;

	vec2 cp = vec2(world_pos.x * 0.65 + world_pos.z * 0.35, world_pos.y * 0.38);
	float warp_a = noise2(cp * 1.15 + vec2(TIME * 0.32, -TIME * 0.24)) * 2.8;
	float warp_b = noise2(cp * 2.05 + vec2(-TIME * 0.28, TIME * 0.36)) * 1.5;
	float w1 = sin(cp.x * 2.4 + warp_a + TIME * 0.85) * 0.5 + 0.5;
	float w2 = sin(cp.y * 2.9 - warp_b - TIME * 1.05) * 0.5 + 0.5;
	float patch_mod = noise2(cp * 1.65 + vec2(TIME * 0.18, TIME * 0.22));
	float caustic = pow(clamp(w1 * w2 * (0.35 + 0.95 * patch_mod), 0.0, 1.0), 1.65);

	float facing_bias = clamp(world_norm.y * 0.42 + 0.68, 0.30, 1.0);
	vec3 caustic_col = mix(vec3(0.18, 0.68, 0.74), vec3(0.46, 0.64, 0.54), dawn_t * 0.4);
	float caustic_strength = caustic * caustic_mask * facing_bias * 0.28 * mix(1.0, 0.38, threat_dim);

	float dim_mult = mix(1.0, 0.62, threat_dim);
	ALBEDO = base_col * dim_mult + caustic_col * (caustic_strength * 0.30);
	ROUGHNESS = 0.90;
	SPECULAR = 0.14;
	EMISSION = caustic_col * caustic_strength * side_t;
	ALPHA = side_t;
}

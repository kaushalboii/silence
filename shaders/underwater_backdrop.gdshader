shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 top_teal : source_color = vec3(0.05882, 0.29020, 0.33333);
uniform vec3 mid_blue : source_color = vec3(0.03922, 0.18431, 0.28235);
uniform vec3 far_haze_blue : source_color = vec3(0.05098, 0.22353, 0.33333);
uniform vec3 abyss_black : source_color = vec3(0.01176, 0.04314, 0.07843);

varying vec3 world_pos;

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
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.08) {
		discard;
	}

	// Map across visible vertical column at far backdrop depth (z = -48, screen bottom ~ -49)
	float depth = clamp(-world_pos.y / 44.0, 0.0, 1.0);

	// Surface teal (#0F4A55) -> bluer far-water haze -> deep blue-black bottom (#030B14)
	vec3 col = mix(top_teal, mid_blue, smoothstep(0.0, 0.36, depth));
	float mid_band = smoothstep(0.08, 0.32, depth) * (1.0 - smoothstep(0.48, 0.88, depth));
	col = mix(col, far_haze_blue, mid_band * 0.42);
	col = mix(col, abyss_black, smoothstep(0.38, 0.94, depth));

	// Subtle distant deep-water haze & soft diffused light variation
	float haze_n = noise2(vec2(world_pos.x * 0.08 + TIME * 0.025, world_pos.y * 0.055 - TIME * 0.02));
	float rays = pow(haze_n, 2.0) * (1.0 - smoothstep(0.05, 0.72, depth));
	col += vec3(0.025, 0.11, 0.17) * rays;

	// Warm tint near surface at dawn
	col = mix(col, vec3(0.14, 0.24, 0.24), dawn_t * (1.0 - depth) * 0.45);

	// Crisp bright meniscus right under y=0
	float surface_glow = smoothstep(0.65, 0.0, abs(world_pos.y));
	col += vec3(0.055, 0.21, 0.23) * surface_glow * 0.55;

	// Proximity dread dimming
	col *= mix(1.0, 0.50, threat_dim);

	ALBEDO = col;
	ALPHA = side_t;
}

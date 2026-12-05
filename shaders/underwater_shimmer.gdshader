shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), u);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.03) {
		discard;
	}

	float dist_below = max(0.0, 0.02 - world_pos.y);
	float depth_u = clamp(dist_below / 1.75, 0.0, 1.0);
	float vert_fade = pow(1.0 - depth_u, 2.25);

	// Organic multi-scale warped caustic shimmer just beneath the surface
	float warp = noise1(world_pos.x * 0.37 + TIME * 0.65) * 2.2
		+ noise1(world_pos.x * 0.83 - TIME * 0.95) * 1.1;
	float w1 = sin(world_pos.x * 0.73 + warp + TIME * 1.65) * 0.5 + 0.5;
	float w2 = sin(world_pos.x * 1.41 - warp * 0.85 - TIME * 2.05) * 0.5 + 0.5;
	float w3 = noise1(world_pos.x * 1.95 + TIME * 1.8 - dist_below * 2.2);
	float caustics = pow(clamp(w1 * w2 * (0.45 + 0.75 * w3), 0.0, 1.0), 1.35);

	// Soft meniscus glint right at y=0 modulated gently by ripples
	float meniscus_wave = 0.65 + 0.35 * sin(world_pos.x * 0.62 + warp + TIME * 1.4);
	float meniscus = exp(-dist_below * 8.0) * meniscus_wave;
	float horiz_fade = 1.0 - smoothstep(32.0, 48.0, abs(world_pos.x));

	vec3 base_teal = vec3(0.20, 0.78, 0.82);
	vec3 glint_cyan = vec3(0.64, 0.96, 0.98);
	vec3 col = mix(base_teal, glint_cyan, clamp(caustics * 0.85 + meniscus * 0.45, 0.0, 1.0));
	col = mix(col, vec3(0.88, 0.76, 0.58), dawn_t * 0.35);

	float strength = (0.14 * vert_fade + caustics * 0.52 * vert_fade + 0.34 * meniscus) * horiz_fade * side_t;
	ALBEDO = col * strength;
	ALPHA = clamp(strength * 1.25, 0.0, 1.0);
}

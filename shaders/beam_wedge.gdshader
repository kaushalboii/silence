shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, fog_disabled;

uniform vec3 beam_color : source_color = vec3(1.0, 0.84, 0.48);
uniform vec3 core_color : source_color = vec3(1.0, 0.96, 0.84);
uniform float intensity = 1.0;
uniform float aim_mode = 0.0; // 0 = burning, 1 = aiming
uniform float flicker = 1.0;
uniform float is_inner_core = 0.0;
uniform float fade_mult : hint_range(0.0, 1.0) = 1.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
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
	// UV.x: 0 at lamp origin, 1 at far tip of beam
	// UV.y: 0..1 around cone circumference
	float dist_t = clamp(UV.x, 0.0, 1.0);
	float t = TIME;

	// Soft volumetric edge falloff from cone normal vs view direction
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge_soft = pow(smoothstep(0.02, 0.80, ndotv), mix(1.55, 1.85, is_inner_core));

	// Smooth entry at lantern glass, brightest near the lamp, fading smoothly to 0 at the tip
	float lamp_entry = smoothstep(0.0, 0.035, dist_t);
	float lamp_hot = exp(-dist_t * mix(2.25, 3.0, is_inner_core));
	float tip_fade = 1.0 - smoothstep(mix(0.36, 0.22, is_inner_core), 1.0, dist_t);
	float length_falloff = lamp_entry * mix(0.18, 1.0, lamp_hot) * tip_fade;

	// Subtle drifting sea mist / dust currents inside the cone (smooth continuous noise)
	vec2 mist_uv1 = vec2(dist_t * 3.6 - t * 0.18, UV.y * 2.0 + world_pos.y * 0.14 + t * 0.05);
	vec2 mist_uv2 = vec2(dist_t * 6.2 - t * 0.24, (world_pos.x - world_pos.z) * 0.16 + t * 0.04);
	float mist = value_noise(mist_uv1) * 0.6 + value_noise(mist_uv2) * 0.4;
	float mist_mod = mix(0.86, 1.16, mist);

	// Smooth circular micro-glint specks (zero square grid edges)
	vec2 gp = vec2(dist_t * 18.0 - t * 0.65, (world_pos.x + world_pos.y * 1.1 + world_pos.z * 0.8) * 1.35 + t * 0.25);
	vec2 g_cell = floor(gp);
	vec2 g_local = fract(gp) - 0.5;
	float g_rand = hash21(g_cell);
	vec2 g_off = vec2(hash21(g_cell + 13.7), hash21(g_cell + 29.3)) * 0.45 - 0.225;
	float dot_r = 1.0 - smoothstep(0.02, 0.18, length(g_local - g_off));
	float twinkle = 0.5 + 0.5 * sin(t * 7.5 + g_rand * 42.0);
	float spray_glint = dot_r * step(0.68, g_rand) * twinkle * (1.0 - dist_t * 0.65) * edge_soft * mix(0.55, 0.14, aim_mode);

	// Color gradient: hot cream-white near the lamp -> warm golden amber toward the tip
	float col_t = smoothstep(0.03, 0.52, dist_t);
	vec3 grad_col = mix(core_color, beam_color, col_t * mix(1.0, 0.38, is_inner_core));

	float mode_mult = mix(intensity, 0.35 * flicker, aim_mode);
	float layer_gain = mix(0.75, 1.25, is_inner_core);
	float alpha_gain = mix(0.66, 0.78, is_inner_core);

	vec3 col = grad_col * mode_mult * layer_gain * mist_mod + core_color * spray_glint;
	float alpha = edge_soft * length_falloff * mist_mod * mix(alpha_gain, 0.38, aim_mode) * flicker;
	alpha = clamp(alpha + spray_glint * 0.55, 0.0, 1.0);

	ALBEDO = col;
	ALPHA = alpha * fade_mult;
}

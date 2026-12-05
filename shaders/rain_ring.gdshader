shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;

uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;

uniform vec3 beam_origin = vec3(0.0, 6.6, 0.0);
uniform vec3 beam_dir = vec3(1.0, 0.0, 0.0);
uniform float beam_reach = 18.0;
uniform float beam_half_angle = 0.1745;
uniform float beam_strength = 0.0;

varying vec3 world_pos;
varying float v_age;
varying float v_alpha;

void vertex() {
	float phase = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float rad_scale = INSTANCE_CUSTOM.b;
	v_alpha = INSTANCE_CUSTOM.a;

	float age = fract(phase + TIME * speed);
	v_age = age;
	float grow = mix(0.18, 1.0, age) * rad_scale;
	VERTEX.xz *= grow;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float above_vis = 1.0 - smoothstep(0.12, 0.60, side_t);
	if (rain_intensity <= 0.005 || above_vis <= 0.005) {
		discard;
	}

	float dist_uv = length(UV - vec2(0.5)) * 2.0;
	float ring_band = 1.0 - smoothstep(0.0, 0.21, abs(dist_uv - 0.72));
	if (ring_band <= 0.005) {
		discard;
	}

	float life_fade = smoothstep(0.0, 0.10, v_age) * pow(1.0 - v_age, 1.35);

	float beam_lit = 0.0;
	if (beam_strength > 0.005) {
		float b_len_xz = length(beam_dir.xz);
		vec2 dir_xz = b_len_xz > 0.01 ? (beam_dir.xz / b_len_xz) : vec2(1.0, 0.0);
		vec2 to_p = world_pos.xz - beam_origin.xz;
		float along = dot(to_p, dir_xz);
		float perp = abs(dot(to_p, vec2(-dir_xz.y, dir_xz.x)));
		float hw = max(0.35, along * tan(beam_half_angle));
		float across = 1.0 - smoothstep(hw * 0.25, hw * 1.15, perp);
		float range_f = smoothstep(1.0, 3.5, along) * (1.0 - smoothstep(beam_reach * 0.74, beam_reach * 1.06, along));
		beam_lit = across * range_f * step(0.0, along) * beam_strength;
	}

	vec3 base_col = vec3(0.62, 0.80, 0.92);
	base_col += vec3(0.35, 0.45, 0.62) * lightning_flash;
	vec3 col = mix(base_col, vec3(1.0, 0.90, 0.62), clamp(beam_lit * 0.85, 0.0, 1.0));

	float alpha = ring_band * life_fade * v_alpha * above_vis * (0.38 + 0.42 * rain_intensity + beam_lit * 0.38 + lightning_flash * 0.24);
	alpha *= (1.0 - dawn_t * 0.65);

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.82);
}

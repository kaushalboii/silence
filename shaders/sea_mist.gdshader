shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;

uniform float is_side_plane = 0.0;
uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float moon_breakthrough : hint_range(0.0, 1.0) = 0.45;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform float surge_mist : hint_range(0.0, 1.0) = 0.0;

uniform vec3 beam_origin = vec3(0.0, 6.6, 0.0);
uniform vec3 beam_dir = vec3(1.0, 0.0, 0.0);
uniform float beam_reach = 18.0;
uniform float beam_half_angle = 0.1745;
uniform float beam_strength = 0.0;
uniform float beam_is_burning = 0.0;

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

float mist_fbm(vec2 p) {
	float v = 0.0;
	v += 0.62 * noise2(p);
	v += 0.38 * noise2(p * 2.13 + vec2(7.3, 11.9));
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float mist_density = 0.0;
	float view_fade = 1.0;
	float beam_lit = 0.0;
	float edge_surge = 0.0;

	if (is_side_plane < 0.5) {
		// Horizontal sea mist bank plane at y ~ 0.32 (top-down view)
		view_fade = 1.0 - smoothstep(0.15, 0.72, side_t);
		if (view_fade <= 0.005) {
			discard;
		}
		float dist_center = length(world_pos.xz);
		// Keep central island rock sharp while swirling mist around shore & outer sea
		float island_clear = smoothstep(3.3, 6.2, dist_center);
		float outer_fade = 1.0 - smoothstep(mix(26.0, 36.0, surge_mist), mix(56.0, 62.0, surge_mist), dist_center);
		float edge_band = smoothstep(13.0, 26.0, dist_center);
		edge_surge = surge_mist * edge_band;

		vec2 p1 = world_pos.xz * 0.072 + vec2(-t * 0.042, t * 0.016);
		vec2 p2 = world_pos.xz * 0.145 + vec2(-t * 0.068, -t * 0.024);
		float n1 = mist_fbm(p1);
		float n2 = mist_fbm(p2 + vec2(n1 * 0.35, 0.0));
		float bank = smoothstep(0.36, 0.78, n1 * 0.60 + n2 * 0.40);
		float wisp = smoothstep(0.32, 0.80, n2);

		if (beam_strength > 0.005) {
			float b_len_xz = length(beam_dir.xz);
			vec2 dir_xz = b_len_xz > 0.01 ? (beam_dir.xz / b_len_xz) : vec2(1.0, 0.0);
			vec2 to_p = world_pos.xz - beam_origin.xz;
			float along = dot(to_p, dir_xz);
			float perp = abs(dot(to_p, vec2(-dir_xz.y, dir_xz.x)));
			float hw = max(0.42, along * tan(beam_half_angle) * 1.12);
			float across = 1.0 - smoothstep(hw * 0.22, hw * 1.18, perp);
			float range_f = smoothstep(0.9, 3.2, along) * (1.0 - smoothstep(beam_reach * 0.76, beam_reach * 1.06, along));
			beam_lit = across * range_f * step(0.0, along) * beam_strength;
		}

		// Beam illuminates even lighter mist tendrils inside the cone
		float lit_boost = clamp(beam_lit * 1.85, 0.0, 1.0);
		mist_density = mix(bank * 0.94, max(bank, wisp * 0.82), lit_boost);
		mist_density = mix(mist_density, clamp(mist_density + 0.42, 0.0, 1.0), edge_surge);
		mist_density *= island_clear * outer_fade;
	} else {
		// Vertical low sea mist bank hugging the waterline in side view
		view_fade = smoothstep(0.22, 0.82, side_t);
		if (view_fade <= 0.005 || world_pos.y < -0.05) {
			discard;
		}
		float vert_fade = smoothstep(-0.04, 0.25, world_pos.y) * (1.0 - smoothstep(0.85, 4.3, world_pos.y));
		float horiz_fade = 1.0 - smoothstep(mix(30.0, 40.0, surge_mist), 62.0, abs(world_pos.x));
		// Leave lighthouse tower core slightly clearer
		float tower_clear = smoothstep(1.2, 3.8, abs(world_pos.x));
		float edge_band = smoothstep(11.0, 25.0, abs(world_pos.x));
		edge_surge = surge_mist * edge_band;

		vec2 p1 = vec2(world_pos.x * 0.068 - t * 0.048, world_pos.y * 0.34);
		vec2 p2 = vec2(world_pos.x * 0.14 - t * 0.075, world_pos.y * 0.55 + 3.1);
		float n1 = mist_fbm(p1);
		float n2 = mist_fbm(p2 + vec2(n1 * 0.3, 0.0));
		float bank = smoothstep(0.31, 0.72, n1 * 0.60 + n2 * 0.40);
		float wisp = smoothstep(0.26, 0.74, n2);

		if (beam_strength > 0.005) {
			float b_len_xy = length(beam_dir.xy);
			vec2 bdir_xy = b_len_xy > 0.01 ? (beam_dir.xy / b_len_xy) : vec2(1.0, 0.0);
			vec2 to_p = world_pos.xy - beam_origin.xy;
			float t_ray = dot(to_p, bdir_xy);
			float t_clamped = clamp(t_ray, 0.0, beam_reach);
			float d_perp = length(world_pos.xy - (beam_origin.xy + bdir_xy * t_clamped));
			float r_cone = max(0.42, t_ray * tan(beam_half_angle) * 1.15);
			float across = 1.0 - smoothstep(r_cone * 0.20, r_cone * 1.18, d_perp);
			float range_f = smoothstep(0.8, 3.0, t_ray) * (1.0 - smoothstep(beam_reach * 0.76, beam_reach * 1.06, t_ray));
			beam_lit = across * range_f * step(0.0, t_ray) * beam_strength;
		}

		float lit_boost = clamp(beam_lit * 1.85, 0.0, 1.0);
		mist_density = mix(bank * 0.96, max(bank, wisp * 0.84), lit_boost);
		mist_density = mix(mist_density, clamp(mist_density + 0.42, 0.0, 1.0), edge_surge);
		mist_density *= vert_fade * horiz_fade * (0.40 + 0.60 * tower_clear);
	}

	if (mist_density <= 0.003) {
		discard;
	}

	vec3 base_mist = vec3(0.18, 0.27, 0.37);
	base_mist = mix(base_mist, vec3(0.32, 0.44, 0.56), moon_breakthrough * 0.36);
	base_mist += vec3(0.45, 0.58, 0.78) * lightning_flash * 0.75;
	vec3 dawn_mist = mix(vec3(0.56, 0.34, 0.36), vec3(0.84, 0.66, 0.44), smoothstep(0.40, 1.0, dawn_t));
	base_mist = mix(base_mist, dawn_mist, smoothstep(0.05, 0.75, dawn_t) * 0.75);

	float glow_t = clamp(beam_lit * mix(1.4, 2.0, beam_is_burning), 0.0, 1.0);
	vec3 beam_glow_col = mix(vec3(0.88, 0.78, 0.52), vec3(1.0, 0.88, 0.54), beam_is_burning);
	vec3 col = mix(base_mist, beam_glow_col, glow_t * 0.92);

	float side_boost = mix(1.0, 1.38, is_side_plane);
	float base_alpha = mist_density * mix(0.24 * side_boost, 0.64, glow_t);
	base_alpha *= (1.0 + lightning_flash * 0.35 + edge_surge * 1.15) * (1.0 - dawn_t * 0.76) * view_fade;

	ALBEDO = col;
	ALPHA = clamp(base_alpha, 0.0, mix(0.76, 0.88, edge_surge));
}

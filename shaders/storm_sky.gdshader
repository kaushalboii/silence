shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;

// layer_mode:
// 0 = side-view deep storm sky backdrop (behind moon)
// 1 = side-view drifting moonlit storm clouds (in front of moon)
// 2 = top-down perimeter storm clouds (around outer edges of view)
uniform int layer_mode = 0;
uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_cam_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float moon_breakthrough : hint_range(0.0, 1.0) = 0.45;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_dir_x : hint_range(-1.0, 1.0) = 0.2;
uniform vec3 moon_pos = vec3(-16.0, 18.0, -78.0);
uniform vec3 sun_pos = vec3(15.0, -4.0, -82.0);
uniform float sun_vis : hint_range(0.0, 1.0) = 0.0;
uniform float is_cylindrical = 0.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * noise2(p);
		p = p * 2.07 + vec2(13.1, 7.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view_ray = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 to_moon = normalize(moon_pos - CAMERA_POSITION_WORLD);
	float cos_moon = max(dot(view_ray, to_moon), 0.0);

	vec3 to_sun = normalize(sun_pos - CAMERA_POSITION_WORLD);
	float cos_sun = max(dot(view_ray, to_sun), 0.0);
	float sun_ang_dist = length(view_ray - to_sun);

	float sky_vis = max(side_t, dawn_cam_t);
	float t_rose = smoothstep(0.04, 0.48, dawn_t);
	float t_gold = smoothstep(0.42, 1.0, dawn_t);
	float moon_set_t = clamp(dawn_t / 0.5, 0.0, 1.0);
	float moon_fade = 1.0 - smoothstep(0.06, 0.48, dawn_t);

	if (layer_mode == 0) {
		// Side/dawn-view sky backdrop behind moon, sun, and clouds
		if (sky_vis <= 0.005 || world_pos.y < -0.5) {
			discard;
		}
		float sky_h = clamp(world_pos.y / 65.0, 0.0, 1.0);
		vec3 night_hor = vec3(0.045, 0.072, 0.118);
		vec3 night_zen = vec3(0.012, 0.020, 0.042);

		vec3 rose_hor = vec3(0.74, 0.31, 0.36);
		vec3 rose_zen = vec3(0.11, 0.15, 0.34);

		vec3 gold_hor = vec3(1.0, 0.76, 0.38);
		vec3 gold_zen = vec3(0.24, 0.42, 0.66);

		vec3 horizon_col = mix(night_hor, rose_hor, t_rose);
		horizon_col = mix(horizon_col, gold_hor, t_gold);
		vec3 zenith_col = mix(night_zen, rose_zen, t_rose);
		zenith_col = mix(zenith_col, gold_zen, t_gold);

		vec3 col = mix(horizon_col, zenith_col, pow(sky_h, 0.62));

		// Moonlit atmospheric glow shrinks and dims smoothly as the moon sinks to the horizon
		float glow_exp = mix(18.0, 96.0, moon_set_t);
		float halo_exp = mix(120.0, 400.0, moon_set_t);
		float moon_glow = pow(cos_moon, glow_exp) * (0.28 + 0.52 * moon_breakthrough) * moon_fade;
		float moon_halo = pow(cos_moon, halo_exp) * (0.18 + 0.55 * moon_breakthrough) * moon_fade;
		col += vec3(0.38, 0.52, 0.70) * moon_glow;
		col += vec3(0.75, 0.86, 1.0) * moon_halo;

		// Distant storm flash on horizon sky
		float flash_x = exp(-pow((world_pos.x * 0.014 - lightning_dir_x) * 1.4, 2.0));
		float flash_y = 1.0 - smoothstep(0.0, 0.72, sky_h);
		col += vec3(0.46, 0.62, 0.88) * lightning_flash * (0.35 + 0.65 * flash_x * flash_y);

		// Faint horizon glow at first, then rising sun disc & corona as the moon sets
		float sun_blush = max(sun_vis, smoothstep(0.08, 0.52, dawn_t) * 0.38);
		if (sun_blush > 0.005) {
			float above_sea = smoothstep(-0.25, 0.45, world_pos.y);
			float wide_blush = pow(cos_sun, 4.0) * (1.0 - smoothstep(0.0, 0.55, sky_h));
			float corona_outer = pow(cos_sun, 22.0);
			float corona_inner = pow(cos_sun, 140.0);
			float sun_disc = 1.0 - smoothstep(0.032, 0.041, sun_ang_dist);

			vec3 blush_col = mix(vec3(0.95, 0.38, 0.30), vec3(1.0, 0.74, 0.36), t_gold);
			vec3 corona_col = mix(vec3(1.0, 0.52, 0.28), vec3(1.0, 0.86, 0.48), t_gold);
			vec3 disc_col = mix(vec3(1.45, 0.76, 0.36), vec3(1.85, 1.52, 0.92), t_gold);

			col += blush_col * wide_blush * 0.40 * sun_blush;
			if (sun_vis > 0.005) {
				col += corona_col * (corona_outer * 0.38 + corona_inner * 0.55) * sun_vis * above_sea;
				col += disc_col * sun_disc * sun_vis * above_sea * 1.15;
			}
		}

		ALBEDO = col;
		ALPHA = smoothstep(0.0, 0.15, sky_vis);
	} else if (layer_mode == 1) {
		// Side/dawn-view storm clouds (in front of moon & rising sun, parting at dawn)
		if (sky_vis <= 0.005 || world_pos.y < -0.15) {
			discard;
		}
		float t = TIME;
		// Clouds slowly drift outward away from the rising sun center as dawn parts them
		float sun_push = clamp((world_pos.x - sun_pos.x) / 18.0, -1.0, 1.0) * dawn_t * 14.0;
		float px = world_pos.x - sun_push;
		vec2 p1 = is_cylindrical > 0.5
			? vec2(world_pos.x * 0.024 - t * 0.014, world_pos.z * 0.024 + world_pos.y * 0.048 + 1.4)
			: vec2(px * 0.028 - t * 0.018, world_pos.y * 0.052 + 1.4);
		vec2 p2 = is_cylindrical > 0.5
			? vec2(world_pos.x * 0.046 - t * 0.022, world_pos.z * 0.046 + world_pos.y * 0.084 - 2.1)
			: vec2(px * 0.054 - t * 0.029, world_pos.y * 0.092 - 2.1);
		float n1 = fbm3(p1);
		float n2 = fbm3(p2 + vec2(n1 * 0.45, 0.0));
		float raw_cloud = n1 * 0.64 + n2 * 0.36;

		// Part clouds around the moon at night, and clear a wide golden opening as dawn breaks
		float moon_window = pow(cos_moon, mix(32.0, 72.0, moon_set_t));
		float moon_core = pow(cos_moon, mix(160.0, 340.0, moon_set_t));
		float night_open = moon_breakthrough * moon_fade * (moon_window * 0.24 + moon_core * 0.30);

		float sun_open = pow(cos_sun, 3.0);
		float low_sky_open = 1.0 - smoothstep(2.0, 32.0, world_pos.y);
		float dawn_part = dawn_t * (0.28 + 0.38 * sun_open + 0.16 * low_sky_open);

		float cloud_density = raw_cloud - night_open - dawn_part;
		float cloud_alpha = smoothstep(0.28 + dawn_t * 0.14, 0.70 + dawn_t * 0.08, cloud_density);

		float hor_fade = smoothstep(-0.1, 2.8, world_pos.y);
		float top_fade = 1.0 - smoothstep(55.0, 95.0, world_pos.y);
		cloud_alpha *= hor_fade * top_fade;

		// Cloud shading: dark storm bellies -> twilight rose -> sunlit warm gold rims
		float ridge = smoothstep(0.36, 0.68, n2) * (1.0 - smoothstep(0.62, 0.86, cloud_density));
		vec3 dark_belly = vec3(0.016, 0.025, 0.048);
		dark_belly = mix(dark_belly, vec3(0.24, 0.16, 0.22), t_rose);
		dark_belly = mix(dark_belly, vec3(0.46, 0.36, 0.32), t_gold);

		vec3 mid_cloud = vec3(0.062, 0.092, 0.148);
		mid_cloud = mix(mid_cloud, vec3(0.48, 0.27, 0.30), t_rose);
		mid_cloud = mix(mid_cloud, vec3(0.76, 0.56, 0.38), t_gold);

		vec3 silver_rim = vec3(0.48, 0.62, 0.80);
		vec3 dawn_rim = mix(vec3(0.95, 0.48, 0.42), vec3(1.0, 0.84, 0.48), t_gold);
		vec3 rim_col = mix(silver_rim, dawn_rim, smoothstep(0.08, 0.75, dawn_t));

		float moon_rim_mask = pow(cos_moon, mix(7.0, 26.0, moon_set_t)) * moon_fade;
		float sun_rim_mask = pow(cos_sun, 4.0) * sun_vis;
		vec3 col = mix(dark_belly, mid_cloud, smoothstep(0.30, 0.68, raw_cloud));
		float rim_strength = ridge * (0.34 + 0.95 * moon_rim_mask * (0.38 + 0.62 * moon_breakthrough) + 0.85 * sun_rim_mask);
		col = mix(col, rim_col, clamp(rim_strength, 0.0, 0.92));

		// Soft silver scattering near moon while setting, golden halo scattering near sun as it rises
		col += vec3(0.55, 0.70, 0.88) * pow(cos_moon, mix(20.0, 68.0, moon_set_t)) * (0.24 + 0.56 * moon_breakthrough) * (1.0 - cloud_alpha * 0.45) * moon_fade;
		col += mix(vec3(0.96, 0.48, 0.34), vec3(1.0, 0.82, 0.44), t_gold) * pow(cos_sun, 10.0) * sun_vis * 0.45 * (1.0 - cloud_alpha * 0.35);

		// Lightning internal cloud flash
		float flash_x = exp(-pow((world_pos.x * 0.014 - lightning_dir_x) * 1.35, 2.0));
		float flash_glow = (0.35 + 0.65 * (1.0 - smoothstep(0.35, 0.80, raw_cloud))) * (0.30 + 0.70 * flash_x);
		col += vec3(0.62, 0.78, 1.0) * lightning_flash * flash_glow * 1.15;

		float vis_blend = smoothstep(0.08, 0.55, sky_vis);
		ALBEDO = col;
		ALPHA = clamp(cloud_alpha * 0.92 * vis_blend * (1.0 - dawn_t * 0.42), 0.0, 0.95);
	} else {
		// Top-down perimeter storm clouds (visible at screen edges of above view)
		float above_vis = 1.0 - smoothstep(0.05, 0.50, sky_vis);
		if (above_vis <= 0.005) {
			discard;
		}
		vec2 sc = SCREEN_UV - vec2(0.5, 0.52);
		float edge_r = length(sc * vec2(1.06, 1.24));
		float edge_mask = smoothstep(0.34 + dawn_t * 0.16, 0.64 + dawn_t * 0.16, edge_r);
		if (edge_mask <= 0.005) {
			discard;
		}

		float t = TIME;
		vec2 p1 = world_pos.xz * 0.044 + vec2(-t * 0.024, t * 0.009);
		vec2 p2 = world_pos.xz * 0.090 + vec2(-t * 0.038, -t * 0.015);
		float n1 = fbm3(p1);
		float n2 = fbm3(p2 + vec2(n1 * 0.4, 0.0));
		float raw_cloud = n1 * 0.62 + n2 * 0.38;

		float cloud_alpha = smoothstep(0.28 + dawn_t * 0.25, 0.68 + dawn_t * 0.15, raw_cloud) * edge_mask;
		float ridge = smoothstep(0.34, 0.66, n2);

		float north_bias = clamp(1.0 - SCREEN_UV.y * 1.25, 0.15, 1.0);
		vec3 dark_belly = mix(vec3(0.014, 0.022, 0.044), vec3(0.24, 0.16, 0.22), t_rose);
		dark_belly = mix(dark_belly, vec3(0.42, 0.34, 0.30), t_gold);
		vec3 mid_cloud = mix(vec3(0.058, 0.088, 0.145), vec3(0.46, 0.26, 0.30), t_rose);
		mid_cloud = mix(mid_cloud, vec3(0.72, 0.54, 0.38), t_gold);
		vec3 silver_rim = mix(vec3(0.42, 0.56, 0.76), vec3(1.0, 0.78, 0.46), smoothstep(0.1, 0.85, dawn_t));

		vec3 col = mix(dark_belly, mid_cloud, smoothstep(0.28, 0.68, raw_cloud));
		float rim = ridge * (0.28 + 0.72 * north_bias * (0.35 + 0.65 * moon_breakthrough));
		col = mix(col, silver_rim, clamp(rim, 0.0, 0.82));

		col += vec3(0.58, 0.74, 0.98) * lightning_flash * (0.35 + 0.55 * ridge);

		ALBEDO = col;
		ALPHA = clamp(cloud_alpha * 0.84 * above_vis * (1.0 - dawn_t * 0.68), 0.0, 0.88);
	}
}

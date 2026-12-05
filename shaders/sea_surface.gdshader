// Stylised Animated Water Shader for Compatibility (GLES3 / WebGL2) renderer.
// Based on the techniques of "Pixel Art Water Shader" by taillight-games on godotshaders.com (CC0 / MIT):
// dual scrolling noise vertex waves, dual opposing seamless normal maps, shallow-to-deep color gradient,
// crest tinting, crisp specular glints, and animated noise-warped foam—with pixelation disabled and
// extended with a broken moonlight sparkle path, lighthouse beam water glints/caustics, and dynamic wakes.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform float side_cut : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float kraken_calm : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;
uniform float victory_orbit : hint_range(0.0, 1.0) = 0.0;

// Colors: deep night #061827, shallows #0F4A55
uniform vec3 deep_color : source_color = vec3(0.0235, 0.0941, 0.1529);
uniform vec3 shallow_color : source_color = vec3(0.0588, 0.2902, 0.3333);
uniform vec3 crest_color : source_color = vec3(0.095, 0.365, 0.415);
uniform vec3 foam_color : source_color = vec3(0.82, 0.91, 0.94);

// Vertex waves (two scrolling noise textures)
uniform sampler2D wave_noise_1 : repeat_enable, filter_linear_mipmap;
uniform sampler2D wave_noise_2 : repeat_enable, filter_linear_mipmap;
uniform float wave_speed = 0.04;
uniform float wave_height = 0.15;
uniform float wave_scale_1 = 0.032;
uniform float wave_scale_2 = 0.048;

// Surface detail (two opposing seamless normal maps)
uniform sampler2D normal_map_1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_map_2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float normal_scale_1 = 0.085;
uniform float normal_scale_2 = 0.145;
uniform float normal_speed_1 = 0.038;
uniform float normal_speed_2 = 0.052;
uniform float ripple_strength = 0.44;

// Foam & baked shoreline/rocks/pilings distance field
uniform sampler2D foam_noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D static_shore_tex : repeat_disable, filter_linear;
uniform float shore_map_half_extent = 13.0;
uniform float island_radius = 4.35;

// Moonlight path & storm illumination
uniform vec3 moon_dir = vec3(-0.196, 0.220, -0.955);
uniform vec3 moon_glint_color : source_color = vec3(0.74, 0.88, 1.0);
uniform float moon_breakthrough : hint_range(0.0, 1.0) = 0.45;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;

// Dawn sun path
uniform vec3 sun_dir = vec3(0.18, 0.06, -0.98);
uniform float sun_strength : hint_range(0.0, 1.0) = 0.0;

// Lighthouse beam on the water
uniform vec3 beam_origin = vec3(0.0, 6.6, 0.0);
uniform vec3 beam_dir = vec3(1.0, 0.0, 0.0);
uniform float beam_reach = 18.0;
uniform float beam_half_angle = 0.1745;
uniform float beam_strength = 0.0;
uniform float beam_is_burning = 0.0;
uniform vec3 beam_warm_color : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 beam_glint_color : source_color = vec3(1.0, 0.94, 0.74);

// Dynamic water interactors (flotsam, moving creatures, tentacle)
uniform int wake_count = 0;
uniform vec4 wake_pos_rad[16]; // x, z, radius, strength
uniform vec2 wake_vel[16];     // vx, vz

varying vec3 world_pos;
varying float v_wave_height;
varying vec3 v_wave_normal;

float sample_wave(vec2 xz, float t) {
	vec2 uv1 = xz * wave_scale_1 + vec2(t * wave_speed, t * wave_speed * 0.48);
	vec2 uv2 = xz * wave_scale_2 + vec2(-t * wave_speed * 0.75, t * wave_speed * 0.86);
	float h1 = textureLod(wave_noise_1, uv1, 0.0).r;
	float h2 = textureLod(wave_noise_2, uv2, 0.0).r;
	return h1 * 0.56 + h2 * 0.44;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;

	float h_center = sample_wave(wp.xz, t);
	float eps = 1.0;
	float h_dx = sample_wave(wp.xz + vec2(eps, 0.0), t);
	float h_dz = sample_wave(wp.xz + vec2(0.0, eps), t);

	float cut_z = mix(130.0, 0.05, side_cut);
	float cut_damp = 1.0 - side_cut * smoothstep(2.4, 0.0, abs(wp.z - cut_z));
	float calm_wave = mix(1.0, 0.22, max(dawn_t, kraken_calm * 0.85));

	float disp = (h_center * 2.0 - 1.0) * wave_height * calm_wave * cut_damp;
	VERTEX.y += disp;

	// Macro wave normal from height field slope
	float slope_scale = (wave_height * calm_wave * 2.0 * cut_damp) / eps;
	vec3 wave_n = normalize(vec3((h_center - h_dx) * slope_scale, 1.0, (h_center - h_dz) * slope_scale));
	NORMAL = wave_n;
	v_wave_normal = wave_n;
	v_wave_height = clamp(h_center, 0.0, 1.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float cut_z = mix(130.0, 0.05, side_cut);
	if (world_pos.z > cut_z) {
		discard;
	}

	vec2 xz = world_pos.xz;
	float t = TIME;

	// Dual opposing normal maps at different scales for shimmering ripples
	vec2 nuv1 = xz * normal_scale_1 + vec2(t * normal_speed_1, t * normal_speed_1 * 0.36);
	vec2 nuv2 = xz * normal_scale_2 - vec2(t * normal_speed_2 * 0.84, t * normal_speed_2 * 0.54);
	vec3 n1 = texture(normal_map_1, nuv1).xyz * 2.0 - 1.0;
	vec3 n2 = texture(normal_map_2, nuv2).xyz * 2.0 - 1.0;
	vec3 n_blend = normalize(vec3(n1.xy + n2.xy, max(n1.z * n2.z, 0.15)));

	float calm_ripple = max(dawn_t, kraken_calm * 0.72);
	float eff_ripple = ripple_strength * mix(1.0, 0.36, calm_ripple);
	vec3 n_world = normalize(v_wave_normal + vec3(n_blend.x * eff_ripple, 0.0, n_blend.y * eff_ripple));

	// Foam & caustic noise (two scrolling samples)
	float fn1 = texture(foam_noise_tex, xz * 0.19 + vec2(t * 0.045, -t * 0.032)).r;
	float fn2 = texture(foam_noise_tex, xz * 0.33 + vec2(-t * 0.038, t * 0.052) + n_blend.xy * 0.06).r;
	float foam_noise = fn1 * 0.58 + fn2 * 0.42;

	// Distance to island, waterline rocks, and jetty pilings
	float d_shore = max(0.0, length(xz) - island_radius);
	float d_piling = 10.0;
	vec2 shore_uv = xz / (shore_map_half_extent * 2.0) + 0.5;
	if (shore_uv.x > 0.01 && shore_uv.x < 0.99 && shore_uv.y > 0.01 && shore_uv.y < 0.99) {
		vec2 sd = texture(static_shore_tex, shore_uv).rg;
		d_shore = sd.r * 6.0;
		d_piling = sd.g * 2.0;
	}

	// Shallow teal (#0F4A55) near island & rocks -> deep night water (#061827), plus lighter wave crests
	float shallow_t = 1.0 - smoothstep(0.15, 3.8, d_shore + (foam_noise - 0.5) * 0.75);
	float crest_t = smoothstep(0.46, 0.92, v_wave_height) * mix(1.0, 0.38, max(dawn_t, kraken_calm * 0.75));
	float ripple_crest = smoothstep(0.12, 0.55, abs(n_blend.x) + abs(n_blend.y)) * mix(1.0, 0.45, calm_ripple);

	vec3 base_col = mix(deep_color, shallow_color, shallow_t);
	base_col = mix(base_col, crest_color, crest_t * 0.42 + ripple_crest * 0.08);
	// Warm dawn sky reflection across the calmer morning water
	float far_refl = mix(smoothstep(10.0, -45.0, world_pos.z), smoothstep(4.0, 38.0, length(xz)), victory_orbit);
	vec3 dawn_water = mix(vec3(0.08, 0.16, 0.24), vec3(0.28, 0.22, 0.24), smoothstep(0.05, 0.48, dawn_t) * far_refl);
	vec3 gold_sky_refl = mix(vec3(0.26, 0.30, 0.36), vec3(0.46, 0.38, 0.30), smoothstep(-20.0, 45.0, world_pos.x) * 0.65);
	dawn_water = mix(dawn_water, gold_sky_refl, smoothstep(0.45, 1.0, dawn_t) * far_refl * 0.75);
	base_col = mix(base_col, dawn_water, dawn_t * 0.62);

	// Island & rocks foam ring: wobblier with noise and pulsing gently with the waves
	float wave_pulse = (v_wave_height - 0.5) * 0.45 + sin(d_shore * 2.9 - t * 1.85 + foam_noise * 3.8) * 0.28;
	float wobbly_d = d_shore + (foam_noise - 0.5) * 0.85 - (v_wave_height - 0.5) * 0.34;
	float shore_band = 1.0 - smoothstep(0.0, 1.55, wobbly_d);
	float shore_pulse = smoothstep(0.28, 0.75, 0.52 + wave_pulse * 0.5 + (foam_noise - 0.5) * 0.65);
	float inner_surf = (1.0 - smoothstep(0.0, 0.45, abs(wobbly_d - 0.16))) * (0.70 + 0.30 * crest_t);
	float foam_mask = clamp(shore_band * shore_pulse * 0.88 + inner_surf * 0.92, 0.0, 1.0) * mix(1.0, 0.58, max(dawn_t, kraken_calm * 0.70));

	// Small foam rings around jetty pilings / protruding rocks
	float piling_wob = d_piling + (fn2 - 0.5) * 0.20;
	float piling_ring = (1.0 - smoothstep(0.0, 0.25, abs(piling_wob - 0.16))) * smoothstep(0.26, 0.72, foam_noise);
	foam_mask = max(foam_mask, piling_ring * 0.85 * mix(1.0, 0.65, max(dawn_t, kraken_calm * 0.65)));

	// Dynamic foam rings, bow waves, and directional wakes around flotsam & swimming creatures
	float dyn_foam = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= wake_count) {
			break;
		}
		vec4 actor = wake_pos_rad[i];
		vec2 rel = xz - actor.xy;
		float d2 = dot(rel, rel);
		if (d2 > 144.0) {
			continue;
		}
		float d = sqrt(d2);
		float r = actor.z;
		float strength = actor.w;

		// Wobbly ring around the object
		float r_wob = r + (foam_noise - 0.5) * 0.38 + sin(t * 2.5 + r * 4.0) * 0.08;
		float ring = 1.0 - smoothstep(0.0, 0.34, abs(d - r_wob));
		ring *= smoothstep(0.20, 0.72, foam_noise + 0.22);

		// Directional bow wave & wake trail on moving creatures
		float wake = 0.0;
		float bow_wave = 0.0;
		vec2 vel = wake_vel[i];
		float speed2 = dot(vel, vel);
		if (speed2 > 0.02) {
			float spd = sqrt(speed2);
			vec2 fwd = vel / spd;
			vec2 side_dir = vec2(-fwd.y, fwd.x);
			float back_dist = dot(rel, -fwd);
			float side_dist = abs(dot(rel, side_dir));

			// Heavy broken bow-wave surf pushed ahead of the monster's chest
			float bow_arc_front = r * 0.78 - (side_dist * side_dist) / max(0.65, r * 1.15);
			float bow_noise_off = (foam_noise - 0.5) * 0.65;
			float bow_dist = abs(-back_dist - bow_arc_front + bow_noise_off);
			float bow_span = 1.0 - smoothstep(r * 0.35, r * 1.25, side_dist);
			bow_wave = (1.0 - smoothstep(0.0, 0.62 + r * 0.14, bow_dist)) * bow_span * smoothstep(0.24, 0.74, foam_noise + 0.18) * clamp(spd * 0.85, 0.42, 1.25);

			float max_wake_len = 4.5 + r * 1.3;
			if (back_dist > -0.25 && back_dist < max_wake_len) {
				float v_arm = r * 0.52 + max(back_dist, 0.0) * 0.40;
				float v_line = 1.0 - smoothstep(0.0, 0.55 + max(back_dist, 0.0) * 0.12, abs(side_dist - v_arm + bow_noise_off * 0.75));
				float center_trail = (1.0 - smoothstep(0.0, r * 0.65, side_dist)) * 0.42;
				float back_fade = smoothstep(-0.15, 0.42, back_dist) * (1.0 - smoothstep(max_wake_len * 0.35, max_wake_len, back_dist));
				float wake_breakup = smoothstep(0.24, 0.74, fn2 + 0.16);
				wake = (v_line * 0.92 + center_trail) * back_fade * wake_breakup * clamp(spd * 0.82, 0.42, 1.25);
			}
		}
		float ring_weight = speed2 > 0.02 ? 0.0 : 0.88;
		dyn_foam = max(dyn_foam, (ring * ring_weight + bow_wave * 0.96 + wake * 0.90) * strength);
	}
	foam_mask = clamp(max(foam_mask, dyn_foam), 0.0, 1.0);

	// Moonlight: sharp cool specular glints on ripples forming a broken moon path toward the moon
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 moon_n = normalize(moon_dir);
	vec3 half_moon = normalize(view_dir + moon_n);
	float ndoth_moon = max(dot(n_world, half_moon), 0.0);
	float moon_sparkle = smoothstep(0.982, 0.996, ndoth_moon);
	float moon_s2 = ndoth_moon * ndoth_moon;
	float moon_s4 = moon_s2 * moon_s2;
	float moon_s16 = moon_s4 * moon_s4 * moon_s4 * moon_s4;
	float moon_sheen = moon_s16 * moon_s16 * 0.20;
	float moon_breakup = smoothstep(0.26, 0.82, fn1 * 0.65 + fn2 * 0.35) * (0.45 + 0.55 * crest_t);
	float moon_z_mask = smoothstep(7.0, -5.0, world_pos.z);
	float moon_fade = (1.0 - smoothstep(0.06, 0.48, dawn_t)) * (1.0 - side_cut * 0.7) * moon_z_mask;
	float moon_mod = mix(0.28, 1.55, moon_breakthrough);
	float moon_glint = (moon_sparkle * (0.40 + 0.90 * moon_breakup) + moon_sheen * moon_breakup) * moon_fade * moon_mod;
	float moon_patch_x = exp(-pow((world_pos.x - moon_n.x * 19.4) / 11.5, 2.0));
	float moon_patch_z = smoothstep(5.5, -13.0, world_pos.z) * (1.0 - smoothstep(-34.0, -58.0, world_pos.z));
	float moon_patch = moon_patch_x * moon_patch_z * (0.40 + 0.60 * moon_breakup) * moon_fade * moon_breakthrough;

	// Rising Sun: shimmering golden path laid across the calming water
	float sun_glint_val = 0.0;
	float sun_path_val = 0.0;
	vec3 sun_path_col = mix(vec3(1.0, 0.50, 0.28), vec3(1.0, 0.84, 0.42), smoothstep(0.28, 0.96, dawn_t));
	if (sun_strength > 0.005) {
		vec3 sun_n = normalize(sun_dir);
		vec3 half_sun = normalize(view_dir + sun_n);
		float ndoth_sun = max(dot(n_world, half_sun), 0.0);
		float sun_sparkle = smoothstep(0.955, 0.992, ndoth_sun);
		float sun_s2 = ndoth_sun * ndoth_sun;
		float sun_s4 = sun_s2 * sun_s2;
		float sun_s16 = sun_s4 * sun_s4 * sun_s4 * sun_s4;
		float sun_sheen = sun_s16 * 0.68 + sun_s4 * 0.14;
		float sun_breakup = smoothstep(0.18, 0.80, fn1 * 0.60 + fn2 * 0.40);

		// Perspective-aligned golden path leading from the horizon sun across the sea
		vec2 sun_xz = normalize(vec2(sun_n.x, min(sun_n.z, -0.15)));
		float along_sun = max(dot(xz, sun_xz), -20.0);
		float perp_sun = abs(dot(xz - sun_xz * 12.0, vec2(-sun_xz.y, sun_xz.x)));
		float path_width = mix(2.8, 10.5, clamp((along_sun + 12.0) / 80.0, 0.0, 1.0));
		float sun_col_mask = exp(-pow(perp_sun / path_width, 2.0));
		float sun_z_mask = mix(smoothstep(26.0, -2.0, world_pos.z), smoothstep(-16.0, 8.0, dot(xz, sun_xz)), victory_orbit);

		float fade_s = sun_strength * (1.0 - side_cut * 0.65) * sun_z_mask;
		sun_glint_val = (sun_sparkle * (0.65 + 0.85 * sun_breakup) + sun_sheen * (0.55 + 0.45 * sun_breakup)) * fade_s * (0.45 + 0.75 * sun_col_mask);
		sun_path_val = sun_col_mask * (0.38 + 0.62 * sun_breakup) * fade_s;
	}

	// Lighthouse beam on the water: warm shimmering streak of glints & moving caustic patterns (no foggy blob)
	float beam_mask = 0.0;
	vec2 dir_xz = vec2(1.0, 0.0);
	float along = 0.0;
	float signed_perp = 0.0;
	if (beam_strength > 0.005) {
		float b_len_xz = length(beam_dir.xz);
		if (b_len_xz > 0.01) {
			dir_xz = beam_dir.xz / b_len_xz;
		}
		vec2 to_frag = xz - beam_origin.xz;
		along = dot(to_frag, dir_xz);
		signed_perp = dot(to_frag, vec2(-dir_xz.y, dir_xz.x));

		// Above view: horizontal beam sweep projected along water plane
		float cone_hw = max(0.32, along * tan(beam_half_angle));
		float across_fade = 1.0 - smoothstep(cone_hw * 0.22, cone_hw * 1.15, abs(signed_perp));
		float range_fade = smoothstep(1.2, 4.0, along) * (1.0 - smoothstep(beam_reach * 0.72, beam_reach * 1.06, along));
		float above_mask = across_fade * range_fade * step(0.0, along);

		// Side view: localized water patch where angled beam crosses y = 0
		float side_mask = 0.0;
		if (side_cut > 0.05 && beam_dir.y < -0.015) {
			vec3 bdir_n = normalize(beam_dir);
			float t_ray = clamp(dot(world_pos - beam_origin, bdir_n), 0.0, beam_reach);
			float r_cone = max(0.35, t_ray * tan(beam_half_angle));
			float d3 = length(world_pos - (beam_origin + bdir_n * t_ray));
			side_mask = (1.0 - smoothstep(r_cone * 0.25, r_cone * 1.15, d3)) * (1.0 - smoothstep(beam_reach * 0.72, beam_reach * 1.04, t_ray));
		}

		beam_mask = mix(above_mask, side_mask, smoothstep(0.25, 0.80, side_cut));
	}

	vec3 beam_emission = vec3(0.0);
	float beam_glint_boost = 0.0;
	if (beam_mask > 0.002) {
		// Moving thin caustic filaments animated in beam coordinates + ripple normal warp
		vec2 cuv1 = vec2(along * 0.14 - t * 0.14, signed_perp * 0.20 + t * 0.07) + n_blend.xy * 0.12;
		vec2 cuv2 = vec2(along * 0.22 + t * 0.10, signed_perp * 0.17 - t * 0.11) - n_blend.xy * 0.10;
		float cn1 = texture(foam_noise_tex, cuv1).r;
		float cn2 = texture(foam_noise_tex, cuv2).r;

		float warp1 = (cn1 - 0.5) * 4.4 + n_blend.x * 2.0;
		float warp2 = (cn2 - 0.5) * 4.4 + n_blend.y * 2.0;
		float w_a = abs(sin(along * 0.92 - t * 2.0 + warp1));
		float w_b = abs(sin(signed_perp * 1.15 + t * 1.55 + warp2));
		float fil_a = 1.0 - smoothstep(0.0, 0.24, w_a);
		float fil_b = 1.0 - smoothstep(0.0, 0.24, w_b);
		float caustic_mod = smoothstep(0.20, 0.78, cn1 * 0.55 + cn2 * 0.45);
		float caustics = (max(fil_a, fil_b) * 0.65 + fil_a * fil_b * 0.95) * caustic_mod;

		// Sharp ripple glints from the lamp light across wave facets
		vec3 to_lamp = normalize(beam_origin - world_pos);
		vec3 half_lamp = normalize(view_dir + to_lamp);
		float ndoth_lamp = max(dot(n_world, half_lamp), 0.0);
		float sparkle = smoothstep(0.895, 0.976, ndoth_lamp) * (0.55 + 0.45 * caustic_mod);
		float nl2 = ndoth_lamp * ndoth_lamp;
		float nl4 = nl2 * nl2;
		float sheen = nl4 * nl4 * nl2 * 0.28;

		// Subtle crest-only scatter + crisp caustic filaments + sharp glints (no foggy blob)
		float scatter = 0.18 * crest_t + 0.08 * shallow_t;
		float shimmer_val = (scatter + caustics * 1.28 + sheen) * beam_mask * beam_strength;
		float glint_val = sparkle * 1.80 * beam_mask * beam_strength;

		vec3 caust_col = mix(beam_warm_color, beam_glint_color, clamp(caustics * 0.70, 0.0, 1.0));
		beam_emission = min(caust_col * shimmer_val + beam_glint_color * glint_val, vec3(1.95));
		beam_glint_boost = clamp((shimmer_val + glint_val) * 0.45, 0.0, 1.0);
	}

	// Side-view meniscus highlight along the cut line
	float cut_edge = smoothstep(0.35, 0.0, abs(world_pos.z - cut_z)) * side_cut;

	// Combine water body + foam + cut edge
	float water_dim = mix(1.0, 0.48, threat_dim * smoothstep(1.2, 8.5, d_shore));
	vec3 foam_lit = mix(foam_color, beam_glint_color, beam_mask * beam_is_burning * 0.55);
	foam_lit = mix(foam_lit, sun_path_col, sun_path_val * 0.35);
	vec3 col = mix(base_col * water_dim, foam_lit, foam_mask * 0.88);
	col = mix(col, moon_glint_color * 0.24 * mix(1.0, 0.45, threat_dim), moon_patch * 0.35);
	col = mix(col, sun_path_col * 0.68, clamp(sun_path_val * 0.42, 0.0, 0.65));
	col = mix(col, beam_warm_color * 0.42, beam_mask * beam_strength * 0.12);
	col = mix(col, vec3(0.22, 0.55, 0.58) * mix(1.0, 0.62, threat_dim), cut_edge * 0.55);

	ALBEDO = col;
	float base_alpha = mix(0.87, 0.98, max(foam_mask, max(moon_glint * 0.5, max(sun_glint_val * 0.5, beam_glint_boost))));
	float edge_dist = mix(max(abs(world_pos.x), abs(world_pos.z)), length(xz), victory_orbit);
	float horizon_fade = 1.0 - smoothstep(mix(82.0, 72.0, victory_orbit), mix(108.0, 94.0, victory_orbit), edge_dist);
	float fade_amt = max(victory_orbit, smoothstep(0.05, 0.45, dawn_t + side_cut));
	ALPHA = clamp(base_alpha * mix(1.0, horizon_fade, fade_amt), 0.0, 1.0);
	NORMAL_MAP = n_blend * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.65;
	ROUGHNESS = mix(0.62, 0.85, foam_mask);
	METALLIC = 0.04;
	SPECULAR = 0.02;

	vec3 crest_emit = (crest_color * crest_t * 0.14 + shallow_color * shallow_t * 0.09) * mix(1.0, 0.44, threat_dim);
	vec3 foam_emit = foam_lit * foam_mask * 0.15;
	vec3 moon_emit = moon_glint_color * (moon_glint * 1.10 + moon_patch * 0.28) * mix(1.0, 0.45, threat_dim);
	vec3 sun_emit = sun_path_col * (sun_glint_val * 1.18 + sun_path_val * 0.46);
	vec3 lightning_emit = vec3(0.42, 0.56, 0.78) * lightning_flash * (0.48 + 0.42 * crest_t + 0.25 * ripple_crest) * (1.0 - dawn_t * 0.7);
	vec3 cut_emit = vec3(0.12, 0.38, 0.42) * cut_edge * 0.45 * mix(1.0, 0.62, threat_dim);
	EMISSION = min(crest_emit + foam_emit + moon_emit + sun_emit + beam_emission + lightning_emit + cut_emit, vec3(2.2));
}

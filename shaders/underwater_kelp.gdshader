shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_always;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;
uniform float layer_haze : hint_range(0.0, 1.0) = 0.10;
uniform float blue_shift : hint_range(0.0, 1.0) = 0.0;
uniform float sway_scale : hint_range(0.0, 2.0) = 1.0;
// 0.0 = kelp frond, 1.0 = sea grass tuft, 2.0 = round sponge, 3.0 = small rock
uniform float prop_kind = 0.0;

uniform vec3 base_kelp_color : source_color = vec3(0.015, 0.058, 0.048);
uniform vec3 tip_kelp_color : source_color = vec3(0.052, 0.190, 0.132);
uniform vec3 rim_tint_color : source_color = vec3(0.068, 0.215, 0.295);

uniform int repulsor_count = 0;
uniform vec4 repulsor_pos_rad[8]; // xyz = world pos, w = influence radius

varying vec3 world_pos;
varying vec3 world_norm;
varying vec3 local_pos;
varying vec2 v_uv;
varying float v_h;
varying float v_blade;
varying float v_var;

void vertex() {
	v_uv = UV;
	float h = clamp(UV.y, 0.0, 1.0);
	v_h = h;
	v_blade = clamp(UV2.x, 0.0, 1.0);
	float blade_phase = UV2.y;

	float phase = INSTANCE_CUSTOM.r;
	float spd = INSTANCE_CUSTOM.g;
	float sway_amp = INSTANCE_CUSTOM.b;
	v_var = INSTANCE_CUSTOM.a;

	vec3 pos = VERTEX;
	local_pos = pos;

	if (prop_kind < 1.5 && sway_scale > 0.001) {
		vec3 origin_w = MODEL_MATRIX[3].xyz;
		float bend = smoothstep(0.0, 0.95, h) * pow(h, 1.15) * sway_amp * sway_scale;

		if (prop_kind < 0.5) {
			// Kelp: gentle current sway travelling UP each stem from holdfast (h=0) to tip (h=1)
			float travel_1 = sin(TIME * 1.12 * spd - h * 4.4 + phase) * 0.72;
			float travel_2 = sin(TIME * 1.95 * spd - h * 7.8 + phase * 1.41) * 0.28;
			float surge = sin(TIME * 0.56 - h * 2.9 + origin_w.x * 0.13 + origin_w.z * 0.11) * 0.48;
			float sway_x = travel_1 + travel_2 + surge;
			float sway_z = cos(TIME * 0.88 * spd - h * 3.6 + phase * 0.83) * 0.36;

			pos.x += sway_x * bend;
			pos.z += sway_z * bend;
			pos.y -= abs(sway_x) * bend * 0.045;

			// Leafy blade tip flutter riding seamlessly on the stem wave
			if (v_blade > 0.001) {
				float b_wave = sin(TIME * 2.4 * spd - v_blade * 3.0 + blade_phase + phase);
				float b_lift = cos(TIME * 1.9 * spd - v_blade * 2.4 + blade_phase);
				pos.x += b_wave * 0.085 * v_blade * sway_amp;
				pos.y += b_lift * 0.026 * v_blade * (0.4 + 0.6 * h);
				pos.z += b_wave * 0.10 * v_blade * sway_amp;
			}
		} else {
			// Sea grass tufts: quicker, springy blade sway
			float g_wave = sin(TIME * 1.65 * spd - h * 3.2 + phase) * 0.65;
			float g_surge = sin(TIME * 0.56 - h * 2.0 + origin_w.x * 0.13 + origin_w.z * 0.11) * 0.45;
			float sway_x = g_wave + g_surge;
			float sway_z = cos(TIME * 1.45 * spd - h * 2.8 + phase * 0.9) * 0.38;

			pos.x += sway_x * bend;
			pos.z += sway_z * bend;
			pos.y -= abs(sway_x) * bend * 0.06;
		}
	}

	vec3 w_pos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
	if (prop_kind < 1.5 && repulsor_count > 0) {
		float h_bend = smoothstep(0.0, 0.90, h) * pow(h, 1.12);
		if (h_bend > 0.001) {
			vec2 bend_xz = vec2(0.0);
			float push_y = 0.0;
			for (int i = 0; i < 8; i++) {
				if (i >= repulsor_count) {
					break;
				}
				vec4 rep = repulsor_pos_rad[i];
				vec3 diff = w_pos - rep.xyz;
				float dist = length(diff);
				if (dist < rep.w && dist > 0.001) {
					float falloff = pow(1.0 - dist / rep.w, 1.35);
					vec2 away_xz = length(diff.xz) > 0.01 ? normalize(diff.xz) : vec2(sign(w_pos.x - rep.x + 0.001), 0.0);
					bend_xz += away_xz * falloff;
					push_y += falloff;
				}
			}
			float push_mag = min(length(bend_xz), 1.35);
			if (push_mag > 0.001) {
				vec2 push_dir = normalize(bend_xz);
				float disp_amt = push_mag * h_bend * (prop_kind < 0.5 ? 3.85 : 1.15);
				w_pos.xz += push_dir * disp_amt;
				w_pos.y -= min(push_y, 1.2) * h_bend * (prop_kind < 0.5 ? 0.85 : 0.24);
				pos = (inverse(MODEL_MATRIX) * vec4(w_pos, 1.0)).xyz;
			}
		}
	}

	world_pos = w_pos;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = pos;
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.02) {
		discard;
	}

	float depth = clamp(-world_pos.y / 36.0, 0.0, 1.0);
	float bd_depth = clamp(-world_pos.y / 44.0, 0.0, 1.0);

	// Match underwater_backdrop.gdshader water gradient for cohesive 3-layer distance haze
	vec3 top_teal = vec3(0.05882, 0.29020, 0.33333);
	vec3 mid_blue = vec3(0.03922, 0.18431, 0.28235);
	vec3 far_haze_blue = vec3(0.05098, 0.22353, 0.33333);
	vec3 abyss_black = vec3(0.01176, 0.04314, 0.07843);

	vec3 water_haze = mix(top_teal, mid_blue, smoothstep(0.0, 0.36, bd_depth));
	float mid_band = smoothstep(0.08, 0.32, bd_depth) * (1.0 - smoothstep(0.48, 0.88, bd_depth));
	water_haze = mix(water_haze, far_haze_blue, mid_band * 0.48);
	water_haze = mix(water_haze, abyss_black, smoothstep(0.42, 0.94, bd_depth));
	water_haze = mix(water_haze, vec3(0.09, 0.18, 0.20), dawn_t * (1.0 - bd_depth) * 0.30);

	vec3 col = base_kelp_color;
	float up_n = clamp(world_norm.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float cam_grazing = 1.0 - abs(dot(normalize(world_norm), view_dir));

	if (prop_kind < 0.5) {
		// Kelp frond: stem + leafy blades with translucent edges and per-instance hue variation
		float grad_t = clamp(pow(v_h, 0.72) * 0.72 + v_blade * 0.38, 0.0, 1.0);
		vec3 var_tint = mix(vec3(0.84, 0.96, 1.06), vec3(1.16, 1.04, 0.84), v_var);
		col = mix(base_kelp_color, tip_kelp_color * var_tint, grad_t * (1.0 - depth * 0.32));
		col *= 0.78 + 0.44 * up_n;

		float edge = 1.0 - abs(v_uv.x * 2.0 - 1.0);
		float leaf_glow = (0.32 + 0.68 * v_blade) * (1.0 - edge * 0.55) * (0.40 + 0.60 * v_h);
		col += tip_kelp_color * leaf_glow * 0.44 * (1.0 - depth * 0.40) * (1.0 - layer_haze * 0.75);
	} else if (prop_kind < 1.5) {
		// Sea grass tufts
		vec3 var_tint = mix(vec3(0.86, 0.98, 1.04), vec3(1.14, 1.06, 0.86), v_var);
		col = mix(base_kelp_color, tip_kelp_color * var_tint, pow(v_h, 0.65) * (1.0 - depth * 0.28));
		col *= 0.80 + 0.38 * up_n;
		col += tip_kelp_color * pow(v_h, 1.2) * 0.28 * (1.0 - layer_haze * 0.70);
	} else if (prop_kind < 2.5) {
		// Round sponges: porous organic texture, warm top rim, darkened osculum crater
		float ht = clamp(v_uv.x, 0.0, 1.0);
		float r_xz = clamp(v_uv.y, 0.0, 1.5);
		float pores = sin(local_pos.x * 28.0) * cos(local_pos.y * 26.0) * sin(local_pos.z * 28.0);
		float pore_mod = 0.88 + 0.20 * pores;
		float osculum = smoothstep(0.74, 0.95, ht) * (1.0 - smoothstep(0.18, 0.46, r_xz));

		vec3 var_tint = mix(vec3(0.90, 0.92, 1.08), vec3(1.12, 1.00, 0.88), v_var);
		col = mix(base_kelp_color, tip_kelp_color * var_tint, pow(ht, 0.8) * (0.65 + 0.35 * up_n));
		col *= pore_mod;
		col *= 1.0 - osculum * 0.62;
		col += rim_tint_color * (pow(up_n, 1.6) * 0.35 + pow(cam_grazing, 2.0) * 0.28 * up_n) * (1.0 - layer_haze * 0.75);
	} else {
		// Small seabed rocks: craggy facets, subtle teal top rim
		float tex_var = 0.85 + 0.26 * sin(world_pos.x * 1.35 + world_pos.z * 1.15);
		col = mix(base_kelp_color, tip_kelp_color, pow(up_n, 1.25) * (0.70 + 0.30 * v_var)) * tex_var;
		col += rim_tint_color * (pow(up_n, 1.8) * 0.42 + pow(cam_grazing, 2.2) * 0.25 * up_n) * (1.0 - layer_haze * 0.75);
	}

	// Progressive blue shift & distance haze across the 3 depth layers
	vec3 shifted = mix(col, mix(col, water_haze * 0.72 + vec3(0.008, 0.042, 0.082), 0.68), blue_shift);
	shifted = mix(shifted, rim_tint_color * 0.28 + vec3(0.03, 0.06, 0.07), dawn_t * 0.22 * (1.0 - bd_depth));

	// Fade smoothly into abyssal darkness on deep right-hand trench slope
	float abyss_drop = smoothstep(24.5, 34.0, -world_pos.y);
	shifted = mix(shifted, abyss_black * 0.50, abyss_drop);

	vec3 final_col = mix(shifted, water_haze, layer_haze);
	final_col *= mix(1.0, 0.42, threat_dim);
	ALBEDO = final_col;
	ALPHA = side_t;
}

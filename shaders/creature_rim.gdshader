shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

global uniform vec3 pf_beam_origin;
global uniform vec3 pf_beam_dir;
global uniform float pf_beam_reach;
global uniform float pf_beam_half_angle;
global uniform float pf_beam_strength;
global uniform float pf_beam_is_burning;
global uniform vec3 pf_moon_dir;
global uniform float pf_moon_strength;

uniform vec4 albedo_color : source_color = vec4(0.05, 0.06, 0.08, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.4;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.15;

uniform vec3 base_emission : source_color = vec3(0.0, 0.0, 0.0);
uniform float base_emission_energy : hint_range(0.0, 8.0) = 0.0;

uniform vec3 rim_color : source_color = vec3(0.45, 0.74, 0.96);
uniform float rim_power : hint_range(0.5, 6.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.60;

uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float burn_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float char_amount : hint_range(0.0, 1.0) = 0.0;
uniform float body_vis : hint_range(0.0, 1.0) = 1.0;
uniform float hit_flash : hint_range(0.0, 2.5) = 0.0;

// Optional vertex swim undulation along local +Z (tail) from swim_pin_z
uniform float swim_amp : hint_range(0.0, 1.5) = 0.0;
uniform float swim_freq : hint_range(0.0, 25.0) = 5.5;
uniform float swim_wave_len : hint_range(0.0, 6.0) = 1.6;
uniform float swim_phase = 0.0;
uniform float swim_pin_z = 0.0;
uniform float swim_len = 4.5;
uniform float swim_vert_amp : hint_range(0.0, 0.8) = 0.0;

varying vec3 local_pos;
varying vec3 local_norm;
varying vec3 world_pos;
varying vec3 world_norm;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);

	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);

	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float bayer4x4(vec2 frag_xy) {
	int x = int(mod(frag_xy.x, 4.0));
	int y = int(mod(frag_xy.y, 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.03125;
	if (idx == 1) return 0.53125;
	if (idx == 2) return 0.15625;
	if (idx == 3) return 0.65625;
	if (idx == 4) return 0.78125;
	if (idx == 5) return 0.28125;
	if (idx == 6) return 0.90625;
	if (idx == 7) return 0.40625;
	if (idx == 8) return 0.21875;
	if (idx == 9) return 0.71875;
	if (idx == 10) return 0.09375;
	if (idx == 11) return 0.59375;
	if (idx == 12) return 0.96875;
	if (idx == 13) return 0.46875;
	if (idx == 14) return 0.84375;
	return 0.34375;
}

void vertex() {
	if (swim_amp > 0.0001) {
		float st = clamp((VERTEX.z - swim_pin_z) / max(0.01, swim_len), 0.0, 1.0);
		float w_env = pow(st, 1.12);
		float arg = TIME * swim_freq + swim_phase - VERTEX.z * swim_wave_len;
		VERTEX.x += sin(arg) * swim_amp * w_env;
		if (swim_vert_amp > 0.0001) {
			float v_arg = TIME * (swim_freq * 0.62) + swim_phase - VERTEX.z * (swim_wave_len * 0.78);
			VERTEX.y += cos(v_arg) * swim_vert_amp * st;
		}
		float dxdz = -swim_wave_len * cos(arg) * swim_amp * w_env;
		NORMAL = normalize(vec3(NORMAL.x - NORMAL.z * dxdz * 0.55, NORMAL.y, NORMAL.z + NORMAL.x * dxdz * 0.55));
	}
	local_pos = VERTEX;
	local_norm = normalize(NORMAL);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (body_vis < 0.999) {
		if (body_vis <= 0.001 || body_vis <= bayer4x4(FRAGCOORD.xy)) {
			discard;
		}
	}

	float is_eye = step(0.8, base_emission_energy);

	// Procedural chitin/fur mottling, thoracic bands, and darker underside for body parts
	float mottle = value_noise(local_pos * 4.5 + vec3(2.1, 0.7, -1.3));
	float seg_bands = 0.5 + 0.5 * sin(local_pos.z * 26.0 + mottle * 1.8);
	float ventral = smoothstep(0.25, -0.50, local_norm.y);

	vec3 n_view = normalize(NORMAL);
	vec3 n_world = normalize(world_norm);
	if (is_eye < 0.5) {
		float eps = 0.015;
		float b0 = value_noise(local_pos * 12.0) * 0.6 + seg_bands * 0.4;
		float bx = value_noise((local_pos + vec3(eps, 0.0, 0.0)) * 12.0) * 0.6 + seg_bands * 0.4;
		float bz = value_noise((local_pos + vec3(0.0, 0.0, eps)) * 12.0) * 0.6 + (0.5 + 0.5 * sin((local_pos.z + eps) * 26.0 + mottle * 1.8)) * 0.4;
		vec3 g_loc = vec3(bx - b0, 0.0, bz - b0) / eps;
		vec3 g_view = (VIEW_MATRIX * (MODEL_MATRIX * vec4(g_loc, 0.0))).xyz;
		n_view = normalize(n_view - (g_view - n_view * dot(g_view, n_view)) * 0.04);
		NORMAL = n_view;
		vec3 g_w = (MODEL_MATRIX * vec4(g_loc, 0.0)).xyz;
		n_world = normalize(n_world - (g_w - n_world * dot(g_w, n_world)) * 0.04);
	}

	float ndotv = clamp(dot(n_view, normalize(VIEW)), 0.0, 1.0);
	float soft_wrap = pow(1.0 - ndotv, max(0.85, rim_power * 0.65)) * 0.34;
	float crisp_rim = pow(1.0 - ndotv, rim_power) * 0.80;
	float fresnel = soft_wrap + crisp_rim;

	// Subtle procedural ember crackle pattern when smouldering
	float ember_pattern = 0.5 + 0.5 * sin(local_pos.x * 11.0 + local_pos.y * 9.0 + TIME * 6.0) * cos(local_pos.z * 11.0 - TIME * 4.5);
	float heat = clamp(burn_amount * (0.55 + 0.45 * burn_pulse), 0.0, 1.0);

	vec3 base_col = albedo_color.rgb;
	if (is_eye < 0.5) {
		base_col *= mix(0.84, 1.12, smoothstep(0.28, 0.72, mottle));
		base_col *= mix(0.93, 1.06, seg_bands);
		base_col *= mix(1.0, 0.58, ventral);
	}

	vec3 char_col = base_col * mix(1.0, 0.20, char_amount);
	vec3 hot_col = mix(vec3(1.0, 0.34, 0.05), vec3(1.0, 0.68, 0.16), ember_pattern * burn_pulse);
	vec3 final_albedo = mix(char_col, hot_col, heat * 0.75);
	final_albedo = mix(vec3(0.015, 0.025, 0.045), final_albedo, body_vis);

	// Moonlight & lighthouse beam sheen on satin chitin / glossy eyes
	vec3 cam_view_world = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 catchlight = vec3(0.0);
	float gloss = is_eye > 0.5 ? 0.90 : 0.45;
	if (pf_beam_strength > 0.005) {
		vec3 to_p = world_pos - pf_beam_origin;
		vec3 bdir = normalize(pf_beam_dir);
		float along = dot(to_p, bdir);
		if (along > 0.2 && along < pf_beam_reach * 1.15) {
			float perp = length(to_p - bdir * along);
			float cone_r = max(0.45, along * tan(pf_beam_half_angle));
			float b_mask = (1.0 - smoothstep(cone_r * 0.25, cone_r * 1.25, perp)) * (1.0 - smoothstep(pf_beam_reach * 0.75, pf_beam_reach * 1.12, along)) * pf_beam_strength;
			if (b_mask > 0.002) {
				vec3 l_beam = normalize(pf_beam_origin - world_pos);
				vec3 h_beam = normalize(cam_view_world + l_beam);
				float spec_b = pow(max(dot(n_world, h_beam), 0.0), mix(14.0, 44.0, gloss));
				float diff_b = max(dot(n_world, l_beam) * 0.65 + 0.35, 0.0);
				catchlight += vec3(1.0, 0.84, 0.46) * (final_albedo * 1.3 * diff_b + spec_b * 0.85 * gloss) * b_mask;
			}
		}
	}
	if (pf_moon_strength > 0.01) {
		vec3 h_moon = normalize(cam_view_world + normalize(pf_moon_dir));
		float spec_m = pow(max(dot(n_world, h_moon), 0.0), mix(12.0, 42.0, gloss));
		catchlight += vec3(0.68, 0.84, 1.0) * spec_m * 0.55 * gloss * pf_moon_strength;
	}

	// Cold rim fades smoothly into hot orange ember rim when burning
	vec3 cold_rim = rim_color * fresnel * rim_strength * (1.0 - heat * 0.85);
	vec3 ember_rim = vec3(1.0, 0.48, 0.10) * fresnel * (0.85 + 1.45 * burn_pulse) * max(heat, char_amount * 0.5);
	vec3 burn_emit = hot_col * (1.25 + 1.9 * burn_pulse) * heat * (0.55 + 0.45 * ember_pattern);

	// Soft halo around glowing eyes
	vec3 eye_glow = base_emission * base_emission_energy * (1.22 + 0.65 * pow(1.0 - ndotv, 1.6) * is_eye) * (1.0 - heat * 0.45);

	float flash_t = clamp(hit_flash, 0.0, 1.8);
	vec3 flash_col = mix(vec3(1.0, 0.84, 0.48), vec3(1.0, 0.96, 0.84), clamp(flash_t * 0.50, 0.0, 1.0));
	final_albedo = mix(final_albedo, vec3(1.0, 0.94, 0.78), clamp(flash_t * 0.14, 0.0, 0.24));
	vec3 hit_flash_emit = flash_col * flash_t * (0.14 + 1.15 * pow(1.0 - ndotv, 2.1));

	float eff_rough = is_eye > 0.5 ? 0.14 : mix(clamp(roughness_val * 0.58, 0.28, 0.52), 0.90, char_amount * 0.7);
	ALBEDO = final_albedo;
	ROUGHNESS = eff_rough;
	METALLIC = metallic_val * (1.0 - char_amount * 0.8);
	SPECULAR = is_eye > 0.5 ? 0.90 : 0.62;
	EMISSION = (eye_glow + cold_rim + ember_rim + burn_emit + catchlight * (1.0 - heat) + hit_flash_emit) * body_vis;
}

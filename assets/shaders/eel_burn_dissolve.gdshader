shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

global uniform vec3 pf_beam_origin;
global uniform vec3 pf_beam_dir;
global uniform float pf_beam_reach;
global uniform float pf_beam_half_angle;
global uniform float pf_beam_strength;
global uniform float pf_beam_is_burning;
global uniform vec3 pf_moon_dir;
global uniform float pf_moon_strength;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap;
uniform sampler2D roughness_tex : filter_linear_mipmap;
uniform float emission_strength : hint_range(0.0, 12.0) = 3.2;

uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width : hint_range(0.01, 0.25) = 0.11;
uniform vec4 burn_edge_color : source_color = vec4(1.0, 0.34, 0.02, 1.0);
uniform vec4 burn_core_color : source_color = vec4(1.0, 0.86, 0.28, 1.0);
uniform float burn_edge_intensity : hint_range(0.0, 12.0) = 5.5;
uniform float noise_scale : hint_range(0.5, 20.0) = 3.8;

uniform vec3 rim_color : source_color = vec3(0.28, 0.84, 0.96);
uniform float rim_power : hint_range(0.5, 6.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 3.0) = 0.78;
uniform float horizon_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec3 horizon_haze_color : source_color = vec3(0.055, 0.165, 0.225);

// Organic surface detail, wet sheen, and bioluminescence halo tuning
uniform float detail_scale : hint_range(0.2, 30.0) = 2.6;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.55;
uniform float scale_ridge_strength : hint_range(0.0, 1.0) = 0.45;
uniform float ridge_freq : hint_range(1.0, 40.0) = 10.0;
uniform float underside_darken : hint_range(0.0, 0.9) = 0.48;
uniform float skin_wetness : hint_range(0.0, 1.0) = 0.92;
uniform float clearcoat_strength : hint_range(0.0, 1.0) = 0.88;
uniform float bio_halo_strength : hint_range(0.0, 2.5) = 0.72;
uniform float is_horizontal_body : hint_range(0.0, 1.0) = 1.0;
uniform float hit_flash : hint_range(0.0, 2.5) = 0.0;
uniform vec3 hit_flash_color : source_color = vec3(1.0, 0.90, 0.64);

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

float fbm(vec3 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p = p * 2.07 + vec3(13.1, 7.7, 19.3);
		amp *= 0.5;
	}
	return v;
}

float surface_height(vec3 lp, float mottle_val) {
	float fine = value_noise(lp * (detail_scale * 4.2));
	float d_wave = sin(lp.z * detail_scale * ridge_freq * 0.72 + mottle_val * 2.8);
	float s1 = abs(sin((lp.x + lp.y) * detail_scale * ridge_freq * 0.52 + mottle_val * 1.4));
	float s2 = abs(cos((lp.z - lp.y) * detail_scale * ridge_freq * 0.52 - mottle_val * 1.1));
	float scales = smoothstep(0.15, 0.85, s1 * s2);
	return fine * 0.45 + (0.5 + 0.5 * d_wave) * 0.30 + scales * 0.25;
}

float horizon_bayer4x4(vec2 frag_xy) {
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
	local_pos = VERTEX;
	local_norm = normalize(NORMAL);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (horizon_alpha <= 0.002) {
		discard;
	}

	vec3 raw_albedo = texture(albedo_tex, UV).rgb;
	vec3 emi_core = texture(emission_tex, UV).rgb;
	float base_roughness = texture(roughness_tex, UV).g;

	// Soft UV halo bleed around emissive spots/eyes
	float halo_r = 0.015;
	vec3 emi_blur = (
		texture(emission_tex, UV + vec2(halo_r, 0.0)).rgb +
		texture(emission_tex, UV - vec2(halo_r, 0.0)).rgb +
		texture(emission_tex, UV + vec2(0.0, halo_r)).rgb +
		texture(emission_tex, UV - vec2(0.0, halo_r)).rgb
	) * 0.25;
	vec3 combined_emi = max(emi_core, emi_blur * 0.78);
	float bio_core_mask = clamp(max(emi_core.r, max(emi_core.g, emi_core.b)) * 1.4, 0.0, 1.0);
	float bio_halo_mask = clamp(max(combined_emi.r, max(combined_emi.g, combined_emi.b)) * 1.4, 0.0, 1.0);

	// 3D procedural mottled patches, faint scales/ridges, and micro-bump normal perturbation
	vec3 lp = local_pos;
	vec3 ln = normalize(local_norm);
	float mottle = fbm(lp * detail_scale + vec3(1.7, 3.1, -2.3));
	float fine_n = value_noise(lp * (detail_scale * 4.4));
	float patch_mask = smoothstep(0.32, 0.72, mottle);
	float fleck_mask = smoothstep(0.64, 0.88, fine_n);

	float eps = 0.035 / max(detail_scale, 0.25);
	float h0 = surface_height(lp, mottle);
	float hx = surface_height(lp + vec3(eps, 0.0, 0.0), mottle);
	float hy = surface_height(lp + vec3(0.0, eps, 0.0), mottle);
	float hz = surface_height(lp + vec3(0.0, 0.0, eps), mottle);
	float norm_scale = max(detail_scale * max(ridge_freq * 0.25, 1.0), 1.0);
	vec3 grad_local = vec3(hx - h0, hy - h0, hz - h0) / (eps * norm_scale);

	// Apply subtle bump perturbation to view-space NORMAL for organic wet specular catchlights
	vec3 n_view = normalize(NORMAL);
	vec3 grad_view = (VIEW_MATRIX * (MODEL_MATRIX * vec4(grad_local, 0.0))).xyz;
	vec3 tang_grad = grad_view - n_view * dot(grad_view, n_view);
	float bump_weight = (0.06 + 0.12 * scale_ridge_strength) * (1.0 - bio_core_mask * 0.78) * (1.0 - burn_amount * 0.75);
	vec3 bumped_view_n = normalize(n_view - tang_grad * bump_weight);
	NORMAL = bumped_view_n;

	// World-space bumped normal for moonlight & lighthouse beam speculars
	vec3 grad_world = (MODEL_MATRIX * vec4(grad_local, 0.0)).xyz;
	vec3 wn_base = normalize(world_norm);
	vec3 tang_world = grad_world - wn_base * dot(grad_world, wn_base);
	vec3 bumped_world_n = normalize(wn_base - tang_world * bump_weight);

	// Surface color variation (non-emissive skin only): subtle organic mottling & faint scales/ridges
	float skin_mask = 1.0 - smoothstep(0.15, 0.65, bio_core_mask);
	float ridge_shading = mix(0.92, 1.07, h0);
	vec3 mottle_tint = mix(vec3(0.68, 0.72, 0.78), vec3(1.28, 1.38, 1.34), patch_mask);
	mottle_tint += vec3(0.12, 0.18, 0.22) * fleck_mask * (0.28 + 0.72 * patch_mask);
	vec3 detailed_albedo = raw_albedo * mix(vec3(1.0), mottle_tint, pattern_strength * 0.78 * skin_mask);
	detailed_albedo += (raw_albedo + vec3(0.018, 0.028, 0.036)) * (0.28 * fleck_mask * pattern_strength * skin_mask);
	detailed_albedo *= mix(1.0, ridge_shading, scale_ridge_strength * skin_mask);

	// Darker undersides (dorsal-ventral countershading)
	float orient_y = mix(wn_base.y * 0.6 + ln.y * 0.4, ln.y * 0.75 + wn_base.y * 0.25, is_horizontal_body);
	float ventral_t = smoothstep(0.28, -0.52, orient_y);
	detailed_albedo *= mix(1.0, 1.0 - underside_darken, ventral_t * skin_mask);

	// Soft two-layer Fresnel rim light for crisp silhouette readability against dark water
	vec3 view_vec = normalize(VIEW);
	float ndotv = clamp(abs(dot(bumped_view_n, view_vec)), 0.0, 1.0);
	float soft_wrap = pow(1.0 - ndotv, max(0.85, rim_power * 0.62)) * 0.36;
	float crisp_edge = pow(1.0 - ndotv, rim_power) * 0.84;
	float top_bias = 0.68 + 0.32 * clamp(bumped_world_n.y * 0.5 + 0.5, 0.0, 1.0);
	float fresnel = (soft_wrap + crisp_edge) * top_bias;

	// Wet clearcoat catchlight from Moonlight and Lighthouse Beam
	vec3 cam_view_world = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 wet_catchlight = vec3(0.0);
	float beam_mask = 0.0;
	if (pf_beam_strength > 0.005) {
		vec3 to_p = world_pos - pf_beam_origin;
		vec3 bdir = normalize(pf_beam_dir);
		float along = dot(to_p, bdir);
		if (along > 0.2 && along < pf_beam_reach * 1.15) {
			float perp = length(to_p - bdir * along);
			float cone_r = max(0.45, along * tan(pf_beam_half_angle));
			float rad_t = 1.0 - smoothstep(cone_r * 0.25, cone_r * 1.28, perp);
			float dist_t = smoothstep(0.4, 2.5, along) * (1.0 - smoothstep(pf_beam_reach * 0.74, pf_beam_reach * 1.14, along));
			beam_mask = rad_t * dist_t * clamp(pf_beam_strength, 0.0, 1.45);
			if (beam_mask > 0.002) {
				vec3 l_beam = normalize(pf_beam_origin - world_pos);
				vec3 half_beam = normalize(cam_view_world + l_beam);
				float ndotl_b = max(dot(bumped_world_n, l_beam) * 0.70 + 0.30, 0.0);
				float ndoth_b = max(dot(bumped_world_n, half_beam), 0.0);
				float spec_tight = pow(ndoth_b, mix(18.0, 56.0, skin_wetness));
				float spec_broad = pow(ndoth_b, 12.0) * 0.35;
				float burn_boost = mix(0.65, 1.25, pf_beam_is_burning);
				vec3 beam_col = vec3(1.0, 0.80, 0.42);
				vec3 beam_spec_col = vec3(1.0, 0.94, 0.74);
				wet_catchlight += beam_col * (detailed_albedo * 0.95 + vec3(0.024, 0.020, 0.012)) * ndotl_b * beam_mask * burn_boost;
				wet_catchlight += beam_spec_col * (spec_tight * 1.05 + spec_broad * 0.85) * skin_wetness * beam_mask * burn_boost;
			}
		}
	}

	if (pf_moon_strength > 0.01) {
		vec3 l_moon = normalize(pf_moon_dir);
		vec3 half_moon = normalize(cam_view_world + l_moon);
		float ndoth_m = max(dot(bumped_world_n, half_moon), 0.0);
		float moon_spec_tight = pow(ndoth_m, mix(16.0, 52.0, skin_wetness));
		float moon_spec_broad = pow(ndoth_m, 10.0) * 0.22;
		vec3 moon_col = vec3(0.64, 0.82, 1.0);
		wet_catchlight += moon_col * (moon_spec_tight * 0.72 + moon_spec_broad) * skin_wetness * pf_moon_strength * (0.45 + 0.55 * patch_mask);
	}

	// Dynamic warm rim accent when caught in lighthouse beam
	vec3 eff_rim_col = mix(rim_color, vec3(1.0, 0.84, 0.52), clamp(beam_mask * 0.65, 0.0, 0.75));
	vec3 rim_glow = eff_rim_col * fresnel * (rim_strength + beam_mask * 0.42);

	// Bioluminescent spots & eyes: slightly stronger glow + soft Fresnel halo + gentle pulse
	float bio_pulse = 0.93 + 0.07 * sin(TIME * 2.6 + lp.z * 1.6 + lp.x * 1.1);
	float halo_fresnel = pow(1.0 - ndotv, 1.55);
	vec3 bio_core = emi_core * emission_strength * 1.28 * bio_pulse;
	vec3 bio_halo = combined_emi * emission_strength * (0.28 + 0.68 * halo_fresnel) * bio_halo_strength * bio_pulse;
	vec3 base_emission = bio_core + bio_halo * (0.55 + 0.45 * bio_halo_mask);

	// Wet skin roughness modulation
	float wet_rough = clamp(base_roughness * mix(1.0, 0.44, skin_wetness) + (1.0 - patch_mask) * 0.06 + (1.0 - h0) * 0.05, 0.10, 0.88);
	float spec_val = mix(0.45, 0.92, skin_wetness);
	float haze_t = 1.0 - horizon_alpha;

	float flash_t = clamp(hit_flash, 0.0, 1.8);
	vec3 flash_col = mix(hit_flash_color, vec3(1.0, 0.96, 0.84), clamp(flash_t * 0.50, 0.0, 1.0));
	float flash_edge = pow(1.0 - ndotv, 2.1);
	float flash_profile = 0.12 + 1.15 * flash_edge + 0.16 * clamp((ridge_shading - 0.92) * 6.0, 0.0, 1.0);
	vec3 hit_flash_emit = flash_col * flash_t * flash_profile;

	if (burn_amount <= 0.001) {
		vec3 base_alb = mix(detailed_albedo, vec3(1.0, 0.94, 0.78), clamp(flash_t * 0.14, 0.0, 0.24));
		ALBEDO = mix(base_alb, horizon_haze_color, haze_t * 0.85);
		ROUGHNESS = mix(wet_rough, 0.10, bio_core_mask * 0.6);
		METALLIC = 0.0;
		SPECULAR = spec_val;
		CLEARCOAT = skin_wetness * clearcoat_strength * (1.0 - haze_t);
		CLEARCOAT_ROUGHNESS = 0.10;
		EMISSION = (base_emission + rim_glow + wet_catchlight + hit_flash_emit) * (horizon_alpha * horizon_alpha);
		ALPHA = horizon_alpha;
		ALPHA_SCISSOR_THRESHOLD = 0.0;
	} else {
		if (horizon_alpha < 0.999 && horizon_alpha <= horizon_bayer4x4(FRAGCOORD.xy)) {
			discard;
		}
		float raw_n = fbm(local_pos * noise_scale + vec3(0.0, 0.0, 1.7));
		float n = clamp((raw_n - 0.18) / 0.64, 0.0, 1.0);
		float threshold = burn_amount * 1.02;
		float alpha_val = clamp(n, 0.002, 1.0);

		float active = step(0.001, burn_amount);
		float edge_dist = alpha_val - threshold;
		float edge_band = (1.0 - smoothstep(0.0, edge_width, edge_dist)) * active;
		float hot_core = (1.0 - smoothstep(0.0, edge_width * 0.36, edge_dist)) * active;

		vec3 edge_glow = mix(burn_edge_color.rgb, burn_core_color.rgb, hot_core) * burn_edge_intensity * edge_band;
		vec3 burn_albedo = mix(detailed_albedo, burn_edge_color.rgb * 0.35, edge_band);
		burn_albedo = mix(burn_albedo, vec3(1.0, 0.94, 0.78), clamp(flash_t * 0.12, 0.0, 0.20));

		ALBEDO = mix(burn_albedo, horizon_haze_color, haze_t * 0.85);
		ROUGHNESS = mix(wet_rough, 0.55, edge_band);
		METALLIC = 0.0;
		SPECULAR = mix(spec_val, 0.25, edge_band);
		CLEARCOAT = skin_wetness * clearcoat_strength * (1.0 - edge_band) * (1.0 - burn_amount);
		CLEARCOAT_ROUGHNESS = 0.12;
		EMISSION = (base_emission * (1.0 - 0.65 * edge_band) + (rim_glow + wet_catchlight * (1.0 - edge_band)) * (1.0 - burn_amount) + edge_glow + hit_flash_emit * (1.0 - burn_amount * 0.85)) * (horizon_alpha * horizon_alpha);

		ALPHA = alpha_val;
		ALPHA_SCISSOR_THRESHOLD = threshold;
	}
}

shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D wing_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(0.86, 0.84, 0.78, 1.0);
uniform vec3 rim_color : source_color = vec3(0.58, 0.82, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.58;

uniform float beam_lit : hint_range(0.0, 1.0) = 0.0;
uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float burn_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float char_amount : hint_range(0.0, 1.0) = 0.0;
uniform float emerge_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float hit_flash : hint_range(0.0, 2.5) = 0.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	if (emerge_alpha <= 0.005) {
		discard;
	}
	vec4 tex = texture(wing_tex, UV);
	if (tex.a < 0.03) {
		discard;
	}

	// tex.r = dusty mottled scale brightness, tex.g = vein/border density mask
	float scale_val = tex.r;
	float vein_mask = tex.g;

	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, max(0.85, rim_power * 0.68)) * 0.30 + pow(1.0 - ndotv, rim_power) * 0.78;

	float ember_pattern = 0.5 + 0.5 * sin(local_pos.x * 9.0 + local_pos.z * 8.0 + TIME * 6.5) * cos(local_pos.x * 7.0 - TIME * 4.5);
	float heat = clamp(burn_amount * (0.55 + 0.45 * burn_pulse), 0.0, 1.0);

	vec3 base_wing = albedo_color.rgb * mix(0.26, 1.15, scale_val);
	vec3 char_col = base_wing * mix(1.0, 0.18, char_amount);
	vec3 hot_col = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.72, 0.20), ember_pattern * burn_pulse);
	vec3 final_albedo = mix(char_col, hot_col, heat * 0.74);

	// Moonlit pale rim + crisp pale dusty moth visibility against dark sky
	vec3 cold_rim = rim_color * fresnel * rim_strength * (1.0 - heat * 0.80);
	vec3 moon_dust = base_wing * 0.38 * (1.0 - char_amount * 0.72);

	// Warm translucent backlit glow when lighthouse beam hits the moth
	float backlit = (1.20 - 0.72 * vein_mask) * (0.50 + 0.50 * scale_val);
	vec3 beam_glow = vec3(1.0, 0.78, 0.40) * backlit * beam_lit * 1.25;

	// Burning ember glow
	vec3 ember_rim = vec3(1.0, 0.50, 0.12) * fresnel * (0.85 + 1.5 * burn_pulse) * max(heat, char_amount * 0.5);
	vec3 burn_emit = hot_col * (1.25 + 1.85 * burn_pulse) * heat * (0.50 + 0.50 * ember_pattern);

	// Beam hit flash
	float flash_t = clamp(hit_flash, 0.0, 2.0);
	vec3 flash_col = mix(vec3(1.0, 0.84, 0.48), vec3(1.0, 0.96, 0.84), clamp(flash_t * 0.55, 0.0, 1.0));
	final_albedo = mix(final_albedo, vec3(1.0, 0.94, 0.78), clamp(flash_t * 0.22, 0.0, 0.35));
	vec3 hit_flash_emit = flash_col * flash_t * (0.35 + 1.20 * fresnel) * (0.65 + 0.35 * scale_val);

	// Wings turn translucent in thinner membrane areas when beam hits them
	float lit_alpha = mix(0.36, 0.82, vein_mask);
	float final_alpha = tex.a * mix(0.96, lit_alpha, beam_lit) * emerge_alpha;

	ALBEDO = final_albedo;
	ALPHA = clamp(final_alpha, 0.0, 1.0);
	ROUGHNESS = mix(0.84, 0.94, char_amount);
	METALLIC = 0.0;
	EMISSION = (moon_dust + cold_rim + beam_glow + ember_rim + burn_emit + hit_flash_emit) * emerge_alpha;
}

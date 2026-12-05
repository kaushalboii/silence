shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.45, 0.29, 0.16, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.78;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform vec3 glint_color : source_color = vec3(1.0, 0.86, 0.55);
uniform float glint_phase = 0.0;
uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float burn_pulse : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);

	// Soft periodic wet sheen / glint sweeping across the flotsam
	float wave = sin(TIME * 2.6 + glint_phase + world_pos.x * 1.6 + world_pos.z * 1.2);
	float glint_sweep = smoothstep(0.25, 0.98, wave);
	float top_catch = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	float glint = (0.28 + 0.72 * glint_sweep) * (0.35 + 0.65 * fresnel) * (0.55 + 0.45 * top_catch);

	vec3 burn_col = vec3(1.0, 0.45, 0.10);
	vec3 final_albedo = mix(albedo_color.rgb, burn_col, burn_amount * (0.45 + 0.35 * burn_pulse));
	vec3 burn_emit = burn_col * burn_amount * (1.4 + 1.8 * burn_pulse);
	vec3 glint_emit = glint_color * glint * 0.68 * (1.0 - burn_amount * 0.5);

	ALBEDO = final_albedo;
	ROUGHNESS = mix(roughness_val, 0.38, glint_sweep * 0.35);
	METALLIC = metallic_val;
	EMISSION = glint_emit + burn_emit;
}

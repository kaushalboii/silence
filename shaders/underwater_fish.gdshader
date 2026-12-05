shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_always;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dorsal_color : source_color = vec3(0.18, 0.34, 0.46);
uniform vec3 silver_color : source_color = vec3(0.68, 0.84, 0.92);
uniform vec3 belly_color : source_color = vec3(0.86, 0.95, 1.0);
uniform vec3 haze_color_top : source_color = vec3(0.048, 0.215, 0.315);
uniform vec3 haze_color_bot : source_color = vec3(0.01176, 0.04314, 0.07843);

varying vec3 world_pos;
varying vec3 world_norm;
varying float v_local_y;
varying float v_glint;

void vertex() {
	float phase = INSTANCE_CUSTOM.r;
	float panic = INSTANCE_CUSTOM.g;
	v_glint = INSTANCE_CUSTOM.b;
	v_local_y = VERTEX.y;

	// Fish mesh is oriented with nose at +X (~+0.55) and forked tail at -X (~-0.68)
	float tail_t = clamp((-VERTEX.x + 0.15) / 0.83, 0.0, 1.0);
	float wag_freq = 7.4 + panic * 9.5;
	float wag_amp = (0.04 + 0.12 * pow(tail_t, 1.35)) * (1.0 + panic * 0.55);

	vec3 pos = VERTEX;
	pos.z += sin(TIME * wag_freq + phase - VERTEX.x * 3.4) * wag_amp;

	world_pos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = pos;
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.02) {
		discard;
	}

	float depth = clamp(-world_pos.y / 34.0, 0.0, 1.0);
	float z_dist = max(0.0, -world_pos.z);
	float haze = clamp(0.10 + (z_dist - 2.5) / 22.0 * 0.42, 0.10, 0.58);

	// Compute metallic silver fish gradient from local vertical coordinate
	float y_t = clamp((v_local_y + 0.14) / 0.28, 0.0, 1.0);
	vec3 body_col = mix(belly_color, silver_color, smoothstep(0.15, 0.52, y_t));
	body_col = mix(body_col, dorsal_color, smoothstep(0.55, 0.92, y_t));

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - abs(dot(world_norm, view_dir)), 1.4);
	float top_light = clamp(world_norm.y * 0.5 + 0.5, 0.0, 1.0);

	// Crisp silver scale shimmer + bright flash when scattering near beam
	vec3 silver = body_col * (0.72 + 0.48 * top_light) + vec3(0.24, 0.38, 0.46) * fres * 0.55;
	silver += vec3(0.45, 0.60, 0.68) * v_glint * (0.45 + 0.55 * fres);

	vec3 water_haze = mix(haze_color_top, haze_color_bot, smoothstep(0.14, 0.88, depth));
	ALBEDO = mix(silver, water_haze, haze);
	ALPHA = side_t;
}

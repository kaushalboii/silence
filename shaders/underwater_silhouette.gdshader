shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_always;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;
uniform float local_alpha : hint_range(0.0, 1.0) = 1.0;

uniform vec3 base_color : source_color = vec3(0.024, 0.048, 0.070);
uniform vec3 rim_color : source_color = vec3(0.068, 0.195, 0.265);
uniform vec3 top_teal : source_color = vec3(0.05882, 0.29020, 0.33333);
uniform vec3 mid_blue : source_color = vec3(0.03922, 0.18431, 0.28235);
uniform vec3 far_haze_blue : source_color = vec3(0.05098, 0.22353, 0.33333);
uniform vec3 abyss_black : source_color = vec3(0.01176, 0.04314, 0.07843);

uniform float base_haze_min : hint_range(0.0, 1.0) = 0.08;
uniform float base_haze_max : hint_range(0.0, 1.0) = 0.80;
uniform float haze_z_start = 4.0;
uniform float haze_z_end = 40.0;
uniform float top_rim_strength : hint_range(0.0, 1.0) = 0.45;

uniform float swim_amp = 0.0;
uniform float swim_freq = 1.15;

varying vec3 world_pos;
varying vec3 world_norm;

void vertex() {
	vec3 pos = VERTEX;
	if (swim_amp > 0.0001) {
		float body_t = clamp(UV.x, 0.0, 1.0);
		float wave = sin(TIME * swim_freq - body_t * 6.4);
		pos.y += wave * swim_amp * (0.12 + 0.88 * pow(body_t, 1.25));
		pos.z += cos(TIME * swim_freq * 0.78 - body_t * 5.0) * swim_amp * 0.32 * body_t;
	}
	world_pos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = pos;
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.05) {
		discard;
	}

	float depth = clamp(-world_pos.y / 38.0, 0.0, 1.0);
	vec3 water_col = mix(top_teal, mid_blue, smoothstep(0.0, 0.36, depth));
	float mid_band = smoothstep(0.08, 0.32, depth) * (1.0 - smoothstep(0.48, 0.88, depth));
	water_col = mix(water_col, far_haze_blue, mid_band * 0.42);
	water_col = mix(water_col, abyss_black, smoothstep(0.38, 0.94, depth));

	float z_dist = max(0.0, -world_pos.z);
	float z_t = clamp((z_dist - haze_z_start) / max(0.001, haze_z_end - haze_z_start), 0.0, 1.0);
	float haze = mix(base_haze_min, base_haze_max, smoothstep(0.0, 1.0, z_t));

	float up_n = clamp(world_norm.y * 0.5 + 0.5, 0.0, 1.0);
	float cam_grazing = 1.0 - abs(dot(normalize(CAMERA_POSITION_WORLD - world_pos), world_norm));
	float rim = pow(up_n, 1.45) * 0.75 + pow(cam_grazing, 2.0) * 0.45 * up_n;

	// Subtle rocky texture variation without needing MultiMesh vertex colors
	float tex_var = 0.85 + 0.30 * sin(world_pos.x * 0.55 + world_pos.z * 0.42);
	vec3 lit = base_color * tex_var + rim_color * rim * top_rim_strength * (1.0 - depth * 0.55);
	lit = mix(lit, rim_color * 0.35 + vec3(0.04, 0.08, 0.09), dawn_t * 0.25 * (1.0 - depth));

	// Deep drop-off slope fades smoothly into abyssal darkness (#030B14)
	float abyss_drop = smoothstep(23.5, 34.0, -world_pos.y);
	lit = mix(lit, abyss_black * 0.45, abyss_drop);

	vec3 haze_col = mix(water_col, far_haze_blue, 0.35 * (1.0 - smoothstep(0.38, 0.92, depth)));
	vec3 final_col = mix(lit, haze_col, haze);
	final_col *= mix(1.0, 0.44, threat_dim);

	ALBEDO = final_col;
	ALPHA = side_t * local_alpha;
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;

uniform vec3 beam_origin = vec3(0.0, 6.6, 0.0);
uniform vec3 beam_dir = vec3(1.0, 0.0, 0.0);
uniform float beam_reach = 18.0;
uniform float beam_half_angle = 0.1745;
uniform float beam_strength = 0.0;

varying vec3 world_pos;
varying float v_alpha;

void vertex() {
	vec3 inst_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float len_scale = INSTANCE_CUSTOM.b;
	v_alpha = INSTANCE_CUSTOM.a;

	float cyc = fract(phase + TIME * speed);
	float y_pos = mix(30.0, 0.05, cyc);
	float slant = 0.15;
	vec3 drop_center = inst_origin + vec3((cyc - 0.5) * 4.5 * slant, y_pos, 0.0);

	vec3 up_dir = normalize(vec3(-slant, 1.0, 0.0));
	vec3 to_cam = CAMERA_POSITION_WORLD - drop_center;
	float cam_d = length(to_cam);
	to_cam = cam_d > 0.001 ? (to_cam / cam_d) : vec3(0.0, 0.0, 1.0);
	vec3 right_dir = cross(up_dir, to_cam);
	float rlen = length(right_dir);
	right_dir = rlen > 0.001 ? (right_dir / rlen) : vec3(1.0, 0.0, 0.0);

	vec3 world_v = drop_center + right_dir * VERTEX.x + up_dir * (VERTEX.y * len_scale);
	world_pos = world_v;
	VERTEX = (VIEW_MATRIX * vec4(world_v, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (rain_intensity <= 0.005 || world_pos.y < 0.05) {
		discard;
	}
	float cam_dist = length(world_pos - CAMERA_POSITION_WORLD);
	float near_fade = smoothstep(5.5, 13.0, cam_dist);
	float top_fade = 1.0 - smoothstep(23.0, 29.5, world_pos.y);
	float bot_fade = smoothstep(0.05, 1.1, world_pos.y);

	float shape_x = smoothstep(0.0, 0.42, sin(clamp(UV.x, 0.0, 1.0) * PI));
	float shape_y = pow(sin(clamp(UV.y, 0.0, 1.0) * PI), 0.75);
	float shape = shape_x * shape_y;

	// Check lighthouse beam illumination on raindrops
	float beam_lit = 0.0;
	if (beam_strength > 0.005) {
		vec3 bdir = normalize(beam_dir);
		vec3 to_p = world_pos - beam_origin;
		float along = dot(to_p, bdir);
		if (along > 0.0 && along < beam_reach * 1.05) {
			float perp = length(to_p - bdir * along);
			float r_cone = max(0.35, along * tan(beam_half_angle) * 1.15);
			float across = 1.0 - smoothstep(r_cone * 0.25, r_cone * 1.15, perp);
			float range_f = 1.0 - smoothstep(beam_reach * 0.72, beam_reach * 1.05, along);
			beam_lit = across * range_f * beam_strength;
		}
	}

	vec3 base_col = vec3(0.58, 0.72, 0.86);
	base_col += vec3(0.38, 0.48, 0.64) * lightning_flash;
	vec3 col = mix(base_col, vec3(1.0, 0.90, 0.64), clamp(beam_lit * 0.90, 0.0, 1.0));

	float alpha = shape * v_alpha * near_fade * top_fade * bot_fade * (0.28 + 0.34 * rain_intensity + beam_lit * 0.45 + lightning_flash * 0.22);
	alpha *= (1.0 - dawn_t * 0.65);

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.78);
}

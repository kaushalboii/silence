shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float side_t : hint_range(0.0, 1.0) = 0.0;
uniform float dawn_t : hint_range(0.0, 1.0) = 0.0;
uniform float threat_dim : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_uv;
varying float v_alpha;
varying float v_phase;
varying float v_speed;
varying vec3 world_pos;

void vertex() {
	v_uv = UV;
	v_phase = INSTANCE_CUSTOM.r;
	v_speed = INSTANCE_CUSTOM.g;
	float sway_amp = INSTANCE_CUSTOM.b;
	v_alpha = INSTANCE_CUSTOM.a;

	// UV.y = 0 at surface top, 1 at bottom
	float angle = sin(TIME * v_speed + v_phase) * sway_amp;
	float ca = cos(angle);
	float sa = sin(angle);

	vec3 pos = VERTEX;
	float rx = pos.x * ca - pos.y * sa;
	float ry = pos.x * sa + pos.y * ca;
	pos.x = rx;
	pos.y = ry;
	// Subtle horizontal drift with passing surface waves
	pos.x += sin(TIME * 0.55 + v_phase * 0.7) * 0.35 * (1.0 - UV.y * 0.4);

	world_pos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
	VERTEX = pos;
}

void fragment() {
	if (side_t <= 0.005 || world_pos.y > 0.04) {
		discard;
	}

	float u = clamp(v_uv.x, 0.0, 1.0);
	float v = clamp(v_uv.y, 0.0, 1.0);

	float horiz = pow(sin(u * PI), 2.1);
	float top_in = smoothstep(0.0, 0.08, v);
	float vert_fade = pow(1.0 - v, 1.55) * top_in;

	// Shimmering vertical ribbons reacting to waves above
	float rib_warp = sin(v * 4.5 - TIME * 0.75 + v_phase) * 0.85;
	float shimmer = 0.66 + 0.34 * sin(u * 10.5 + rib_warp + TIME * 1.10 + v_phase);
	float pulse = 0.78 + 0.22 * sin(TIME * (v_speed * 1.45) + v_phase * 1.7);

	vec3 top_col = vec3(0.22, 0.76, 0.80);
	vec3 deep_col = vec3(0.12, 0.45, 0.68);
	vec3 col = mix(top_col, deep_col, smoothstep(0.0, 0.85, v));
	col = mix(col, vec3(0.68, 0.74, 0.60), dawn_t * 0.42);

	float dawn_dim = mix(1.0, 0.68, dawn_t);
	float threat_fade = mix(1.0, 0.25, threat_dim);
	float a = horiz * vert_fade * shimmer * pulse * v_alpha * dawn_dim * threat_fade * side_t;

	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}

shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float lamp_flicker = 1.0;
uniform float beam_angle = -1.6;
uniform float beam_active = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm2(vec2 p) {
	return 0.65 * noise2(p) + 0.35 * noise2(p * 2.07 + vec2(5.2, 1.3));
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - vec2(0.5)) * vec2(1.18, 1.0);
	float dist = length(centered);

	// Soft drifting sea-fog noise around edges
	float fog_n1 = fbm2(uv * vec2(3.6, 2.2) + vec2(time_sec * 0.025, -time_sec * 0.012));
	float fog_n2 = fbm2(uv * vec2(5.4, 3.8) + vec2(-time_sec * 0.018, time_sec * 0.015));
	float fog_wisps = smoothstep(0.32, 0.85, fog_n1 * 0.6 + fog_n2 * 0.4);

	// Palette colors: night ink #0E1620, verdigris #4F8C84, lamp amber #F2B33D, parchment #E9DFC8
	vec3 night_ink = vec3(0.055, 0.086, 0.125);
	vec3 verdigris = vec3(0.310, 0.549, 0.518);
	vec3 lamp_amber = vec3(0.949, 0.702, 0.239);
	vec3 parchment = vec3(0.914, 0.875, 0.784);

	// Edge fog vignette (softly darkened night ink + misty verdigris/parchment sea fog at edges)
	float vig = smoothstep(0.22, 0.80, dist);
	float outer_edge = smoothstep(0.36, 0.86, dist);
	float edge_mist = outer_edge * fog_wisps;
	vec3 mist_col = mix(verdigris * 0.42, parchment * 0.30, 0.35);
	vec3 fog_tint = mix(night_ink * 0.82, mist_col, edge_mist * 0.65);

	float base_alpha = mix(0.34, 0.88, vig) + edge_mist * 0.14;
	vec3 col = mix(night_ink, fog_tint, vig);

	// Sweeping lighthouse beam from near the lantern tower upward and across the sky/title
	vec2 origin = vec2(0.50, 0.64);
	vec2 dvec = uv - origin;
	// Adjust for ~16:9 screen aspect
	vec2 dvec_asp = vec2(dvec.x * 1.777, dvec.y);
	float r = length(dvec_asp);
	// Angle where 0 is straight up (0, -1), negative is left, positive is right
	float ang = atan(dvec_asp.x, -dvec_asp.y);
	float ang_diff = abs(ang - beam_angle);
	float cone = exp(-pow(ang_diff / 0.24, 2.0));
	float cone_core = exp(-pow(ang_diff / 0.085, 2.0));
	float radial = smoothstep(0.04, 0.20, r) * (1.0 - smoothstep(0.55, 1.35, r));
	float beam_mask = (cone * 0.65 + cone_core * 0.55) * radial * beam_active * (0.85 + 0.30 * fog_wisps);
	beam_mask *= (0.88 + 0.12 * lamp_flicker);

	vec3 beam_col = mix(lamp_amber, parchment, cone_core * 0.45);
	col = mix(col, beam_col, clamp(beam_mask * 0.44, 0.0, 0.55));
	float final_alpha = clamp(base_alpha + beam_mask * 0.14, 0.0, 0.94);

	COLOR = vec4(col, final_alpha);
}

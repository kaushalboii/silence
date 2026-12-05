shader_type canvas_item;

uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float time_sec = 0.0;
uniform float zoom_t = 0.0;
uniform float lamp_flicker = 1.0;
uniform float beam_pulse = 0.5;
uniform float fade_alpha = 1.0;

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
	float v = 0.0;
	v += 0.55 * noise2(p);
	v += 0.30 * noise2(p * 2.07 + vec2(5.2, 1.3));
	v += 0.15 * noise2(p * 4.13 + vec2(1.7, 9.4));
	return v;
}

void fragment() {
	float tex_aspect = 2752.0 / 1536.0;
	if (TEXTURE_PIXEL_SIZE.x > 0.0 && TEXTURE_PIXEL_SIZE.y > 0.0) {
		tex_aspect = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	}

	// Very slow zoom (~3% over 20 seconds) inside the artwork rect without changing aspect ratio
	float zoom = 1.0 + 0.03 * (0.5 - 0.5 * cos(zoom_t * 3.14159265 / 20.0));
	vec2 zoom_pivot = vec2(0.50, 0.45);
	vec2 art_uv = zoom_pivot + (UV - zoom_pivot) / zoom;

	vec3 col = texture(TEXTURE, clamp(art_uv, vec2(0.0), vec2(1.0))).rgb;
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));

	// Gentle flicker in the lighthouse lamp's glow (aligned to SILENCE title artwork lantern)
	vec2 lamp_uv = vec2(0.405, 0.240);
	vec2 d_lamp = (art_uv - lamp_uv) * vec2(tex_aspect, 1.0);
	float lamp_dist2 = dot(d_lamp, d_lamp);
	float lamp_core = exp(-lamp_dist2 / (0.055 * 0.055));
	float lamp_halo = exp(-lamp_dist2 / (0.14 * 0.14));
	float lamp_swell = exp(-lamp_dist2 / (0.27 * 0.27));

	float organic = 0.95 + 0.05 * sin(time_sec * 3.9 + sin(time_sec * 1.6) * 1.2)
		+ 0.035 * sin(time_sec * 9.1 + 0.8);
	float flick = clamp(lamp_flicker * organic, 0.54, 1.14);

	vec3 lamp_amber = vec3(0.949, 0.702, 0.239); // #F2B33D
	vec3 warm_core = vec3(1.0, 0.84, 0.48);
	col *= mix(1.0, 0.78 + 0.28 * flick, lamp_core * 0.90);
	float bloom_amt = max(flick - 0.74, 0.0) * 0.42;
	col += warm_core * lamp_core * bloom_amt * smoothstep(0.08, 0.52, lum);
	col += lamp_amber * lamp_halo * (0.045 + 0.105 * max(flick - 0.78, 0.0)) * smoothstep(0.02, 0.25, lum);

	// Beam brightening and dimming (sweeping right across the mist)
	vec2 beam_dir = normalize(vec2(0.92, 0.04));
	float along = dot(d_lamp, beam_dir);
	float perp = abs(d_lamp.x * beam_dir.y - d_lamp.y * beam_dir.x);
	float cone_sigma = 0.055 + max(along, 0.0) * 0.23;
	float cone_mask = smoothstep(0.0, 0.08, along) * exp(-pow(perp / cone_sigma, 2.0)) * (1.0 - smoothstep(0.85, 1.25, along));
	float warm_mask = smoothstep(0.02, 0.22, col.r - col.b * 0.42) * smoothstep(0.05, 0.30, lum);
	float beam_wave = (beam_pulse - 0.5) * 2.0;
	float beam_area = cone_mask * warm_mask;
	float beam_gain = beam_wave >= 0.0 ? beam_wave * 0.26 : beam_wave * 0.15;
	col *= 1.0 + beam_gain * beam_area;
	col += lamp_amber * cone_mask * max(beam_wave, 0.0) * 0.095 * (0.5 + 0.5 * flick);

	// Soft warm amber #F2B33D glow around the lamp swelling with each pulse onto nearby fog & top lettering edges
	float swell_pulse = beam_pulse * beam_pulse * (3.0 - 2.0 * beam_pulse);
	float surface_catch = 0.22 + 0.78 * smoothstep(0.02, 0.32, lum);
	col += lamp_amber * lamp_swell * (0.032 + 0.095 * swell_pulse) * (0.70 + 0.30 * flick) * surface_catch;

	// Lift near-black artwork shadow backdrop smoothly into night ink #0E1620
	vec3 night_ink = vec3(0.0549, 0.0863, 0.1255);
	float lit_lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(night_ink, col, smoothstep(0.004, 0.060, lit_lum));

	// Slow drifting fog layer over the lower half of the artwork
	float fog_n1 = fbm2(UV * vec2(3.0, 2.2) + vec2(time_sec * 0.018, -time_sec * 0.005));
	float fog_n2 = fbm2(UV * vec2(4.8, 3.4) + vec2(-time_sec * 0.013, time_sec * 0.006) + vec2(4.1, 2.3));
	float fog_wisps = smoothstep(0.28, 0.80, fog_n1 * 0.58 + fog_n2 * 0.42);
	float lower_half = smoothstep(0.38, 0.62, UV.y);
	float fog_fade_bot = 1.0 - smoothstep(0.72, 0.94, UV.y) * 0.82;
	vec3 verdigris = vec3(0.310, 0.549, 0.518);
	vec3 fog_col = mix(vec3(0.09, 0.16, 0.22), verdigris * 0.60 + vec3(0.14, 0.20, 0.24), fog_wisps);
	col = mix(col, fog_col, fog_wisps * lower_half * fog_fade_bot * 0.30);
	col += fog_col * (fog_wisps * fog_wisps * lower_half * fog_fade_bot * 0.10);

	// Softly feather all four outer edges into night ink #0E1620 so there is no visible border
	float fade_l = pow(smoothstep(0.0, 0.22, UV.x), 1.35);
	float fade_r = smoothstep(0.0, 0.13, 1.0 - UV.x);
	float fade_t = smoothstep(0.0, 0.10, UV.y);
	float fade_b = smoothstep(0.0, 0.08, 1.0 - UV.y);
	float edge_mask = fade_l * fade_r * fade_t * fade_b;
	col = mix(night_ink, col, edge_mask);

	COLOR = vec4(col, edge_mask * fade_alpha);
}

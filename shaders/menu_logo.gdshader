shader_type canvas_item;

uniform float lamp_flicker = 1.0;
uniform float beam_active = 0.0;
uniform float title_beam_boost = 0.0;
uniform float lum_low = 0.04;
uniform float lum_high = 0.12;
uniform vec2 lamp_uv = vec2(0.296, 0.175);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);

	// Soft luminance threshold: fully transparent below ~4%, smoothstep to 12%
	// so dark kelp, tentacles, and underwater letters stay crisp and visible.
	float lum = dot(tex.rgb, vec3(0.2126, 0.7152, 0.0722));
	float lum_alpha = smoothstep(lum_low, lum_high, lum);

	// Soft outer edge + radial feathering so no rectangle edge can ever show
	// while keeping the lighthouse beam wings unclipped.
	vec2 q = abs(UV - vec2(0.5, 0.5)) * 2.0;
	float edge_fade = smoothstep(1.0, 0.86, q.x) * smoothstep(1.0, 0.88, q.y);
	float radial_fade = smoothstep(1.28, 0.96, length(q));
	float feather = edge_fade * radial_fade;

	float alpha = lum_alpha * feather * tex.a;

	// Gentle, organic lamp flicker matching the title atmosphere's unsteady oil lamp
	float organic_wave = 0.94 + 0.06 * sin(TIME * 3.8 + sin(TIME * 1.7) * 1.3)
		+ 0.03 * sin(TIME * 9.3 + 0.7);
	float flicker = clamp(lamp_flicker * organic_wave, 0.58, 1.12);

	// Lamp core & rightward lighthouse beam masks in logo UV space
	vec2 d_lamp = (UV - lamp_uv) * vec2(1.792, 1.0);
	float core_mask = exp(-dot(d_lamp, d_lamp) / (0.11 * 0.11));

	vec2 d_beam = (UV - vec2(0.40, 0.19)) * vec2(0.82, 2.2);
	float beam_mask = exp(-dot(d_beam, d_beam) / (0.30 * 0.30));

	// Warmth mask so cold underwater kelp and letters stay steady while lamp & beam flicker
	float warmth = smoothstep(0.02, 0.28, tex.r - tex.b * 0.6);
	float lamp_area = clamp(core_mask * 0.95 + beam_mask * 0.65 * warmth, 0.0, 1.0);

	float local_mod = mix(1.0, 0.72 + 0.36 * flicker, lamp_area);
	float subtle_global = mix(0.97, 1.03, clamp((flicker - 0.65) / 0.40, 0.0, 1.0));
	vec3 col = tex.rgb * local_mod * mix(subtle_global, 1.0, lamp_area);

	// Soft warm amber bloom around the lamp core that breathes with the flicker
	float glow_pulse = (flicker - 0.55) * 0.36 + title_beam_boost * 0.18;
	vec3 warm_amber = vec3(1.0, 0.72, 0.28);
	col += warm_amber * core_mask * max(glow_pulse, 0.0) * smoothstep(0.05, 0.35, lum);

	// Subtle warm amber kiss when the background lighthouse beam sweeps behind the title
	col += vec3(0.95, 0.74, 0.34) * (title_beam_boost * beam_active * 0.08) * warmth * smoothstep(0.08, 0.5, lum);

	COLOR = vec4(col, alpha);
}

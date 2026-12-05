shader_type canvas_item;

uniform float lamp_flicker = 1.0;
uniform float beam_sweep_x = -0.5;
uniform float beam_active = 0.0;
uniform float title_beam_boost = 0.0;
uniform vec2 title_uv_min = vec2(0.25, 0.26);
uniform vec2 title_uv_max = vec2(0.75, 0.42);

void fragment() {
	vec4 base = COLOR;
	// Preserve dark outline pass (#0E1620) while styling bright glyph fill pass
	float is_fill = smoothstep(0.18, 0.45, base.r);

	vec2 uv_span = max(title_uv_max - title_uv_min, vec2(0.001));
	vec2 local_uv = clamp((SCREEN_UV - title_uv_min) / uv_span, vec2(0.0), vec2(1.0));

	// Palette: lamp amber #F2B33D, aged brass #B88A4A, weathered bronze shadow, parchment #E9DFC8
	vec3 lamp_amber = vec3(0.949, 0.702, 0.239);
	vec3 aged_brass = vec3(0.722, 0.541, 0.290);
	vec3 deep_brass = vec3(0.46, 0.33, 0.16);
	vec3 parchment = vec3(0.914, 0.875, 0.784);
	vec3 verdigris = vec3(0.310, 0.549, 0.518);

	// Vertical metallic brass bevel gradient across letter height
	vec3 brass_grad = mix(lamp_amber, aged_brass, smoothstep(0.12, 0.65, local_uv.y));
	brass_grad = mix(brass_grad, deep_brass, smoothstep(0.68, 0.98, local_uv.y));

	// Subtle sea-worn tarnish variation horizontally
	float tarnish = 0.5 + 0.5 * sin(local_uv.x * 23.0 + local_uv.y * 9.0);
	brass_grad = mix(brass_grad, verdigris * 0.68, tarnish * 0.08 * (1.0 - title_beam_boost));

	// Subtle unsteady lamp flicker warmth
	brass_grad *= (0.88 + 0.14 * lamp_flicker);

	// Lighthouse beam sweeping horizontally across the title letters
	float sweep_band = exp(-pow((SCREEN_UV.x - beam_sweep_x) / 0.11, 2.0)) * beam_active;
	float overall_lit = clamp(title_beam_boost * 0.45 + sweep_band * 0.85, 0.0, 1.0);
	vec3 lit_col = mix(lamp_amber, parchment, sweep_band * 0.58);
	vec3 final_fill = mix(brass_grad, lit_col, overall_lit * 0.78);

	COLOR = vec4(mix(base.rgb, final_fill, is_fill), base.a);
}
